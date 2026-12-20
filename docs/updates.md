# Updates

SlimUsage updates itself with [Sparkle](https://sparkle-project.org). It verifies every update before
installing it.

- **Automatic checks.** About once an hour. A found update shows an **Update Available** banner at the
  top of the panel. **Customize** hides the banner until you finish editing without dismissing the
  update. Click **Install Update** to open the update window, which lists what's new in that
  version. Closing the banner hides it and the menu bar's update dot. Until SlimUsage restarts, or you
  answer the update in the window **Check for Updates…** opens, no automatic check runs. After a
  restart, the next check that finds the update shows the banner again.
- **Manual check.** **Check for Updates…** in the dashboard's gear menu or in **Settings → General → Updates**.
- **Turn it off.** **Settings → General → Updates → Check Automatically** stops the background checks.
  Manual checks still work.
- SlimUsage shows a Dock icon while the update window is open, then hides it again.

## Beta updates

**Settings → General → Updates → Beta Updates** adds pre-release builds on top of stable releases. Turn
it off to go back to stable only. You stay on your current version until the next stable release catches up.

The menu bar beta [keeps its layout separate from 0.8.1](menu-bar.md#upgrading-from-081).

## Where updates come from

SlimUsage has no update feed, so it doesn't update itself. Download new versions from the
[releases page](https://github.com/bkuciel/SlimUsage/releases). They aren't notarized by Apple; see
[Install SlimUsage](../README.md#install-slimusage). The sections above describe what a build does once a
feed exists.
