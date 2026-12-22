# Working notes for Claude

Personal fork of LiveContainer with a built-in SideStore. The owner uses it on their own iPhone or iPad
and gets builds through the built-in SideStore's Updates tab.

Read these instead of guessing, and keep them current when something changes:
- `FORK.md`: every fork feature, how the automation works, troubleshooting, known issues.
- `SideStorePatches/README.md`: what each SideStore patch does and how to add one.

This repository is public. Keep personal details, account data and keys out of it, this file included.

## How the owner wants this run

- Short requests like "update" or "check for issues" mean the whole routine below, through to a verified
  release and a download link.
- The owner approved pushing finished work to `main` and releasing it. Use judgement and don't stop to ask
  about routine steps.
- Keep the work in this fork: no pull requests, issues or comments upstream unless asked.
- Reply in plain language: what changed, where to find it, what to tap. The owner isn't reading code.
- Nothing can be tested on a device from here. Say so, and never claim a fix is confirmed on a phone.
- No em dashes as punctuation in chat, docs or code comments.

## The "update" routine

1. Look at recent workflow runs, and explain any failure or cancellation email the owner may have received.
2. Compare with upstream: `LiveContainer/LiveContainer` `main`, and `LiveContainer/SideStore` branch
   `LiveContainerSupport`. The hourly sync merges and releases by itself; only conflicts need a person.
   When merging by hand, prefer upstream's version if it fixed the same bug.
3. Read new issues in LiveContainer/LiveContainer and SideStore/SideStore. Fix those with a clear cause in
   the code, and say which ones can't be fixed here.
4. Release, verify, update the docs, report.

## Releasing

1. Commit on the work branch and push it. Compile-test there first, since nothing here builds on Linux:
   `gh api -X POST repos/shibeeee/LiveContainer/actions/workflows/build.yml/dispatches -f ref=<branch>`
2. In the build log, check that every patch says `Applying`, none says `patch skipped`, and that it used
   SideStore built from source (or the cached copy of it).
3. Push to `main`, then release:
   `gh api -X POST repos/shibeeee/LiveContainer/actions/workflows/fork-release.yml/dispatches -f ref=main -F 'inputs[stable]=true'`
4. Download `LiveContainer+SideStore.ipa` from the `v<version>` release and check the version,
   `LCSideStoreFromSource` and `LCSideStoreSkippedPatches` in Info.plist, new strings in the binaries, and
   the version listed in `apps_fork.json`.
   - SideStore code: `Frameworks/SideStoreApp.framework/SideStore`
   - LiveContainer UI: `Frameworks/LiveContainerSwiftUI.framework/LiveContainerSwiftUI`
   - Hooks, including the 503 fix (`Mac OS X;`): `Frameworks/SideStoreSupport.framework/SideStoreSupport`
   - Swift strings of 15 bytes or less, and strings joined at runtime, don't show up in a search.

If GitHub never gave the build a Mac, rerun it: `gh api -X POST .../actions/runs/<id>/rerun-failed-jobs`.
If reruns keep failing that way and a manually started test build of the same code passed, release that
build without a Mac: add `-f 'inputs[build_run]=<test run id>'` to the release command. It refuses if the
app's code changed since. Check first that SideStore's source hasn't moved since the test build either.
Commits that only touch Markdown don't trigger a build.

## Things that are easy to get wrong

- **SideStore changes are patches**, not files in this repository. Make them in a clone with all earlier
  patches applied and committed, then check that the full set applies to a clean clone.
- **SideStore runs inside LiveContainer.** There, `standardUserDefaults` is SideStore's own settings.
  LiveContainer passes requests through `lcSharedDefaults`, read in `SideStoreSupport/SideStoreHooks.m`
  (see Repair Sign-In and the app icon request).
- **LiveContainer can't be replaced while it runs.** Updating or re-signing it finishes only after it
  quits. Patch 007 and `AppDelegate.swift` make it quit once it's in the background.
- **Remote anisette is the working setup.** Apple rejects On-Device Anisette for many accounts. Don't
  suggest turning Auto Rotation off: that once left SideStore stuck on a server that was down.
- **`Resources/Localizable.xcstrings`:** when scripting edits, write it back with
  `json.dumps(d, indent=2, separators=(',', ' : '), ensure_ascii=False)` and no final newline, or the
  whole file shows as changed. New text needs only an English entry.
- **New optional features default to off** unless the owner says otherwise.

## Claude cloud sessions

- Only `gh api` REST calls to this repository work. `gh pr`, `gh run` and similar fail. Read upstream
  issues as web pages.
- Containers are temporary: the `upstream` remote and any SideStore clone have to be set up again.
- `servers.sidestore.io` is blocked, so the live anisette server list can't be checked.

## Open threads (2026-12-22)

- Latest release: v3.8.16030. Upstream LiveContainer `8db9124` and SideStore `6c257ac` are both in it.
- The owner confirmed the hidden custom app icon (patch 016) works on the device, but updating
  lost the icon. The fix (also patch 016) is in v3.8.16030 and unconfirmed: it can only show on the update
  after that one, since the installed version does the installing. Anisette switching
  servers by itself (patch 015) is unconfirmed: it only shows when a server is down.
- Not confirmed on a device: the multitask fixes for the window bar after an app exits, the dock icon
  after a long press, launch errors in native windows, and JIT after Restart App; and from v3.8.16030, the
  expiry banner and reminder following a refresh (patch 017) and the SideStore tabs without News and Browse
  (patch 018).
- GitHub often had no `xcode-27` Mac free on 2026-12-21 and 22. Reruns or `build_run` got both releases out.
