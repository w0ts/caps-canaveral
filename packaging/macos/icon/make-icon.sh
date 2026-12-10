#!/bin/bash
# Renders the app icon and writes Resources/AppIcon.icns (committed; run again only after changing the drawing).
set -euo pipefail
cd "$(dirname "$0")/../../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
swift packaging/macos/icon/render-icon.swift "$work/AppIcon.iconset" >/dev/null
iconutil -c icns "$work/AppIcon.iconset" -o Resources/AppIcon.icns
echo "wrote Resources/AppIcon.icns"
