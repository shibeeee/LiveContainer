# SideStore patches

Fork builds compile LiveContainer's SideStore fork
([`LiveContainer/SideStore`](https://github.com/LiveContainer/SideStore), branch `LiveContainerSupport`)
from source with the patches in this folder, using [`.github/build_sidestore.sh`](../.github/build_sidestore.sh):

- `*.patch` in this folder apply to the SideStore repository root.
- `SideSign/*.patch` apply inside `Dependencies/SideSign`, the signing library SideStore builds from a
  submodule.

Patches apply in name order with `git apply --3way`.

## Current patches

| Patch | What it does |
|---|---|
| `001-refresh-all-apps-never-hangs.patch` | The Refresh All Apps action could hang forever when SideStore failed to start the refresh (`try?` dropped the error and never finished). It now reports the error. Inside LiveContainer's background process it also waits for the refresh to finish instead of asking to continue in the foreground after 27 seconds, which failed the shortcut there. |
| `002-reject-incomplete-downloads.patch` | A download that dropped partway, or a server error page, was accepted and failed later as "Archive appears to be corrupt" ([SideStore#1757](https://github.com/SideStore/SideStore/issues/1757)). Incomplete downloads and HTTP errors now fail with a clear message, and dropped connections are retried up to 3 times. |
| `003-self-refresh-and-single-source.patch` | Refreshing LiveContainer itself failed with "FetchProvisioningProfilesOperation: context.targetAppBundle is nil" (and its icon was blank in My Apps) when SideStore's cached copy of the running app was missing, which happened after updating ([SideStore#1763](https://github.com/SideStore/SideStore/issues/1763)). SideStore now caches the running app again and refreshes it. It also removes, once, the sources that used to be built in (upstream LiveContainer's and SideStore's), so the fork's source is the only one Browse and Updates use for LiveContainer. |
| `004-safe-app-cache.patch` | The cause behind 003. SideStore re-caches its own app at every launch and records the new copy only once startup finishes, while a cleanup routine deletes copies the database doesn't list. Coming back to the foreground ran that cleanup before startup finished, deleting the new copy. The cleanup now waits for startup. Copies are written next to their final place and moved in, so one cut off when SideStore is closed is never mistaken for a complete copy. A cached copy whose version doesn't match is replaced, because the cache key only covers file names and sizes and two builds can match on those, which would make a refresh reinstall the older build. |
| `005-explain-on-device-anisette-rejection.patch` | On-Device Anisette (SideStore's default) is answered with "PTM/TK 401" or ADI -45063/-45061 for many accounts since late November, while remote anisette servers keep working ([SideStore#1772](https://github.com/SideStore/SideStore/issues/1772), [#1789](https://github.com/SideStore/SideStore/issues/1789)). Those errors now say to use Repair SideStore Sign-In, which switches to remote servers. |
| `006-anisette-server-list-never-emptied.patch` | The sign-in screen re-downloads the anisette server list when it is empty, but passed the saved list address even when that had been cleared, so nothing downloaded. A download that lists no servers also replaced the saved list with an empty one. Both left "no anisette servers" after resetting settings ([SideStore#1788](https://github.com/SideStore/SideStore/issues/1788)). An empty address now means the default list, and an empty result keeps the saved list. |
| `007-finish-self-reinstall-in-background.patch` | When SideStore updates or refreshes LiveContainer itself, iOS installs over the app only once it quits. SideStore moves to the home screen for that, which is enough on its own, but LiveContainer keeps running in the background for its guest apps, so the install waited until the app was swiped away. Once the app has been sent and the install is still waiting with SideStore in the background, SideStore now quits as that swipe would, and asks the LiveContainer app hosting it to do the same (LiveContainer quits only if it is in the background). It never quits while you are using the app, after the install ended, or while other apps of the same refresh (they run in parallel) are still in progress. |
| `008-keep-unparsed-legacy-pairing-file.patch` | When moving the old pairing file (`ALTPairingFile.mobiledevicepairing`) to its new names, SideStore deleted it even if it couldn't read it or couldn't write the copy, which left no pairing file at all ([SideStore#1801](https://github.com/SideStore/SideStore/issues/1801)). The old file is now kept unless its contents were saved. |
| `009-backup-cleanup-never-fails-uninstall.patch` | Deleting an old app backup is cleanup at the end of installing, updating and removing an app. If that cleanup failed (for example "couldn't be removed because you don't have permission"), the whole operation was reported as failed even though the app was already installed or uninstalled, and a removed app could stay in My Apps ([SideStore#1800](https://github.com/SideStore/SideStore/issues/1800)). The leftover backup folder is now logged and left in place. |
| `010-ignore-app-update.patch` | Ignore one update of an app ([SideStore#220](https://github.com/SideStore/SideStore/issues/220)). Touch and hold the update in My Apps, or the app itself, and choose Ignore This Update: it leaves Updates, the badge and update notifications until a newer version comes out. Stop Ignoring Updates in the app's menu brings it back. |
| `011-back-up-and-restore-sources.patch` | Back up and restore the source list ([SideStore#1060](https://github.com/SideStore/SideStore/issues/1060)). The ⋯ menu in Sources copies the links or saves them to Files, and adds every link found in the clipboard or in a file, after one confirmation. The list is one link per line, the same as LiveContainer's own Sources tab. |
| `012-refresh-keeps-app-id-without-team-suffix.patch` | Refreshing an app that was installed with Append Team ID unchecked registered a new App ID with the team ID added, instead of renewing the app's own, so the installed app was never renewed and expired after 7 days (and a free account spent one of its App IDs each time) ([SideStore#1831](https://github.com/SideStore/SideStore/issues/1831)). A refresh now keeps the App ID the app was installed with when it has no team suffix. Switching to another Apple Account still adds the new team ID, as before. |
| `013-leave-out-watch-apps.patch` | An app that bundles an Apple Watch app failed to install with InvalidCompanionAppBundleIdentifier or WatchKitAppBundleIDNotPrefixed, because the Watch app kept its original bundle IDs ([SideStore#1830](https://github.com/SideStore/SideStore/issues/1830)). The Watch app can't be signed for the watch here anyway, so it is now left out and the iPhone app installs. |
| `014-explain-missing-2fa-code.patch` | When the verification code goes to your Apple devices, the code entry now says where to get one if no prompt appears (Settings → your name → Sign-In & Security → Get Verification Code). The prompt can fail to show on the iPhone itself, for example while SideStore runs inside LiveContainer ([SideStore#1814](https://github.com/SideStore/SideStore/issues/1814)). |
| `015-anisette-switches-to-a-working-server.patch` | When the selected anisette server fails (for example HTTP 502 Bad Gateway), SideStore now tries its own server (ani.sidestore.io) next, then the others, and keeps using the one that works. If every server fails, the error lists each server and what went wrong instead of only the last one, and points to Repair SideStore Sign-In when the saved sign-in data is what was rejected (-45061). Cancelling stops instead of trying every server. Auto Rotation is also turned back on once, because the fork's docs used to suggest turning it off. |
| `016-app-icon-from-livecontainer.patch` | LiveContainer's hidden App Icon option hands a photo (or a reset) to SideStore through `SideStoreHooks.m`; SideStore opens My Apps and applies it to LiveContainer with its own Change Icon. Change Icon also now works for apps whose Info.plist has a top-level `CFBundleIconName` (LiveContainer has one) and on iPad, Remove Icon puts the original icon back instead of keeping the custom one, and updating an app keeps its custom icon (SideStore dropped it while still showing it in My Apps). |
| `017-refresh-records-the-new-expiry.patch` | A refresh installs a new profile without changing the app, so LiveContainer's expiry banner and reminder kept using the date from the last install. SideStore now reports the new date, which `SideStoreHooks.m` saves for LiveContainer. Refreshing several apps over mobile data also records the new dates (it never did), and turns mobile data back on if a profile fails to install. |
| `018-fewer-tabs.patch` | Removes the News tab and moves Browse into Sources, behind the magnifying glass button. SideStore opens in My Apps. |
| `SideSign/001-clear-sign-in-rejection-error.patch` | When Apple's sign-in server answers with an HTML error page (HTTP 429 or 5xx), show what to do instead of "Invalid server response: unparseable format". |
| `SideSign/002-increased-memory-limit-for-free-teams.patch` | Enable the Increased Memory Limit capability for free accounts ([SideStore#1616](https://github.com/SideStore/SideStore/issues/1616)). From SideStore/SideSign pull request 4 by playportdev. |
| `SideSign/003-anisette-v3-identifier-base64.patch` | Send the device identifier to anisette v3 servers as Base64, as the protocol expects, instead of hex. Strict servers such as anisette-server-rs rejected hex with "InvalidIdentifier" ([SideStore#1778](https://github.com/SideStore/SideStore/issues/1778)). anisette data set up with hex keeps using hex until it's reset, so nobody signed in today is affected. |
| `SideSign/004-explain-error-22410.patch` | Error -22410 means the saved anisette data (adi.pb) was set up under an older device identity. Say to use Repair SideStore Sign-In instead of showing only the code. |

The Apple ID sign-in 503 fix is not a patch here: it lives in
[`SideStoreSupport/SideStoreHooks.m`](../SideStoreSupport/SideStoreHooks.m), so it also covers the
prebuilt SideStore used when the source build fails.

## Adding or changing a patch

1. Clone the source: `git clone --branch LiveContainerSupport --recurse-submodules https://github.com/LiveContainer/SideStore.git`
2. Make the change. For SideStore itself, run `git diff > NNN-short-name.patch` in the repository root.
   For SideSign, run it inside `Dependencies/SideSign` and put the file in `SideSign/`.
3. Add the file here, list it in the table above, and push. Any change in this folder makes the next
   build recompile SideStore instead of reusing the cached one.

## When a patch stops applying

If upstream SideStore changes make a patch fail to apply, that patch is left out and SideStore is still
built from the current source with the others. The build run shows a warning naming it, and the release
notes, SideStore's update screen and Copy Diagnostics in LiveContainer's Settings list it. Update the patch
against the new source to bring it back.

Only if the source build itself fails (for example a compile error) does the build fall back to the
prebuilt SideStore nightly, without any of these patches. The same places then say the patches are
missing. That nightly can be weeks older than the source, so fix the build soon.
