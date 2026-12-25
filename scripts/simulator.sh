#!/bin/bash
# Builds the app, runs the tests on simulated devices and takes pictures.  Usage: simulator.sh ios26 | ios27
# Test purchases run on iOS 26.2, because Apple's test store is broken in the 26.3 to 26.5 simulators.
# The simulated car screen offers no widgets, so the car itself has to be checked with a real iPhone.
set -x
SET=$1; OUT="$PWD/out"; RESULTS="$PWD/results"; mkdir -p "$OUT" "$RESULTS"; FAILED=0
FLAGS=(-project Carglance.xcodeproj -scheme Carglance -derivedDataPath dd)

# run NAME DEVICE RUNTIME LIMIT-IN-SECONDS TEST-OPTIONS...
run() {
  local name=$1 device=$2 runtime=$3 limit=$4 id code; shift 4
  id=$(xcrun simctl create "$name" "$device" "com.apple.CoreSimulator.SimRuntime.$runtime") || { echo "RESULT $name: no such device"; return 1; }
  xcrun simctl bootstatus "$id" -b > /dev/null
  # The clock widget shows the real time, so the bar above it does too.
  xcrun simctl status_bar "$id" override --batteryState charged --batteryLevel 100
  perl -e 'alarm shift; exec @ARGV' "$limit" xcodebuild test-without-building "${FLAGS[@]}" -destination "id=$id" \
    -parallel-testing-enabled NO -resultBundlePath "$RESULTS/$name.xcresult" "$@" > "$OUT/$name.log" 2>&1
  code=$?
  grep -E "error:|' (passed|failed)|^AUDIT ISSUE|RANDOM|INTERRUPTED|PLAN" "$OUT/$name.log"
  echo "RESULT $name: $code"
  xcrun xcresulttool export attachments --path "$RESULTS/$name.xcresult" --output-path "$OUT/shots-$name" > /dev/null
  xcrun simctl shutdown "$id"
  return $code
}

xcodebuild build-for-testing "${FLAGS[@]}" -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build.log" 2>&1
CODE=$?; grep -E "error:|warning: |BUILD" "$OUT/build.log"; [ $CODE = 0 ] || exit 1

# How much memory the app uses, every 15 seconds.
( while sleep 15; do ps axo rss,command | awk -v t="$(date +%T)" '/Carglance.app\/Carglance/ && !/awk/ {print t, int($1/1024) " MB"}'; done > "$OUT/memory.txt" ) &
MEMORY=$!

TOUR=-only-testing:CarglanceUITests/TourTests
BUY="-skip-testing:CarglanceUITests/TourTests/testBuyingPlusFromTheName -skip-testing:CarglanceUITests/TourTests/testPlusOpensByItselfOnlyOnce"
if [ "$SET" = ios26 ]; then
  run iphone17 "iPhone 17" iOS-26-2 2400 -skip-testing:CarglanceUITests/StoreTests || FAILED=1
  run iphone-se "iPhone SE (3rd generation)" iOS-26-2 900 $TOUR || FAILED=1
  # Pictures for the store page and the website, with the car from design/store-car.
  TEST_RUNNER_STORE_CAR="$PWD/design/store-car" run store "iPhone 17" iOS-26-2 600 -only-testing:CarglanceUITests/StoreTests || FAILED=1
  # The first iOS the app runs on, when this Mac has it.
  if xcrun simctl create oldest "iPhone 17" com.apple.CoreSimulator.SimRuntime.iOS-26-0; then
    run ios26-0 "iPhone 17" iOS-26-0 600 $TOUR/testEveryScreen $TOUR/testNewPersonLooksAroundThenPicksAPhoto || FAILED=1
  else echo "RESULT ios26-0: NOT CHECKED, this Mac has:"; xcrun simctl list runtimes; fi
  scripts/check_release.sh || FAILED=1
else
  run iphone17 "iPhone 17" iOS-27-2 2400 -skip-testing:CarglanceUITests/StoreTests -skip-testing:CarglanceTests/PurchaseTests $BUY || FAILED=1
  run iphone18-pro-max "iPhone 18 Pro Max" iOS-27-2 900 $TOUR $BUY || FAILED=1
  run ipad "iPad (A16)" iOS-27-2 1200 $TOUR -only-testing:CarglanceUITests/RandomTapTests $BUY || FAILED=1
  # Some Macs cannot make this one. Then it is said here and checked on another run.
  if xcrun simctl create probe "iPhone Duo" com.apple.CoreSimulator.SimRuntime.iOS-27-2; then
    run iphone-duo "iPhone Duo" iOS-27-2 300 $TOUR/testEveryScreen || FAILED=1
  else echo "RESULT iphone-duo: NOT CHECKED, no such device on this Mac"; fi
  # Only to learn whether Apple's test store works again. It does not decide the result.
  run purchases-ios27 "iPhone 17" iOS-27-2 300 -only-testing:CarglanceTests/PurchaseTests
fi
kill $MEMORY
exit $FAILED
