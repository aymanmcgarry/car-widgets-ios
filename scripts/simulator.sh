#!/bin/bash
# Builds the app, runs every test and takes pictures of the phone and the simulated car screen.
# iOS 26.2, because test purchases are broken in the 26.3 to 26.5 simulators.
set -x
OUT="$PWD/out"; mkdir -p "$OUT"
UDID=$(xcrun simctl create car "iPhone 17" com.apple.CoreSimulator.SimRuntime.iOS-26-2)
xcrun simctl boot "$UDID"
swiftc -O scripts/car_touch.swift -o /tmp/car_touch &
xcodebuild build-for-testing -project Dashpane.xcodeproj -scheme Dashpane -destination "id=$UDID" \
  -derivedDataPath dd CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build.log" 2>&1
CODE=$?; grep -E "error:|BUILD" "$OUT/build.log"; [ $CODE = 0 ] || exit 1
open -a Simulator --args -CurrentDeviceUDID "$UDID"
xcrun simctl bootstatus "$UDID"
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100
osascript <<'A'
tell application "Simulator" to activate
delay 3
tell application "System Events" to tell process "Simulator"
  click menu item "CarPlay" of menu 1 of menu item "External Displays" of menu 1 of menu bar item "I/O" of menu bar 1
end tell
A
perl -e 'alarm 600; exec @ARGV' xcodebuild test-without-building -project Dashpane.xcodeproj -scheme Dashpane \
  -destination "id=$UDID" -derivedDataPath dd -parallel-testing-enabled NO -resultBundlePath "$OUT/r.xcresult" > "$OUT/test.log" 2>&1
RESULT=$?; grep -E "error:|passed|failed" "$OUT/test.log"
# The car screen: its first page, the page to the left where widgets live, and its settings.
car() { screencapture -x "$OUT/mac-$1.png"; perl -e 'alarm 20; exec @ARGV' xcrun simctl io "$UDID" screenshot --display=TVOut "$OUT/car-$1.png"; }
osascript -e 'tell application "Simulator" to activate' -e 'tell application "System Events" to tell process "Simulator" to perform action "AXRaise" of (first window whose name contains "CarPlay")'
P=$(osascript -e 'tell application "System Events" to tell process "Simulator" to get position of (first window whose name contains "CarPlay")'); echo "window $P" | tee "$OUT/window.txt"
X=${P%%,*}; Y=${P##*, }
car 1-start
/tmp/car_touch $((X+110)) $((Y+230)) $((X+420)) $((Y+230)); sleep 3; car 2-swiped
/tmp/car_touch $((X+53)) $((Y+273)); sleep 3
/tmp/car_touch $((X+375)) $((Y+110)); sleep 3; car 3-settings
/tmp/car_touch $((X+230)) $((Y+270)) $((X+230)) $((Y+70)); sleep 3; car 4-settings-more
xcrun xcresulttool export attachments --path "$OUT/r.xcresult" --output-path "$OUT/shots"
rm -rf "$OUT/r.xcresult"; exit $RESULT
