#!/bin/bash
# Build the app for TestFlight and give the archive the entitlements it will ship with.
#
#   TEAM_ID=ABCDE12345 BUILD_NUMBER=42 scripts/archive-testflight.sh build/Filmcard.xcarchive
#
# The archive is built unsigned on purpose. With automatic signing, every run on a fresh CI machine
# would create another Apple Development certificate, until the team's limit is reached. The
# distribution signature comes at export (.github/workflows/testflight.yml), from a certificate
# Apple keeps.
#
# An unsigned archive carries no entitlements, and the export reads them from the app's signature.
# Without the App Group the app stops at launch, so this signs the app ad hoc with the resolved
# entitlements. The export replaces that signature.
#
# Uses the entitlements without iCloud and push: version 1 has no sync
# (FeatureFlags.iCloudSyncEnabled), and the CloudKit container for this
# bundle id has no production schema yet (docs/cloudkit-schema.md).
set -euo pipefail
cd "$(dirname "$0")/.."

archive="${1:?usage: $0 <path>.xcarchive}"
: "${TEAM_ID:?set TEAM_ID to the Apple developer team ID}"
: "${BUILD_NUMBER:?set BUILD_NUMBER}"
[[ "$TEAM_ID" =~ ^[A-Z0-9]{10}$ ]] || { echo "TEAM_ID must be ten capital letters or digits" >&2; exit 1; }
[[ "$BUILD_NUMBER" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || { echo "BUILD_NUMBER must look like 42 or 42.1" >&2; exit 1; }

# The shipping identifier, even where a Local.xcconfig overrides it for development builds.
base=$(sed -n 's/^APP_IDENTIFIER_BASE = *//p' Config/Base.xcconfig)
entitlements=Config/PersonalTeam-App.entitlements

xcodebuild archive -scheme FujiCookbook -configuration Release \
    -destination 'generic/platform=iOS' -archivePath "$archive" -quiet \
    APP_IDENTIFIER_BASE="$base" CURRENT_PROJECT_VERSION="$BUILD_NUMBER" \
    CODE_SIGNING_ALLOWED=NO

app="$archive/Products/Applications/FujiCookbook.app"
plist="$app/Info.plist"
buddy=/usr/libexec/PlistBuddy
group=$($buddy -c 'Print :FCAppGroupIdentifier' "$plist")
[[ "$($buddy -c 'Print :CFBundleIdentifier' "$plist")" == "$base" ]] || { echo "wrong bundle identifier" >&2; exit 1; }
[[ "$group" == "group.$base" ]] || { echo "wrong App Group: $group" >&2; exit 1; }

resolved=$(mktemp)
trap 'rm -f "$resolved"' EXIT
sed -e "s/\$(APP_GROUP_IDENTIFIER)/$group/g" \
    -e "s/\$(AppIdentifierPrefix)/$TEAM_ID./g" \
    -e "s/\$(APP_IDENTIFIER_BASE)/$base/g" "$entitlements" > "$resolved"
plutil -convert xml1 "$resolved"
$buddy -c "Add :application-identifier string $TEAM_ID.$base" "$resolved"
$buddy -c "Add :com.apple.developer.team-identifier string $TEAM_ID" "$resolved"
if grep -F '$(' "$resolved"; then
    echo "An entitlement still holds an unresolved build setting" >&2
    exit 1
fi

codesign --force --sign - --entitlements "$resolved" --generate-entitlement-der "$app"
scripts/check-entitlements.sh "$app" "$TEAM_ID" "$base"
echo "Archived $archive ($base, build $BUILD_NUMBER)"
