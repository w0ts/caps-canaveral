# Caps Canaveral

An ultra-light app launcher for macOS. Press **Caps Lock**, type a few letters, press **Return**.

- **Apps only.** No files, no web, no calculator: it lists the `.app` bundles in `/Applications`,
  `/System/Applications`, `~/Applications` (and their subfolders) plus Finder.
- **It learns.** The app you open after typing some letters is remembered for exactly those letters. Next time
  it is first in the list and already selected, so the same letters + Return open it again. Longer text falls
  back to the pick of its longest remembered prefix, as long as that app still matches what you type. The last
  pick wins.
- **Caps Lock is taken over** on every keyboard while the app runs: it no longer types capitals. Quitting the
  app gives Caps Lock back.

## Keys

| Key | Does |
| --- | --- |
| Caps Lock (or ⌘ Space, see below) | open / close the launcher |
| ↓ ↑ or Tab / ⇧ Tab | move the selection |
| Return or a click | open the selected app |
| Esc, or a click elsewhere | close |

## Settings (menu bar icon)

- **Open with**: Caps Lock, ⌘ Space (Caps Lock then does nothing), or both. For ⌘ Space, turn off Spotlight's
  own shortcut in System Settings › Keyboard › Keyboard Shortcuts › Spotlight; the menu warns while it is on.
- **Open at Login**.
- **Forget Learned Picks**.

## How it works

- Caps Lock is remapped to F18 with `hidutil property --set` (the mechanism behind the Modifier Keys setting),
  re-applied when a keyboard is connected and after sleep, and cleared on quit. This replaces any other
  `UserKeyMapping` set with `hidutil` while the app runs.
- The launcher key is a Carbon global hot key (F18 and/or ⌘ Space). No Accessibility or Input Monitoring
  permission is needed.
- Learned picks are a small JSON file: `~/Library/Application Support/Caps Canaveral/picks.json`.

## Install

Download the `.dmg` from the [latest release](https://github.com/w0ts/caps-canaveral/releases/latest), drag the app
into Applications, open it. It updates itself from GitHub releases (menu: **Update to …**, **Check for Updates**).

## Build

Needs macOS 26 and Xcode (Swift 6.2+).

```bash
swift test            # matching, memory, key mapping, update-check logic
./build.sh            # this Mac only, signed ad hoc: installs to ~/Applications and relaunches
scripts/package.sh    # universal release: signed app, .dmg and .zip in dist/ (see the script for its env)
```

## Release

Set `CFBundleShortVersionString` in `Resources/Info.plist`, commit, then push a tag `vX.Y.Z` with the same
version. `.github/workflows/release.yml` builds, signs with the Developer ID, notarizes, and publishes the `.dmg`
(for people) and the `.zip` (for the app's updater) with their `.sha256` files. It needs the repository secrets
listed at the top of the workflow (the same ones as Claude Voice and Fades).

The app icon and the disk image background are drawn by `packaging/macos/icon/make-icon.sh` and
`packaging/macos/dmg/render-background.swift`; their outputs are committed.

## License

MIT, © 2026 w0ts.
