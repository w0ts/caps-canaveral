#!/bin/bash
# Sets the six secrets .github/workflows/release.yml needs, asking for each value (passwords are not echoed and
# never land in the shell history). The Developer ID name is read from this Mac's keychain.
# Usage: scripts/set-release-secrets.sh <TEAMID> [owner/repo]     (default repo: w0ts/caps-canaveral)
set -euo pipefail
TEAM="${1:?usage: $0 <TEAMID> [owner/repo]}"
REPO="${2:-w0ts/caps-canaveral}"

IDENTITY="$(security find-identity -v -p codesigning \
  | sed -n "s/.*\"\(Developer ID Application: .*($TEAM)\)\"$/\1/p" | head -1)"
[ -n "$IDENTITY" ] || { echo "no \"Developer ID Application\" identity for team $TEAM in the keychain" >&2; exit 1; }
echo "Repository: $REPO"
echo "Identity:   $IDENTITY"
echo

read -r -p "Path of the .p12 holding that certificate and its private key: " P12
P12="${P12/#\~/$HOME}"
[ -f "$P12" ] || { echo "no file at $P12" >&2; exit 1; }
read -r -s -p "Password of the .p12: " P12_PWD; echo
read -r -p "Apple ID used for notarization: " APPLE_ID
read -r -s -p "App-specific password for that Apple ID (appleid.apple.com): " NOTARY_PWD; echo
echo

base64 -i "$P12" | gh secret set MACOS_CERTIFICATE_P12 -R "$REPO"
printf '%s' "$P12_PWD" | gh secret set MACOS_CERTIFICATE_PWD -R "$REPO"
printf '%s' "$IDENTITY" | gh secret set DEVELOPER_ID_APP -R "$REPO"
printf '%s' "$TEAM" | gh secret set NOTARY_TEAM_ID -R "$REPO"
printf '%s' "$APPLE_ID" | gh secret set NOTARY_APPLE_ID -R "$REPO"
printf '%s' "$NOTARY_PWD" | gh secret set NOTARY_PASSWORD -R "$REPO"
echo
gh secret list -R "$REPO"
echo "All six set."
