#!/usr/bin/env bash
# Runs the Swift Testing suite on an iPhone simulator.
set -euo pipefail
cd "$(dirname "$0")/.."

UDID=$(scripts/pick-simulator.sh)
xcodebuild -project FieldVisits.xcodeproj -scheme FieldVisits \
  -destination "id=$UDID" -derivedDataPath build/DerivedData test
