#!/bin/bash
# Opens the simulated car screen, adds the Photo widget through Settings, and saves pictures of it.
set -x
OUT="$PWD/out"; mkdir -p "$OUT"
UDID=$(xcrun simctl create car "iPhone 17" com.apple.CoreSimulator.SimRuntime.iOS-26-5)
xcrun simctl boot "$UDID"
open -a Simulator --args -CurrentDeviceUDID "$UDID"
xcodebuild build-for-testing -project Dashpane.xcodeproj -scheme Dashpane -destination "id=$UDID" \
  -derivedDataPath dd CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build.log" 2>&1
CODE=$?; grep -E "error:|BUILD" "$OUT/build.log"; [ $CODE = 0 ] || exit 1
xcrun simctl bootstatus "$UDID"
osascript <<'A' 2>&1 | tee "$OUT/menu.txt"
tell application "Simulator" to activate
delay 3
tell application "System Events" to tell process "Simulator"
  set m to menu 1 of menu item "External Displays" of menu 1 of menu bar item "I/O" of menu bar 1
  log (name of every menu item of m)
  click menu item "CarPlay" of m
  delay 8
  log (name of every window)
end tell
A
car() { screencapture -x "$OUT/mac-$1.png"; perl -e 'alarm 20; exec @ARGV' xcrun simctl io "$UDID" screenshot --display=TVOut "$OUT/car-$1.png"; }
xcrun simctl io "$UDID" enumerate > "$OUT/displays.txt" 2>&1
car before
perl -e 'alarm 420; exec @ARGV' xcodebuild test-without-building -project Dashpane.xcodeproj -scheme Dashpane \
  -destination "id=$UDID" -derivedDataPath dd -resultBundlePath "$OUT/r.xcresult" > "$OUT/test.log" 2>&1
grep -E "error:|passed|failed" "$OUT/test.log"
xcrun simctl launch "$UDID" com.apple.springboard; sleep 5
car after
xcrun xcresulttool export attachments --path "$OUT/r.xcresult" --output-path "$OUT/shots"
rm -rf "$OUT/r.xcresult"; true
