#!/bin/bash
# Fail unless an app's signature carries the App Group and the Keychain group the app needs.
#
#   scripts/check-entitlements.sh <path>.app <team id> <bundle id>
set -euo pipefail

app="${1:?app}" team="${2:?team id}" base="${3:?bundle id}"
signed=$(mktemp)
trap 'rm -f "$signed"' EXIT
codesign -d --entitlements - --xml "$app" > "$signed" 2>/dev/null

check() {
    local value
    value=$(/usr/libexec/PlistBuddy -c "Print :$1" "$signed" 2>/dev/null || true)
    [[ "$value" == "$2" ]] || { echo "Entitlement $1 is '$value', expected '$2'" >&2; exit 1; }
}
check com.apple.security.application-groups:0 "group.$base"
check keychain-access-groups:0 "$team.$base"
check application-identifier "$team.$base"
echo "Entitlements are complete"
