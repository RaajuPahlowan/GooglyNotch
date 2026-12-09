#!/bin/bash
# Build a Developer ID signed, notarized universal DMG. Credentials stay in Keychain.
set -euo pipefail

if [[ $# -ne 3 ]]; then
    echo "Usage: bash scripts/release-dmg.sh TEAM_ID 'Developer ID Application: Name (TEAM_ID)' NOTARY_KEYCHAIN_PROFILE" >&2
    exit 2
fi

release_team="$1"
release_identity="$2"
notary_profile="$3"
if [[ "$release_identity" != "Developer ID Application:"*"($release_team)" ]]; then
    echo "Use a Developer ID Application identity belonging to TEAM_ID." >&2
    exit 2
fi
if ! security find-identity -v -p codesigning | /usr/bin/grep -Fq "\"$release_identity\""; then
    echo "Developer ID Application certificate and private key not found in Keychain." >&2
    exit 1
fi

project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"
release_work="$(mktemp -d "${TMPDIR:-/tmp}/GooglyNotch-release.XXXXXX")"
echo "Release staging: $release_work"

# Team-prefixed macOS groups do not need a provisioning profile. Avoid embedding
# an old development profile when signing a direct-distribution build.
xcodebuild -project GooglyNotch.xcodeproj -scheme GooglyNotch \
    -configuration Release -destination 'generic/platform=macOS' \
    -derivedDataPath "$release_work/build" \
    DEVELOPMENT_TEAM="$release_team" CODE_SIGN_STYLE=Manual \
    CODE_SIGN_IDENTITY="$release_identity" CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
    PROVISIONING_PROFILE_SPECIFIER= PROVISIONING_PROFILE= \
    'ARCHS=arm64 x86_64' ONLY_ACTIVE_ARCH=NO build

release_app="$release_work/build/Build/Products/Release/GooglyNotch.app"
codesign --verify --deep --strict --verbose=2 "$release_app"
for release_bundle in "$release_app" "$release_app/Contents/PlugIns/GooglyNotchWidget.appex"; do
    codesign --display --entitlements - --xml "$release_bundle" > "$release_work/entitlements.plist"
    release_group="$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.application-groups:0' "$release_work/entitlements.plist")"
    if [[ "$release_group" != "$release_team.com.googlynotch.shared" ]]; then
        echo "Unexpected App Group in $release_bundle: $release_group" >&2
        exit 1
    fi
done

mkdir -p "$release_work/staging"
ditto "$release_app" "$release_work/staging/GooglyNotch.app"
ln -s /Applications "$release_work/staging/Applications"
hdiutil create -volname GooglyNotch -srcfolder "$release_work/staging" \
    -format UDZO "$release_work/GooglyNotch.dmg"
codesign --sign "$release_identity" --timestamp "$release_work/GooglyNotch.dmg"
xcrun notarytool submit "$release_work/GooglyNotch.dmg" \
    --keychain-profile "$notary_profile" --wait
# Stapling fails if notarization was rejected, so incomplete releases never
# overwrite the previous distribution files.
xcrun stapler staple "$release_work/GooglyNotch.dmg"
xcrun stapler validate "$release_work/GooglyNotch.dmg"
mkdir -p dist
ditto "$release_work/GooglyNotch.dmg" dist/GooglyNotch.dmg
echo "Ready to share: $project_root/dist/GooglyNotch.dmg"
