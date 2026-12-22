# LiveContainer + SideStore (shibeeee fork)

This is a personal fork of [LiveContainer](https://github.com/LiveContainer/LiveContainer), the app
launcher that runs iOS apps inside itself without installing them, bundled with a built-in
[SideStore](https://github.com/SideStore/SideStore) for signing and refreshing.

On top of the official project, this fork:

1. **Fixes Apple ID sign-in in the built-in SideStore**, which has failed with HTTP 503 since
   2026-11-20, and adds a one-tap **Repair SideStore Sign-In**.
2. **Builds SideStore from source** with a small set of fixes, instead of bundling the prebuilt nightly.
3. **Fixes several LiveContainer and SideStore bugs** and adds a few features, such as an icon grid
   and folders for My Apps, ignoring an app update, and backing up SideStore's sources (listed below).
4. **Keeps itself up to date.** It merges new LiveContainer commits, rebuilds when LiveContainer or
   SideStore change, and publishes builds that the built-in SideStore installs as updates.

Everything else works like the official LiveContainer. For its features and guides, see the
[LiveContainer documentation](https://livecontainer.github.io/docs/intro).

## Download

| Build | What it is | Link |
|---|---|---|
| **Latest release** | A build picked as a full release. | [LiveContainer+SideStore.ipa](https://github.com/shibeeee/LiveContainer/releases/latest/download/LiveContainer%2BSideStore.ipa) ([release page](https://github.com/shibeeee/LiveContainer/releases/latest)) |
| **Nightly** | The newest automatic build. | [LiveContainer+SideStore.ipa](https://github.com/shibeeee/LiveContainer/releases/download/nightly/LiveContainer%2BSideStore.ipa) ([release page](https://github.com/shibeeee/LiveContainer/releases/tag/nightly)) |
| **Older builds** | The 5 most recent nightlies, for rolling back. | `build-<version>` on the [releases page](https://github.com/shibeeee/LiveContainer/releases) |

Each release also has a standalone `LiveContainer.ipa` without SideStore.

## Install

1. Download `LiveContainer+SideStore.ipa` from the table above.
2. Install it with [iloader](https://github.com/nab138/iloader) (Import IPA) or your usual sideloading tool.
3. Open the built-in SideStore, sign out, and sign in again with your Apple Account.
4. The sources earlier builds had built in are removed automatically. If you added the official
   LiveContainer source yourself, remove it in SideStore's Sources tab so it doesn't offer the official
   build over this one.

## Updates

The built-in SideStore checks this fork's source for new LiveContainer builds:

```
https://github.com/shibeeee/LiveContainer/releases/download/nightly/apps_fork.json
```

- Every nightly gets a higher version number than the last (for example `3.8.16026`), so SideStore
  always offers the newest one. Its update screen lists what changed since the previous nightly.
- LiveContainer's Settings shows **Update Available** when a newer nightly is out; tap it to open
  SideStore and install it from My Apps.
- To roll back, install an older `build-<version>` release with iloader.
- When LiveContainer is within 3 days of expiring, the Apps tab shows a banner with a **Refresh** button,
  and a notification reminds you the day before it expires. Both follow the new date after a refresh.

## Automatic refresh

Free Apple Accounts sign apps for 7 days, and an expired LiveContainer won't open. A Shortcuts automation
can refresh everything for you:

1. Keep LocalDevVPN connected. SideStore needs it to reach your device when it refreshes.
2. Open **Shortcuts → Automation → New Automation**.
3. Pick **Time of Day**, choose a daily time when you're usually using your phone, and select **Run
   Immediately**.
4. Add the **Refresh All Apps** action from **LiveContainer**, and save.
5. For a backup, add a second automation with **App → Is Opened** for an app you open every day, running
   the same action.

Things iOS doesn't allow, so they can't be fixed in code:
- **The phone must have been unlocked recently.** While it's locked, iOS refuses the connection SideStore
  needs and the refresh fails with "The device has not been unlocked recently"
  ([SideStore#1723](https://github.com/SideStore/SideStore/issues/1723)). That's why the steps above use
  times and apps you're actively using.
- **"Action not found" (LNPerformActionErrorCodeActionNotFound)** after updating LiveContainer means
  Shortcuts still points at the old app's action. Delete the Refresh All Apps action from the automation and
  add it again.

What this fork fixes in automatic refresh:
- A refresh that SideStore couldn't start used to hang forever, so every later automation failed with
  "Another refresh task is in progress" until LiveContainer was force-quit. It now fails with the real error,
  and LiveContainer gives up on any refresh after 15 minutes.
- In the background, the shortcut no longer fails after 27 seconds while the refresh is still running.
- The background SideStore is shut down a minute after a refresh, so LiveContainer doesn't keep running in
  the background afterwards ([LiveContainer#1702](https://github.com/LiveContainer/LiveContainer/issues/1702)).

## What's different from the official build

### Sign-in
- Apple's sign-in server now rejects requests whose `X-Mme-Client-Info` header names the OS
  `macOS;`. The built-in SideStore's requests are rewritten to `Mac OS X;`, whichever source the value
  came from (built-in default, anisette server, or your own override). SideStore's version label
  shows "sign-in fix on" when it is active.
- When Apple still turns a sign-in away (HTTP 429 or 5xx), SideStore says what to do instead of
  "Invalid server response: unparseable format".
- Error **-22410** (saved anisette data set up under an older device identity, common right after the
  503 fix) now says to use Repair SideStore Sign-In instead of showing only the code.
- Remote anisette servers get the device identifier in Base64, as the anisette v3 protocol expects.
  Strict servers such as anisette-server-rs used to reject SideStore's hex identifier with
  "InvalidIdentifier" ([SideStore#1778](https://github.com/SideStore/SideStore/issues/1778)).
- **Repair SideStore Sign-In** (LiveContainer Settings) signs the built-in SideStore out, clears its
  anisette data (adi.pb) and turns off On-Device Anisette, so SideStore uses remote anisette servers.
  Your apps and signing certificate are kept. SideStore opens so you can sign in again.
- On-Device Anisette is SideStore's default, and since late November Apple answers it with
  "PTM/TK 401" or ADI -45063 for many accounts while remote servers keep working
  ([SideStore#1772](https://github.com/SideStore/SideStore/issues/1772),
  [#1789](https://github.com/SideStore/SideStore/issues/1789)). Those errors now say to use Repair
  SideStore Sign-In instead of showing only the code.
- The anisette server list can no longer end up empty after resetting SideStore's settings
  ([SideStore#1788](https://github.com/SideStore/SideStore/issues/1788)), which matters now that Repair
  switches to remote servers.
- When the selected anisette server is down (for example HTTP 502 Bad Gateway), SideStore tries its own
  server next, then the others, and stays on the one that works. Before, it often stopped at the
  failing server. If every server fails, the error names each server and how it failed.

### SideStore
- Built from [LiveContainer/SideStore](https://github.com/LiveContainer/SideStore) (branch
  `LiveContainerSupport`) with the patches in [`SideStorePatches/`](SideStorePatches/README.md).
- Free accounts keep the Increased Memory Limit capability
  ([SideStore#1616](https://github.com/SideStore/SideStore/issues/1616)).
- App downloads that drop partway are retried, and an incomplete download or server error page is reported
  as such instead of "Archive appears to be corrupt"
  ([SideStore#1757](https://github.com/SideStore/SideStore/issues/1757)).
- **Ignore an update:** touch and hold an update in My Apps, or the app itself, and choose **Ignore This
  Update**. That version leaves Updates, the badge and update notifications until a newer one comes out.
  **Stop Ignoring Updates** in the app's menu brings it back
  ([SideStore#220](https://github.com/SideStore/SideStore/issues/220)).
- **Back up and restore sources:** the **⋯** menu in SideStore's Sources tab copies your source links or
  saves them to Files, and adds every link found in the clipboard or in a file after one confirmation
  ([SideStore#1060](https://github.com/SideStore/SideStore/issues/1060)). The list is one link per line,
  the same as LiveContainer's own Sources tab, so a list can be moved between the two.
- Updating or refreshing LiveContainer from the built-in SideStore finishes on its own. It used to move to
  the home screen and then wait until you swiped LiveContainer away in the app switcher, because
  LiveContainer keeps running in the background for its guest apps. The first update into a build with
  this fix can still need one swipe, since the build doing the installing is the one that needs it.
- Refreshing LiveContainer no longer fails with "context.targetAppBundle is nil" after an update
  ([SideStore#1763](https://github.com/SideStore/SideStore/issues/1763)), and its icon shows again in My Apps.
  SideStore's copy of its own app could be deleted during startup, kept half-written after being closed, or
  kept from an older build; all three are fixed, so a refresh also can't reinstall the previous build.
- Removing, installing or updating an app is no longer reported as failed just because an old backup folder
  couldn't be deleted afterwards, and a removed app no longer stays in My Apps because of it
  ([SideStore#1800](https://github.com/SideStore/SideStore/issues/1800)).
- Moving an old pairing file to its new name no longer deletes it when SideStore can't read or copy it
  ([SideStore#1801](https://github.com/SideStore/SideStore/issues/1801)).
- Refreshing an app installed with **Append Team ID** unchecked renews that app again. It used to register a
  new App ID with the team ID added, so the installed app was never renewed and expired after 7 days
  ([SideStore#1831](https://github.com/SideStore/SideStore/issues/1831)).
- Apps that bundle an Apple Watch app install again, without the Watch app, instead of failing with
  InvalidCompanionAppBundleIdentifier or WatchKitAppBundleIDNotPrefixed
  ([SideStore#1830](https://github.com/SideStore/SideStore/issues/1830)).
- When the verification code goes to your Apple devices, the code entry says where to get one if no prompt
  appears: Settings → your name → Sign-In & Security → Get Verification Code
  ([SideStore#1814](https://github.com/SideStore/SideStore/issues/1814)).
- This fork's source is the only one set up by default: the sources earlier builds had built in (upstream
  LiveContainer's and SideStore's) are removed once, so Browse and Updates only offer this fork's
  LiveContainer. You can still add other sources yourself.
- If a patch stops applying after a SideStore change, only that patch is left out and SideStore is still
  built from current source; the release notes, SideStore's update screen and Copy Diagnostics name it.
  Only if the source build itself fails is the prebuilt SideStore nightly used, and they then say the
  patches are missing.
- **Fewer SideStore tabs:** the built-in SideStore has My Apps, Sources and Settings, and opens in My Apps.
  News is gone, and Browse opens from the magnifying glass in Sources.

### LiveContainer
- **Icon Grid** (off by default, Settings → Interface): My Apps shows each app as its icon and name.
  Tap an icon to run the app; touch and hold it for the same menu as the banner, including its settings
  ([LiveContainer#632](https://github.com/LiveContainer/LiveContainer/issues/632)).
- **App Folders** (off by default, Settings → Interface): group My Apps into named folders
  ([#283](https://github.com/LiveContainer/LiveContainer/issues/283)). Touch and hold an app and choose
  **Move to Folder**, or create a folder from the sort menu. Tap a folder's name to collapse it, and touch
  and hold it to rename or delete it. Folders only change how the list is shown: deleting one moves its
  apps back to the main list, and hidden apps stay in their own section. Works with Icon Grid.
- **Multitask windows:** a terminated native window has a **Restart App** button, and "Skip terminated
  screen" and "Restart app automatically" work for native windows too
  ([LiveContainer#1741](https://github.com/LiveContainer/LiveContainer/issues/1741)). A maximized window
  keeps its window bar after its app exits, below the status bar, so it can still be closed
  ([#1595](https://github.com/LiveContainer/LiveContainer/issues/1595),
  [#822](https://github.com/LiveContainer/LiveContainer/issues/822)). In native windows, a launch error is
  always shown, even with "Skip terminated screen" on, and restarting an app that needs JIT turns JIT on
  again.
- **Multitask window scale** set with the slider in a window's title menu is remembered for each app
  and applied the next time it opens in a window
  ([LiveContainer#1767](https://github.com/LiveContainer/LiveContainer/issues/1767)). Drag it back to
  1.0 to forget it.
- **Multitask dock:** long-press an app for Bring to Front, Minimize or Close
  ([#1473](https://github.com/LiveContainer/LiveContainer/issues/1473)). The hidden dock swipes back in
  reliably when several windows are open
  ([#1683](https://github.com/LiveContainer/LiveContainer/issues/1683)).
- **Start with Dock Collapsed** (Settings → Multitask): the dock starts collapsed each launch, so
  maximized windows open with no window bar
  ([#1785](https://github.com/LiveContainer/LiveContainer/issues/1785)).
- **App list:** a **Show** menu inside the sort menu filters All, Shared, Private or JIT apps
  ([#1573](https://github.com/LiveContainer/LiveContainer/issues/1573)). It resets to All each launch.
- **Update check** in Settings ([#336](https://github.com/LiveContainer/LiveContainer/issues/336)).
- **Sources:** the **⋯** menu in the Sources tab copies all your source links, or adds every source link
  on the clipboard at once ([#1749](https://github.com/LiveContainer/LiveContainer/issues/1749)).
- Installing an IPA from the share sheet no longer fails the first time with "Failed to resolve shared
  IPA bookmark" because a bookmark left over from an earlier install pointed at a deleted file
  ([#1792](https://github.com/LiveContainer/LiveContainer/issues/1792)).
- **Back Up Data Folder** in an app's long-press menu copies its data folder to Files.
- **Copy Diagnostics** in Settings copies LiveContainer, iOS, device and SideStore versions for bug
  reports. Nothing about your account is included.
- A light haptic tap when you press Run.
- **Custom app icon (hidden):** touch and hold the version text at the bottom of Settings for a second,
  then choose a photo and crop it. SideStore opens and re-signs LiveContainer with it, the same as its
  own Change Icon option. Go to the Home Screen when it finishes so LiveContainer can restart. The icon
  stays on later updates; **Use Default Icon** in the same menu puts the original back.

### Where to find things

| Feature | Where |
|---|---|
| Repair SideStore Sign-In, update check, Copy Diagnostics | LiveContainer → Settings |
| Expiry banner with Refresh | Top of the Apps tab, from 3 days before LiveContainer expires |
| Expiry reminder | A notification the day before LiveContainer expires |
| Refresh All Apps (for automations) | Shortcuts app → LiveContainer |
| Show filter | Apps tab → sort menu (top right) → Show |
| Browse all apps, with search | SideStore → Sources → magnifying glass |
| Icon Grid, App Folders | Settings → Interface |
| New Folder | Apps tab → sort menu (top right), or long-press an app → Move to Folder |
| Ignore This Update, Stop Ignoring Updates | SideStore → My Apps → long-press an update or an app |
| Copy, save, add or restore SideStore's sources | SideStore → Sources → ⋯ (top right) |
| Back Up Data Folder | Long-press an app in the Apps tab |
| Copy Source Links, Add Sources from Clipboard | LiveContainer's Sources tab → ⋯ (top right) |
| A link that opens one app directly | Long-press an app → Add to Home Screen → Copy Launch URL (use it with Shortcuts' Open URLs action) |
| Restart App | The "This app has been terminated" screen of a native multitask window |
| Skip terminated screen, Restart app automatically, Start with Dock Collapsed | Settings → Multitask |
| Bring to Front, Minimize, Close | Long-press an app in the multitask dock |
| Custom app icon (hidden) | Settings → touch and hold the version text at the bottom |

### Known issues not fixed here
- Status bar not hiding in full-screen multitask
  ([#729](https://github.com/LiveContainer/LiveContainer/issues/729)) and apps that find no windows in
  multitask ([#1195](https://github.com/LiveContainer/LiveContainer/issues/1195)): the cause couldn't be
  confirmed without a device, so they are left as in the official build.
- The microphone not working in apps inside multitask windows
  ([#1781](https://github.com/LiveContainer/LiveContainer/issues/1781)) is still open upstream with no
  known cause.

## How the automation works

| Workflow | When | What it does |
|---|---|---|
| [`sync.yml`](.github/workflows/sync.yml) | Every hour, or by hand | Merges new commits from LiveContainer/LiveContainer into `main`. Starts a release when `main` (anything but Markdown files), SideStore's source or the SideStore nightly changed since the last release. |
| [`fork-release.yml`](.github/workflows/fork-release.yml) | Started by `sync.yml`, or by hand | Builds both IPAs, writes the AltSource (`apps_fork.json`) and `build-info.json`, publishes the `nightly` release and a `build-<version>` copy, and removes builds older than the last 5. With **stable** ticked it also publishes a full `v<version>` release marked Latest. |
| [`build.yml`](.github/workflows/build.yml) | Called by `fork-release.yml`, or by hand on any branch. A push to `main` only runs the sign-in fix test, since the release build covers it | Builds both IPAs as workflow artifacts and runs the sign-in fix test. Publishes nothing in this fork. These test builds keep the official version number, which is lower than any nightly, so installing one never stops SideStore from offering the next nightly. |

When something needs attention, the run fails, so GitHub emails you about it, and the run's summary page
says why:
- **The sync can't merge upstream** because of conflicts, or because upstream changed files in
  `.github/workflows` (which the workflow token is not allowed to push). Merge `upstream/main` into `main`
  by hand and push. Builds keep using the last merged version until then. This fails one run per new
  upstream commit; the hourly runs after it pass with a warning instead of emailing again.
- **A release build failed.** The previous nightly stays published. The next hourly sync tries again
  (a Mac that GitHub never started is a common one-off). After two failed builds of the same commit it
  stops retrying until `main` changes, so a broken build doesn't email every hour.

If issues are turned on for this repository, both also open an issue, and a successful build closes the
build failure one. Issues are off here, so the emails are the alert.

GitHub doesn't guarantee scheduled runs: under load it delays or skips them, which is why the sync runs
hourly. It also pauses scheduled workflows in repositories with no activity for 60 days. If updates stop, open the
Actions tab and re-enable "Fork - Sync Upstream".

## Build it yourself

Run "Fork - Build and Release Nightly" from the Actions tab; tick **stable** to also publish a full
release. To only test a branch, run "Xcode - Build" on it by hand: it builds both IPAs as artifacts and
publishes nothing. Builds run on
GitHub's `xcode-27` macOS runner and need no secrets. When GitHub has no Mac free, `fork-release.yml`
can release a test build that already passed instead: give it that run's ID as `build_run`.

A build takes about 10–12 minutes when SideStore has to be compiled, and about 3 minutes otherwise: the built
SideStore is cached by its commit plus the files in `SideStorePatches/`, so it is only recompiled when one
of those changes.

The build scripts are in [`.github/`](.github):
- `prepare_dependencies.sh` sets the update source and
  gives nightlies their version number.
- `build_github.sh` packages the IPAs (the `dylibify` download is checked against a SHA-256).
- `build_sidestore.sh` builds SideStore from source with `SideStorePatches/`.
- `fork_source.py` writes the AltSource and refuses to publish a build whose version wasn't raised.
- `tests/run_mme_client_info_test.sh` tests the sign-in header rewrite on Linux.

## Troubleshooting

- **Sign-in still says 503:** wait a few minutes, since repeated failed attempts cause a temporary 503 of
  their own. Then use **Repair SideStore Sign-In** and sign in again.
- **-22410 when signing in:** the saved anisette data no longer matches. Use **Repair SideStore
  Sign-In**, then sign in again.
- **401 from the PTM/TK endpoint, -45063 or -45061:** On-Device Anisette is being rejected. Use **Repair
  SideStore Sign-In**, which switches to remote anisette servers.
- **Anisette server errors such as HTTP 502 Bad Gateway:** the selected server is down. SideStore now
  moves to another server by itself (its own server first) and keeps using the one that works. If every
  server fails, the error lists each one; check your connection and turn off other VPNs. Keep **Enable
  Auto Rotation** on in SideStore's Anisette Servers, or it can only use the server you picked.
- **Other sign-in errors (403):** these come from account state. Use **Repair SideStore Sign-In**, and
  check the Apple ID signs in on appleid.apple.com.
- **"LiveContainer is no longer available" after 7 days although automations ran:** reinstall
  LiveContainer+SideStore from inside SideStore (My Apps, or Install IPA with the latest release). That
  refreshed the profile for the reporter of
  [LiveContainer#1759](https://github.com/LiveContainer/LiveContainer/issues/1759). The expiry banner and
  reminder give you warning before this happens.
- **LiveContainer or the built-in SideStore crashes right after opening:** tap the version text at the
  bottom of Settings five times to show the developer options, and tap **Reset Symbol Offsets**. That
  fixed it for users on iPhone 18 Pro
  ([LiveContainer#1735](https://github.com/LiveContainer/LiveContainer/issues/1735)). If SideStore
  crashes on an iOS beta, reinstall LiveContainer with iloader
  ([#1745](https://github.com/LiveContainer/LiveContainer/issues/1745)).
- **A nightly misbehaves:** install the previous `build-<version>` release with iloader.
- **Reporting a problem:** tap **Copy Diagnostics** in LiveContainer's Settings and include the result.

## Credits and license

- [LiveContainer](https://github.com/LiveContainer/LiveContainer) by Duy Tran, hugeBlack and contributors.
- [SideStore](https://github.com/SideStore/SideStore) and SideSign by the SideStore team.
- The Increased Memory Limit patch is from SideStore/SideSign pull request 4 by playportdev.
- The 503 cause was tracked down in [SideStore#1745](https://github.com/SideStore/SideStore/issues/1745).

LiveContainer is licensed under the [GNU AGPL v3](LICENSE), and so is this fork. Its full source is in
this repository. This repository is public, like every fork of a public repository on GitHub.
