#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
prepare() {
python3 scripts/check-version.py
mkdir -p build/preview
xcodebuild -version
swift scripts/generate-icon.swift DaymarkApp/Assets.xcassets/AppIcon.appiconset/AppIcon.png
xcodegen generate
xcodebuild -project Daymark.xcodeproj -scheme Daymark -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath DerivedData/Preview CODE_SIGNING_ALLOWED=NO build-for-testing
xcrun simctl list devices available --json > build/preview/devices.json
device=$(python3 - <<'PY'
import json
with open('build/preview/devices.json') as f: data=json.load(f)
runtimes=sorted((r for r in data['devices'] if 'iOS-26' in r), key=lambda r: tuple(int(v) for v in r.split('iOS-')[1].split('-')), reverse=True)
phones=[d for runtime in runtimes for d in data['devices'][runtime] if d['name'].startswith('iPhone') and d['isAvailable']]
if not phones: raise SystemExit('No available iOS 26 iPhone simulator')
phone=next((d for d in phones if d['name']=='iPhone 17'),phones[0])
with open('build/preview/device.txt','w') as f: f.write(phone['name']+'\n'+phone['udid']+'\n')
print(phone['udid'])
PY
)
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcrun simctl status_bar "$device" override --time '9:41' --dataNetwork wifi --wifiMode active --wifiBars 3 --batteryState charged --batteryLevel 100
app='DerivedData/Preview/Build/Products/Debug-iphonesimulator/Daymark.app'
codesign --force --sign - --entitlements Config/Daymark.entitlements "$app/PlugIns/DaymarkWidget.appex"
codesign --force --sign - --entitlements Config/Daymark.entitlements "$app"
xcrun simctl install "$device" "$app"
xcrun simctl launch "$device" app.daymark.ios
# Allow launch and SwiftUI's first layout to settle before capturing the real display.
sleep 5
xcrun simctl io "$device" screenshot build/preview/Daymark-iPhone.png
xcrun simctl terminate "$device" app.daymark.ios
}
run_tests() {
local device
 device=$(tail -n 1 build/preview/device.txt)
local filters=("-parallel-testing-enabled" "NO")
if [ "${DAYMARK_TEST_SCOPE:-all}" = settings ]; then
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testSettingsAndScreenshots")
elif [ "${DAYMARK_TEST_SCOPE:-all}" = motion ]; then
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testMainAreaCardNavigation")
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testEditorCancellationAndHapticPreference")
elif [ "${DAYMARK_TEST_SCOPE:-all}" = widgets ]; then
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testWidgetConfigurationAndScreenshots")
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testWidgetKitHomeScreenInstallationAndScreenshot")
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testWidgetLinksProtectDrafts")
elif [ "${DAYMARK_TEST_SCOPE:-all}" = regressions ]; then
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testVisualHierarchyAndLongNames")
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testWidgetKitHomeScreenInstallationAndScreenshot")
elif [ "${DAYMARK_TEST_SCOPE:-all}" = configurations ]; then
  filters+=("-only-testing:DaymarkUITests/DaymarkUITests/testWidgetConfigurationAndScreenshots")
fi
# Exercise the same booted device; avoid a second boot cycle.
# Preserve named screenshot attachments from real UI interactions.
xcodebuild test-without-building -project Daymark.xcodeproj -scheme Daymark -configuration Debug \
  -destination "platform=iOS Simulator,id=$device" -derivedDataPath DerivedData/Preview \
  -resultBundlePath build/preview/UITests.xcresult CODE_SIGNING_ALLOWED=NO \
  "${filters[@]}" -test-timeouts-enabled YES \
  -maximum-test-execution-time-allowance 300 -default-test-execution-time-allowance 300
}
finish() {
local device
 device=$(tail -n 1 build/preview/device.txt)
xcrun simctl ui "$device" appearance dark
xcrun simctl launch "$device" app.daymark.ios
sleep 3
xcrun simctl io "$device" screenshot build/preview/Daymark-dark.png
xcrun simctl shutdown "$device"
}
case "${1:-all}" in
  prepare) prepare ;;
  test) run_tests ;;
  finish) finish ;;
  all) prepare; run_tests; finish ;;
  *) exit 2 ;;
esac
