#!/bin/bash
# Local development build: builds Caps Canaveral for this Mac, signs it ad hoc, installs it to ~/Applications and
# relaunches it. Releases (universal, Developer ID, notarized, DMG) come from scripts/build-release.sh.
# Usage: ./build.sh             build + install + (re)launch
#        ./build.sh --no-launch build + install only
set -euo pipefail
cd "$(dirname "$0")"

EXECUTABLE="CapsCanaveral"
APP_SRC="$(scripts/make-app.sh build | tail -1)"
APP_DST="$HOME/Applications/$(basename "$APP_SRC")"
codesign --force --sign - --timestamp=none "$APP_SRC" >/dev/null

mkdir -p "$HOME/Applications"
# A plain kill makes the running copy quit cleanly, which gives Caps Lock back before the new copy takes it.
pkill -x "$EXECUTABLE" 2>/dev/null || true
for _ in $(seq 1 50); do pgrep -x "$EXECUTABLE" >/dev/null || break; sleep 0.1; done
rm -rf "$APP_DST"
ditto "$APP_SRC" "$APP_DST"
echo "installed: $APP_DST"

if [ "${1:-}" != "--no-launch" ]; then
  # Right after the old copy quits, LaunchServices can still refuse the open (-600): retry for a few seconds.
  for attempt in $(seq 1 10); do
    open "$APP_DST" 2>/dev/null && break
    [ "$attempt" = 10 ] && { echo "could not launch $APP_DST" >&2; exit 1; }
    sleep 0.5
  done
  echo "launched: press Caps Lock."
fi
