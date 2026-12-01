#!/usr/bin/env bash
# Boots a simulator, installs the freshly built app and captures every demo state.
# Run after the simulator build; output goes to ./shots.
set -euo pipefail

APP="build/Build/Products/Debug-iphonesimulator/Prior.app"
BUNDLE_ID="com.keremsekerci.prior"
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

# shoot <file name> <status bar time> <demo state> [extra launch arguments...]
shoot() {
  local name="$1" time="$2" state="$3"
  shift 3
  xcrun simctl status_bar "$UDID" override --time "$time" || true
  xcrun simctl launch "$UDID" "$BUNDLE_ID" -demoState "$state" "$@"
  sleep 6
  xcrun simctl io "$UDID" screenshot "$OUT/$name.png"
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" || true
}

# Warm-up launch: the very first launch after install can be captured before the first frame is drawn.
xcrun simctl launch "$UDID" "$BUNDLE_ID" -demoState morning
sleep 8
xcrun simctl terminate "$UDID" "$BUNDLE_ID" || true

shoot morning 07:30 morning
shoot morning-yes-70 07:30 morning -demoDrag 0.35
shoot morning-no-97 07:30 morning -demoDrag 0.62 -demoLeft YES
shoot recover 07:30 recover
shoot locked 15:46 locked
shoot report 22:04 report
shoot report-yes 22:04 report -demoDrag 0.4
shoot night 22:04 night
shoot night-open 22:04 night -demoOpen YES

xcrun simctl shutdown "$UDID" || true
ls -la "$OUT"
