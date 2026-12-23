#!/bin/bash
# Builds the release binary and wraps it in "Caps Canaveral.app" inside <out-dir>. Unsigned: build.sh signs ad hoc,
# scripts/build-release.sh signs with the Developer ID.
#   scripts/make-app.sh <out-dir>              this Mac's architecture (quick local builds)
#   scripts/make-app.sh <out-dir> --universal  Apple silicon + Intel (releases)
set -euo pipefail
cd "$(dirname "$0")/.."
[ $# -ge 1 ] || { echo "usage: $0 <out-dir> [--universal]" >&2; exit 2; }
OUT="$1"
ARCH_ARGS=()
[ "${2:-}" = "--universal" ] && ARCH_ARGS=(--arch arm64 --arch x86_64)
# JOBS caps the compiler's parallelism (the release workflow sets half the cores of the shared Mac).
[ -n "${JOBS:-}" ] && ARCH_ARGS+=(-j "$JOBS")

swift build -c release --quiet ${ARCH_ARGS[@]+"${ARCH_ARGS[@]}"}
BIN_DIR="$(swift build -c release --show-bin-path ${ARCH_ARGS[@]+"${ARCH_ARGS[@]}"})"

APP="$OUT/Caps Canaveral.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/CapsCanaveral" "$APP/Contents/MacOS/CapsCanaveral"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
echo "$APP"
