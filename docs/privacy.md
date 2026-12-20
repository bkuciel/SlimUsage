# Privacy

SlimUsage uses only accounts you add in the app. It never looks for credentials in other tools'
Keychain items, auth files, logs, databases, or environment variables.

## Credentials stored on this Mac

- OAuth tokens and API keys that SlimUsage manages live in the app's own Keychain service
  (`io.github.bkuciel.slimusage.accounts`), one item per account. Removing an account deletes its item.
- For [Antigravity](providers.md#antigravity), Google's CLI stores credentials in a private folder
  for each account under Application Support. SlimUsage saves the profile ID and any reported
  email with the account. Removing the account deletes its private folder. Your usual CLI sign-in
  stays separate. If sign-in is interrupted, the app removes the unfinished profile on its next launch.
  SlimUsage checks that the CLI's `cli.log` link points to a timestamped log inside the profile.
  It never reads the log.
- A [CLIProxyAPI hub](cliproxyapi.md)'s management key lives in `io.github.bkuciel.slimusage.cliproxy-hubs`
  and is deleted with the hub. Hub accounts hold no token.
- Account names, the layout, settings, and the last fetched usage live in the app's preferences.
- Provider responses are never written to disk. Nothing syncs to iCloud.
- The [`slimusage` command](cli.md) reads saved accounts and usage. It makes no network request
  and reads no Keychain item. `--refresh` asks the running app to fetch usage. Local macOS
  notifications carry account IDs and refresh status, not usage values or credentials.
- A [proxy](proxy.md) password stays in your `~/.openusage/config.json`. SlimUsage reads it but never
  writes or logs it.

## Privacy Mode

**Settings → Advanced → Privacy → Privacy Mode** hides usage and account names from screen recordings.
While your screen is shared or recorded, the menu bar shows the app icon instead of your usage and the
panel blurs account names. While it's on, copied usage pictures blur every account name; while it's
off, they leave email addresses out. It is off by default. A single still screenshot (⌘⇧3, ⌘⇧4) can't
be detected, so use the copy button to share a picture.

## Anonymous telemetry

Telemetry is off until you turn on **Settings → Advanced → Privacy → Help Make SlimUsage Better**. The
switch covers everything below. While it's off, SlimUsage doesn't contact the analytics service.
Data goes to the SlimUsage maintainer's project on PostHog Cloud EU, not to the OpenUsage team.

| Data | When |
| --- | --- |
| App use ping | Once per local day |
| Provider account counts | Once per local day |
| Crash reports | The launch after a crash |

- The **app use** ping says the app was active today, with the app and macOS version, which providers
  you have accounts for, and which metrics they have. Metric ids name the provider and metric
  (`claude.session`), never the account. A random install id lets the maintainer count daily users.
- **Provider account counts** say how many accounts are configured for each provider, split between
  direct accounts and accounts imported from CLIProxyAPI. They use the same random install id.
- A **crash report** holds the crash's reason text, the stack trace where it crashed, and the full file
  paths of the binaries on that stack. When the app runs from inside your home folder (such as
  `~/Downloads`), a path can include your Mac user folder's name.
- Every event also carries what the analytics library adds on its own: the Mac model, the screen size
  and network reachability when known, your language, and your time zone. Location lookup from the IP
  address is turned off.
- The app use ping and provider account counts never include account names, emails, credentials, usage
  values, error messages, or file paths.
- SlimUsage never identifies you to the analytics service. The choice and install id are stored apart
  from other settings, so an update never turns telemetry on or changes the id.
