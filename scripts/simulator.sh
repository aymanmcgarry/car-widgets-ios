#!/bin/bash
# Builds the app, runs every test and takes pictures. The simulated car screen offers no widgets,
# so the car itself has to be checked with a real iPhone.
# iOS 26.2, because test purchases are broken in the 26.3 to 26.5 simulators.
set -x
OUT="$PWD/out"; mkdir -p "$OUT"
UDID=$(xcrun simctl create car "iPhone 17" com.apple.CoreSimulator.SimRuntime.iOS-26-2)
xcrun simctl boot "$UDID"
xcodebuild build-for-testing -project Dashpane.xcodeproj -scheme Dashpane -destination "id=$UDID" \
  -derivedDataPath dd CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build.log" 2>&1
CODE=$?; grep -E "error:|BUILD" "$OUT/build.log"; [ $CODE = 0 ] || exit 1
xcrun simctl bootstatus "$UDID"
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100
perl -e 'alarm 600; exec @ARGV' xcodebuild test-without-building -project Dashpane.xcodeproj -scheme Dashpane \
  -destination "id=$UDID" -derivedDataPath dd -parallel-testing-enabled NO -resultBundlePath "$OUT/r.xcresult" > "$OUT/test.log" 2>&1
RESULT=$?; grep -E "error:|passed|failed" "$OUT/test.log"
xcrun xcresulttool export attachments --path "$OUT/r.xcresult" --output-path "$OUT/shots"
rm -rf "$OUT/r.xcresult"; exit $RESULT
