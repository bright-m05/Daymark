#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 scripts/check-version.py
xcodebuild -version
swift scripts/generate-icon.swift DaymarkApp/Assets.xcassets/AppIcon.appiconset/AppIcon.png
xcodegen generate
swift test --package-path DaymarkCore
# Compile both targets against the simulator as a separate compatibility check.
xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath DerivedData/Simulator CODE_SIGNING_ALLOWED=NO build
xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath DerivedData/Device CODE_SIGNING_ALLOWED=NO build
app='DerivedData/Device/Build/Products/Release-iphoneos/Daymark.app'
extension="$app/PlugIns/DaymarkWidget.appex"
test -d "$extension"
# Ad-hoc signatures are NOT installable signing. They preserve the entitlements
# for SideStore to discover, then re-sign with the user's provisioning profiles.
# Nested extension must be sealed first; never use --deep to mask missing targets.
codesign --force --sign - --entitlements Config/Daymark.entitlements --generate-entitlement-der "$extension"
codesign --force --sign - --entitlements Config/Daymark.entitlements --generate-entitlement-der "$app"
codesign --verify --deep --strict "$app"
mkdir -p build
codesign --display --entitlements - --xml "$app" > build/app-entitlements.plist
codesign --display --entitlements - --xml "$extension" > build/widget-entitlements.plist
python3 scripts/verify-artifact.py "$app"
package="$(mktemp -d)"
trap 'rm -rf "$package"' EXIT
mkdir "$package/Payload"
ditto "$app" "$package/Payload/Daymark.app"
(cd "$package" && zip -qry "$OLDPWD/build/Daymark-SideStore.ipa" Payload)
shasum -a 256 build/Daymark-SideStore.ipa > build/SHA256SUMS.txt
