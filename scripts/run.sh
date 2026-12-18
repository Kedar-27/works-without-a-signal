#!/usr/bin/env bash
# Builds the app, boots an iPhone simulator, installs and launches it.
set -euo pipefail
cd "$(dirname "$0")/.."

UDID=$(scripts/pick-simulator.sh)
BUNDLE_ID=com.example.fieldvisits
DERIVED=build/DerivedData

echo "▸ Simulator $UDID"
xcrun simctl boot "$UDID" 2>/dev/null || true
open -a Simulator --args -CurrentDeviceUDID "$UDID" 2>/dev/null \
  || open -a "$(xcode-select -p)/Applications/Simulator.app" --args -CurrentDeviceUDID "$UDID" 2>/dev/null \
  || echo "  (couldn't open the Simulator window; the app still installs on the booted device)"

echo "▸ Building"
xcodebuild -project FieldVisits.xcodeproj -scheme FieldVisits -configuration Debug \
  -destination "id=$UDID" -derivedDataPath "$DERIVED" -quiet build

echo "▸ Installing and launching"
xcrun simctl install "$UDID" "$DERIVED/Build/Products/Debug-iphonesimulator/FieldVisits.app"
xcrun simctl launch "$UDID" "$BUNDLE_ID"
