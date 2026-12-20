#!/usr/bin/env bash
set -euo pipefail

# Builds a universal SlimUsage DMG that anyone can download, without an Apple Developer account.
# It is ad-hoc signed and not notarized, so each user has to allow it once in System Settings. Ad-hoc,
# never an Apple Development identity: that certificate's name carries the developer's email address.
# The app has no update feed, so it never offers OpenUsage's updates. script/release.sh stays the
# upstream, notarized path.
#
# Usage: script/package_unnotarized.sh <version, e.g. 1.0.0>
# Output: dist/unnotarized/SlimUsage-<version>.dmg and its .sha256. Publishes nothing.
# The dSYMs go to dist/symbols/<version> and later builds keep them: a version's crash reports can only
# be read with the symbols of that exact build.

VERSION="${1:?usage: script/package_unnotarized.sh <version>}"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]] || { echo "bad version: $VERSION" >&2; exit 1; }

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
MIN_SYSTEM_VERSION="15.0"
OUT="$ROOT_DIR/dist/unnotarized"
SCRATCH="$ROOT_DIR/.build/unnotarized"
SYMBOLS="$ROOT_DIR/dist/symbols/$VERSION"
APP="$OUT/SlimUsage.app"
RES="$APP/Contents/Resources"
BIN="$APP/Contents/MacOS/SlimUsage"
CLI="$APP/Contents/Helpers/slimusage"
DMG="$OUT/SlimUsage-$VERSION.dmg"
ENTITLEMENTS="$ROOT_DIR/script/SlimUsage.unnotarized.entitlements.plist"

if [ -e "$SYMBOLS" ]; then
  echo "$SYMBOLS already exists. If $VERSION was never published, delete that folder and run again." >&2
  exit 1
fi

# The prefix map keeps the builder's home folder out of the shipped binaries.
BUILD_ARGS=(-c release --arch arm64 --arch x86_64 --scratch-path "$SCRATCH"
  -Xswiftc -g -Xswiftc -file-prefix-map -Xswiftc "$ROOT_DIR=." -Xcc "-ffile-prefix-map=$ROOT_DIR=.")
swift build "${BUILD_ARGS[@]}" --product OpenUsage
swift build "${BUILD_ARGS[@]}" --product openusage-cli
BUILD_DIR="$(swift build "${BUILD_ARGS[@]}" --show-bin-path)"

rm -rf "$OUT"
mkdir -p "$(dirname "$BIN")" "$(dirname "$CLI")" "$RES"
cp "$BUILD_DIR/OpenUsage" "$BIN"
cp "$BUILD_DIR/openusage-cli" "$CLI"
install_name_tool -add_rpath "@executable_path/../Frameworks" "$CLI"
# See release.sh: without this stamp macOS draws legacy controls.
vtool -set-build-version macos "$MIN_SYSTEM_VERSION" 26.0 -replace -output "$BIN.tmp" "$BIN"
mv "$BIN.tmp" "$BIN"
chmod +x "$BIN" "$CLI"
dsymutil "$BIN" -o "$OUT/SlimUsage.app.dSYM"
strip -S -x "$BIN" "$CLI"
for binary in "$BIN" "$CLI"; do
  archs="$(lipo -archs "$binary")"
  [[ "$archs" == *arm64* && "$archs" == *x86_64* ]] || { echo "not universal ($archs): $binary" >&2; exit 1; }
done

cp -R "$BUILD_DIR"/*.bundle "$RES/"
xcrun xcstringstool compile Sources/OpenUsage/Localizable.xcstrings --output-directory "$RES"
cp assets/AppIcon.prebuilt/Assets.car assets/AppIcon.prebuilt/AppIcon.icns LICENSE "$RES/"

cat >"$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>SlimUsage</string>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleLocalizations</key><array><string>en</string><string>zh-Hans</string></array>
  <key>CFBundleIdentifier</key><string>io.github.bkuciel.slimusage</string>
  <key>CFBundleName</key><string>SlimUsage</string>
  <key>CFBundleDisplayName</key><string>SlimUsage</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$(git rev-list --count HEAD)</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_SYSTEM_VERSION</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>LSUIElement</key><true/>
  <key>NSPrincipalClass</key><string>NSApplication</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSAppTransportSecurity</key>
  <dict>
    <key>NSExceptionDomains</key>
    <dict>
      <key>ts.net</key>
      <dict>
        <key>NSIncludesSubdomains</key><true/>
        <key>NSExceptionAllowsInsecureHTTPLoads</key><true/>
      </dict>
    </dict>
  </dict>
</dict>
</plist>
PLIST

# Hardened runtime stays on. Ad-hoc code has no team id, so loading Sparkle needs library validation off.
script/embed_sparkle.sh "$APP" "$BIN" - "--options runtime" "$SCRATCH/artifacts"
codesign --force --options runtime --sign - --entitlements "$ENTITLEMENTS" "$CLI"
codesign --force --options runtime --sign - --entitlements "$ENTITLEMENTS" "$APP"
codesign --verify --deep --strict "$APP"

script/verify_no_demo.sh "$BIN" "$CLI"
if grep -rqaF "$HOME" "$APP"; then echo "error: the app contains the builder's home folder path" >&2; exit 1; fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
ditto "$APP" "$STAGE/SlimUsage.app"
ln -s /Applications "$STAGE/Applications"
hdiutil create -volname SlimUsage -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null
(cd "$OUT" && shasum -a 256 "$(basename "$DMG")" | tee "$(basename "$DMG").sha256")
# Last, so a failed build leaves nothing behind that blocks the next try.
mkdir -p "$SYMBOLS"
mv "$OUT/SlimUsage.app.dSYM" "$SYMBOLS/"
echo "==> $DMG"
echo "==> symbols: $SYMBOLS"
