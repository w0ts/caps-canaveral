# Caps Canaveral

> ## [→ w0ts.github.io/caps-canaveral](https://w0ts.github.io/caps-canaveral/)
> **What Caps Canaveral is, how to install and use it: on the site.**
> This README is for developers.

A macOS menu bar app (Swift 6, AppKit, no dependencies): Caps Lock opens a launcher for apps and System Settings
panes that remembers what was picked for each typed text. MIT.

## Layout

| Path | What |
|---|---|
| `Sources/CapsCanaveralCore/` | Pure logic, unit-tested: app and settings-pane index, matching, ranking, learned picks, key-mapping parsing, update check |
| `Sources/CapsCanaveral/` | The app: Caps Lock remap, hot keys, launcher panel, menu, self-update |
| `Tests/CapsCanaveralCoreTests/` | Tests of the core (`swift test`) |
| `Resources/` | `Info.plist` (the version lives here) and the app icon |
| `packaging/macos/` | Signing and notarization (`sign.sh`), the CI keychain (`keychain.sh`), the disk image (`dmg/`), the icon drawing (`icon/`) |
| `scripts/` | `make-app.sh` (wraps the binary in an .app), `package.sh` (the release build) |
| `site/`, `site.json` | The user site, laid out by the shared w0ts site builder and deployed by `.github/workflows/pages.yml` |

## Build

macOS 26 and Xcode (Swift 6.2+).

```bash
swift test            # the core
./build.sh            # this Mac only, signed ad hoc: installs to ~/Applications and relaunches
scripts/package.sh    # universal release: signed app, .dmg and .zip in dist/ (see the script for its environment)
```

An ad hoc build cannot update itself (the updater only installs builds signed by the running app's team).

## Release

Set `CFBundleShortVersionString` (and bump `CFBundleVersion`) in `Resources/Info.plist`, commit, then push a tag
`vX.Y.Z` with the same version. `.github/workflows/release.yml` runs on the w0ts org's Mac runner: it builds the
universal app, signs it with the Developer ID, notarizes the app and the disk image, and publishes the `.dmg` (for
people) and the `.zip` (for the app's updater) with their `.sha256` files. The signing secrets are the w0ts org
secrets, set once for all repos by `macos/set-signing-secrets.sh` in the github-runners repo.

The disk image is laid out by create-dmg through Finder, so a Finder window shows on the runner for a few seconds.
The app icon and the disk image background are drawn by `packaging/macos/icon/make-icon.sh` and
`packaging/macos/dmg/render-background.swift`; their outputs are committed.

## How it works

- **Caps Lock** is remapped to F18 with `hidutil property --set UserKeyMapping` (the mechanism behind the Modifier
  Keys setting), re-applied when a keyboard is connected and after sleep, and cleared on quit. The app never touches
  a `UserKeyMapping` it did not set, and a small watchdog shell clears the mapping if the app dies without quitting.
- **Hot keys** are Carbon `RegisterEventHotKey` keys (F18 and/or ⌘ Space): no Accessibility or Input Monitoring
  permission. Fast mode acts on the hot key's release event; a held hot key does not repeat.
- **The panel** is a borderless non-activating `NSPanel`, so the app the user was in stays frontmost. Its blur is
  clipped with a mask image, which also gives the window shadow its rounded shape.
- **The index** is a plain directory listing of `/Applications`, `/System/Applications`, `~/Applications` (three
  levels deep) plus Finder, refreshed in the background each time the launcher opens. System Settings panes are the
  ExtensionKit extensions in `/System/Library/ExtensionKit/Extensions` whose extension point is
  `com.apple.Settings.extension.ui`; each opens with `x-apple.systempreferences:<its bundle id>`.
- **Ranking**: exact name, name prefix, word prefix, initials, substring, letters in order. The pick for exactly the
  typed text comes first; a pick for a shorter prefix carries over only while the app still matches strongly
  (initials or better).
- **Learned picks** are a JSON file: `~/Library/Application Support/Caps Canaveral/picks.json`.
- **Updates**: the app asks GitHub for the latest release every six hours, and installs the release's `.zip` only
  when its checksum matches GitHub's digest and the app inside is signed by the running app's team.
