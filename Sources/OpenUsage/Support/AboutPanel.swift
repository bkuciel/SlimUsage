import AppKit

/// Presents the standard macOS About panel for the footer menu's "About SlimUsage" item.
///
/// As a menu-bar accessory app, SlimUsage is not the active app while the popover is showing, so the
/// app is activated first — otherwise the panel would open behind whatever app currently owns the
/// foreground. The panel pulls the app icon, name, and version (`CFBundleShortVersionString` — the
/// same string `AppInfo.version` surfaces in the footer) straight from the bundle; we only supply the
/// credits: who maintains the fork, its GitHub repo, and the notice `TRADEMARK.md` requires of forks.
enum AboutPanel {
    @MainActor
    static func present() {
        NSApp.activate(ignoringOtherApps: true)
        NSApplication.shared.orderFrontStandardAboutPanel(options: [.credits: credits])
    }

    private static var credits: NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center

        let base: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 11),
            .foregroundColor: NSColor.secondaryLabelColor,
            .paragraphStyle: paragraph,
        ]

        // Each line is one sentence with its links, so a translation can place the names where its grammar needs them.
        var lines = AttributedString(localized: "Maintained by [Bartosz Kuciel](https://github.com/bkuciel)")
        lines += AttributedString("\n")
        lines += AttributedString(localized: "Open source on [GitHub](https://github.com/bkuciel/SlimUsage)")
        lines += AttributedString("\n\n")
        lines += AttributedString(localized: "Unofficial fork of [OpenUsage](https://github.com/robinebers/openusage) by [Robin Ebers](https://itsbyrob.in/x), [Mert](https://github.com/validatedev) & [David](https://github.com/davidarny)")
        lines += AttributedString("\n")
        lines += AttributedString(localized: "Not made, endorsed, or supported by the OpenUsage team")
        let credits = NSMutableAttributedString(lines)
        credits.addAttributes(base, range: NSRange(location: 0, length: credits.length))
        return credits
    }
}
