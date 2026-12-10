#!/bin/bash
# Release packaging: universal app, signed (and notarized when the credentials are set), then the disk image
# people download and the zip the app's own updater installs. Leaves in dist/:
#   Caps-Canaveral-vX.Y.Z.dmg, Caps-Canaveral-vX.Y.Z.zip, and a .sha256 for each.
# Used by .github/workflows/release.yml and usable by hand. Environment (all optional):
#   DEVELOPER_ID_APP     "Developer ID Application: Name (TEAMID)"; without it everything is signed ad hoc
#   CODESIGN_KEYCHAIN    keychain holding that identity (default: the login keychain)
#   NOTARY_APPLE_ID, NOTARY_TEAM_ID, NOTARY_PASSWORD
#                        all three: the app and the disk image are notarized and stapled
#   CREATE_DMG           path to create-dmg (default: create-dmg on the PATH)
#   TAG                  the release tag; refused unless it is v<CFBundleShortVersionString>
set -euo pipefail
cd "$(dirname "$0")/.."

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
if [ -n "${TAG:-}" ] && [ "$TAG" != "v$VERSION" ]; then
  echo "tag $TAG does not match the version in Resources/Info.plist ($VERSION)" >&2
  exit 1
fi
NAME="Caps-Canaveral-v$VERSION"

rm -rf build/release dist
mkdir -p build/release dist
APP="$(scripts/make-app.sh build/release --universal | tail -1)"
lipo -archs "$APP/Contents/MacOS/CapsCanaveral"

packaging/macos/sign.sh "$APP"
ditto -c -k --keepParent "$APP" "dist/$NAME.zip"
packaging/macos/dmg/make-dmg.sh "$APP" "dist/$NAME.dmg"
packaging/macos/sign.sh "dist/$NAME.dmg"

(cd dist && for f in "$NAME.dmg" "$NAME.zip"; do shasum -a 256 "$f" > "$f.sha256"; done)
ls -l dist
