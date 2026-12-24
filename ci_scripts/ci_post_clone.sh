#!/bin/bash
# Xcode Cloud runs this after cloning, before every action: it fills in the per-developer settings
# that a build on a Mac takes from Config/Local.xcconfig, which is never committed.
set -euo pipefail
cd "$CI_PRIMARY_REPOSITORY_PATH"

if grep -n 'DEVELOPMENT_TEAM' FujiCookbook.xcodeproj/project.pbxproj; then
    echo "DEVELOPMENT_TEAM belongs in Config/Local.xcconfig, not the project file." >&2
    exit 1
fi
if [ -e Config/Local.xcconfig ]; then
    echo "Config/Local.xcconfig is per-developer and must not be committed." >&2
    exit 1
fi

# An app fills the iPhone Duo's open display only when it is built with the iOS 27.1 SDK or later.
sdk=$(xcrun --sdk iphoneos --show-sdk-version)
if [ "$(printf '27.1\n%s\n' "$sdk" | sort -V | head -n 1)" != 27.1 ]; then
    echo "iOS SDK $sdk is older than 27.1; choose a newer Xcode in the workflow." >&2
    exit 1
fi

# The entitlements without iCloud and push: the CloudKit container for this bundle id has no
# production schema yet (docs/cloudkit-schema.md).
printf 'DEVELOPMENT_TEAM = %s\nFC_APP_ENTITLEMENTS = Config/PersonalTeam-App.entitlements\n' \
    "$CI_TEAM_ID" > Config/Local.xcconfig
