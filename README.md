# Caps Canaveral

> ## [→ w0ts.github.io/caps-canaveral](https://w0ts.github.io/caps-canaveral/)
> **What Caps Canaveral is, how to install and use it: on the site.**
> This README is for developers.

A macOS menu bar app (Swift 6, AppKit): Caps Lock opens a launcher for apps and System Settings
panes that remembers what was picked for each typed text. MIT.

## Layout

| Path | What |
|---|---|
| `Sources/CapsCanaveralCore/` | Pure logic, unit-tested: app and settings-pane index, matching, ranking, learned picks, key-mapping parsing |
| `Sources/CapsCanaveral/` | The app: Caps Lock remap, hot keys, launcher panel, menu |
| `Tests/CapsCanaveralCoreTests/` | Tests of the core (`swift test`) |
| `Resources/` | `Info.plist` (the version lives here) and the app icon |
| `packaging/macos/` | The entitlements and the icon drawing (`icon/make-icon.sh`) |
| `mac-app.json` | The app's name, files and disk image look, for [mac-app-kit](https://github.com/w0ts/mac-app-kit) |
| `scripts/` | `make-app.sh` (wraps the binary in an .app), `build-release.sh` (the universal, signed one) |
| `site/`, `site.json` | The user site, laid out by the shared w0ts site builder and deployed by `.github/workflows/pages.yml` |

## Build

macOS 26 and Xcode (Swift 6.2+).

```bash
swift test            # the core
./build.sh            # this Mac only, signed ad hoc: installs to ~/Applications and relaunches
```

An ad hoc build cannot update itself (the updater only installs builds signed by the running app's team).

## Release

Bump `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`, commit, then push a tag `vX.Y.Z`
with the same version. `.github/workflows/release.yml` hands over to [mac-app-kit](https://github.com/w0ts/mac-app-kit),
shared by the w0ts Mac apps: it signs, notarizes and publishes the `.dmg` (for people) and the `.zip` (for the app's
updater). The updater comes from there too (`AppUpdater`).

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
