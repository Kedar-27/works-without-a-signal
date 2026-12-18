#!/usr/bin/env bash
# Prints the UDID of the iPhone simulator to use.
# Order: $SIMULATOR_UDID, a booted iPhone, then the first available iPhone.
set -euo pipefail

if [[ -n "${SIMULATOR_UDID:-}" ]]; then
  echo "$SIMULATOR_UDID"
  exit 0
fi

uuid='[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}'
udid=$(xcrun simctl list devices booted | grep -E '^\s+iPhone' | grep -oE "$uuid" | head -1 || true)
if [[ -z "$udid" ]]; then
  udid=$(xcrun simctl list devices available | grep -E '^\s+iPhone' | grep -oE "$uuid" | head -1 || true)
fi
if [[ -z "$udid" ]]; then
  echo "No iPhone simulator found. Install one from Xcode > Settings > Components." >&2
  exit 1
fi
echo "$udid"
