#!/usr/bin/env bash
# Boots a simulator, installs the freshly built app and captures every demo state.
# Run after the simulator build; output goes to ./shots.
set -euo pipefail

APP="build/Build/Products/Debug-iphonesimulator/Prior.app"
BUNDLE_ID="app.prior.ios"
OUT="shots"

if [ ! -d "$APP" ]; then
  echo "App not found at $APP" >&2
  exit 1
fi

UDID=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
devices = json.load(sys.stdin)["devices"]
for runtime in sorted(devices, reverse=True):
    if "iOS" not in runtime:
        continue
    for device in devices[runtime]:
        if device["name"].startswith("iPhone"):
            print(device["udid"])
            sys.exit(0)
sys.exit(1)
')

echo "Using simulator $UDID"
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b
xcrun simctl install "$UDID" "$APP"
mkdir -p "$OUT"

shoot() {
  local state="$1" time="$2"
  xcrun simctl status_bar "$UDID" override --time "$time" || true
  xcrun simctl launch "$UDID" "$BUNDLE_ID" -demoState "$state"
  sleep 6
  xcrun simctl io "$UDID" screenshot "$OUT/$state.png"
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" || true
}

shoot morning 07:30
shoot locked 15:46
shoot report 22:04
shoot night 22:04

xcrun simctl shutdown "$UDID" || true
ls -la "$OUT"
