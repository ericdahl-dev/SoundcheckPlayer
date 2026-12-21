#!/usr/bin/env bash
# Fails unless the Mac app is signed with the App Sandbox and both network entitlements.
# network.server is what lets Find mixers read the mixers' replies on an unconnected UDP socket (#215); a build
# without it installs fine and the scan silently finds nothing. Modeled on ShowRecorder's scripts/preflight.sh.
#
# Usage: scripts/check_mac_entitlements.sh <path to the signed .app>
#        scripts/check_mac_entitlements.sh <path to an entitlements XML file>   (for testing the logic off a Mac)
set -euo pipefail

target="${1:?usage: check_mac_entitlements.sh <signed .app or entitlements XML file>}"
if [ -d "$target" ]; then
  xml="$(codesign -d --entitlements - --xml "$target" 2>/dev/null)"
else
  xml="$(cat "$target")"
fi

echo "Entitlements found in $target:"
printf '%s\n' "$xml" | grep -o 'com\.apple\.[A-Za-z0-9._-]*</key><[a-z]*/>' | sed 's#</key>#  #' || true

flat="$(printf '%s' "$xml" | tr -d '[:space:]')"
missing=0
for key in com.apple.security.app-sandbox com.apple.security.network.client com.apple.security.network.server; do
  if ! printf '%s' "$flat" | grep -q "<key>$key</key><true/>"; then
    echo "::error::Mac app is not signed with $key = true"
    missing=1
  fi
done
[ "$missing" -eq 0 ] && echo "OK: app-sandbox, network.client and network.server are all present."
exit "$missing"
