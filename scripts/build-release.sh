#!/bin/bash
# The app for a release: universal, version $VERSION, signed with $DEVELOPER_ID_APP. Called by the release workflow of
# w0ts/mac-app-kit (KIT=<its folder>), which then notarizes and packages what mac-app.json names.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${VERSION:?is not set}"
rm -rf build/release
APP="$(scripts/make-app.sh build/release --universal | tail -1)"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP/Contents/Info.plist"
"${KIT:-.mac-app-kit}/scripts/sign.sh" "$APP" packaging/macos/entitlements.plist
