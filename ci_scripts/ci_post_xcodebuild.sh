#!/bin/bash
# After an archive, fail unless the signed app kept its App Group: without it the app stops at
# launch. Xcode Cloud delivers to TestFlight only when the action succeeds.
set -euo pipefail
[ "$CI_XCODEBUILD_ACTION" = archive ] || exit 0
[ "$CI_XCODEBUILD_EXIT_CODE" = 0 ] || exit 0

app=$(find "$CI_APP_STORE_SIGNED_APP_PATH" -maxdepth 3 \( -name '*.app' -o -name '*.ipa' \) | head -n 1)
[ -n "$app" ] || { echo "No signed app in $CI_APP_STORE_SIGNED_APP_PATH" >&2; exit 1; }
case "$app" in
    *.ipa)
        unpacked=$(mktemp -d)
        ditto -xk "$app" "$unpacked"
        app=$(find "$unpacked/Payload" -maxdepth 1 -name '*.app')
        ;;
esac
# A link to scripts/check-entitlements.sh, because the repository may be gone at this point.
./check-entitlements.sh "$app" "$CI_TEAM_ID" "$CI_BUNDLE_ID"
