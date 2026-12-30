#!/bin/bash
# Builds the app, runs the tests on simulated devices and takes pictures.  Usage: simulator.sh ios26 | ios26-changed | ios26-ends | ios26-again | ios26-top | ios26-road | ios27 | ios27-changed | ios27-money | ios27-again | ios27-rest | ios27-top | ios27-road | arabic | arabic-changed
# Test purchases run on iOS 26.2, because Apple's test store is broken in the 26.3 to 26.5 simulators.
# The simulated car screen offers no widgets, so the car itself has to be checked with a real iPhone.
set -x
SET=$1; OUT="$PWD/out"; RESULTS="$PWD/results"; mkdir -p "$OUT" "$RESULTS"; FAILED=0
FLAGS=(-project Carglance.xcodeproj -scheme Carglance -derivedDataPath dd)

# run NAME DEVICE RUNTIME LIMIT-IN-SECONDS TEST-OPTIONS...
run() {
  local name=$1 device=$2 runtime=$3 limit=$4 id code; shift 4
  id=$(xcrun simctl create "$name" "$device" "com.apple.CoreSimulator.SimRuntime.$runtime") || { echo "RESULT $name: no such device"; return 1; }
  # A simulator sometimes never finishes starting. Then a new one takes its place.
  if ! perl -e 'alarm shift; exec @ARGV' 600 xcrun simctl bootstatus "$id" -b > /dev/null; then
    echo "$name did not start, trying a new one"; xcrun simctl delete "$id"
    id=$(xcrun simctl create "$name" "$device" "com.apple.CoreSimulator.SimRuntime.$runtime")
    perl -e 'alarm shift; exec @ARGV' 600 xcrun simctl bootstatus "$id" -b > /dev/null || { echo "RESULT $name: did not start"; return 1; }
  fi
  if [ -n "$PLACE" ]; then  # the whole iPhone in another language, its own buttons too
    xcrun simctl spawn "$id" defaults write "Apple Global Domain" AppleLanguages -array "${PLACE/_/-}"
    xcrun simctl spawn "$id" defaults write "Apple Global Domain" AppleLocale -string "$PLACE"
    xcrun simctl shutdown "$id"; xcrun simctl bootstatus "$id" -b > /dev/null
  fi
  # The clock widget shows the real time, so the bar above it does too.
  xcrun simctl status_bar "$id" override --batteryState discharging --batteryLevel 100 --cellularMode active --cellularBars 4 ${BAR_TIME:+--time "$BAR_TIME"}
  # On iOS 27 Apple's test store only knows an app that is already on the iPhone.
  xcrun simctl install "$id" dd/Build/Products/Debug-iphonesimulator/Carglance.app
  perl -e 'alarm shift; exec @ARGV' "$limit" xcodebuild test-without-building "${FLAGS[@]}" -destination "id=$id" \
    -parallel-testing-enabled NO -resultBundlePath "$RESULTS/$name.xcresult" "$@" > "$OUT/$name.log" 2>&1
  code=$?
  grep -E "error:|' (passed|failed)|^AUDIT ISSUE|RANDOM|INTERRUPTED|PLAN" "$OUT/$name.log"
  echo "RESULT $name: $code"
  xcrun xcresulttool export attachments --path "$RESULTS/$name.xcresult" --output-path "$OUT/shots-$name" > /dev/null
  cp "$(xcrun simctl get_app_container "$id" com.carglance.app data)/tmp/trace.txt" "$OUT/$name-trace.txt"  # what the app itself did
  xcrun simctl shutdown "$id"
  return $code
}

# The iPhone Duo. Not every iOS on a Mac has it, so the newest one that does is taken.
duo() {
  local runtime
  xcrun simctl list devicetypes | grep -i duo
  for runtime in $(xcrun simctl list runtimes | grep -o 'iOS-27-[0-9]*' | sort -ru); do
    if xcrun simctl create probe "iPhone Duo" "com.apple.CoreSimulator.SimRuntime.$runtime"; then
      run iphone-duo "iPhone Duo" "$runtime" 1500 ${DUO_ONLY:-$TOUR/testEveryScreen $TOUR/testFittingACarThatWasCutOut $TOUR/testNewPersonLooksAroundThenPicksAPhoto $TOUR/testGoingBackQuickly} "$@"
      return
    fi
  done
  echo "RESULT iphone-duo: NOT CHECKED, no such device on this Mac"; return 1
}

# The waiting languages, switched on for this Mac only. Version 1 does not have them.
if [[ "$SET" = arabic* ]]; then
  cp Later/Localizable.xcstrings Shared/; cp Later/Localizable.xcstrings UITests/; cp Later/InfoPlist.xcstrings App/
  REGIONS=ar python3 scripts/make_project.py
fi
xcodebuild build-for-testing "${FLAGS[@]}" -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
  CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build.log" 2>&1
CODE=$?; grep -E "error:|warning: |BUILD" "$OUT/build.log"; [ $CODE = 0 ] || exit 1
for ACTION in "Start drive" "Stop drive"; do
  grep -q "Training '$ACTION in" "$OUT/build.log" || { echo "error: Apple's build tool did not find $ACTION for Shortcuts"; exit 1; }
done

# How much memory the app uses, every 15 seconds.
( while sleep 15; do ps axo rss,command | awk -v t="$(date +%T)" '/Carglance.app\/Carglance/ && !/awk/ {print t, int($1/1024) " MB"}'; done > "$OUT/memory.txt" ) &
MEMORY=$!

TOUR=-only-testing:CarglanceUITests/TourTests
BUY="-skip-testing:CarglanceUITests/TourTests/testBuyingPlusFromTheCarCard -skip-testing:CarglanceUITests/TourTests/testPlusOpensByItselfOnlyOnce -skip-testing:CarglanceUITests/TourTests/testARefusedAskToBuyStaysFree -skip-testing:CarglanceUITests/TourTests/testAFailedCardWithoutExtraDaysTurnsPlusOff -skip-testing:CarglanceUITests/TourTests/testAFailedCardKeepsPlusDuringTheExtraDays -skip-testing:CarglanceUITests/TourTests/testPayingAgainAfterPlusEnded"
if [[ "$SET" = *-full-* ]]; then
  # The full test on one commit, cut into parts that run on different Macs at the same time.
  case $SET in
  ios26-full-iphone17) run iphone17 "iPhone 17" iOS-26-2 5400 -skip-testing:CarglanceUITests/StoreTests || FAILED=1 ;;
  ios26-full-se) run iphone-se "iPhone SE (3rd generation)" iOS-26-2 3600 $TOUR || FAILED=1 ;;
  ios26-full-store)
    export TEST_RUNNER_STORE_CAR="$PWD/design/store-car"
    BAR_TIME=9:41 run store "iPhone 17" iOS-26-2 1500 -only-testing:CarglanceUITests/StoreTests/testScreensForEachCountry || FAILED=1
    run store-home "iPhone 17" iOS-26-2 400 -only-testing:CarglanceUITests/StoreTests/testHomeScreenForTheStore || FAILED=1
    scripts/check_release.sh || FAILED=1 ;;
  ios27-full-iphone17) run iphone17 "iPhone 17" iOS-27-2 5400 -skip-testing:CarglanceUITests/StoreTests -skip-testing:CarglanceTests/PurchaseTests || FAILED=1 ;;
  ios27-full-sizes)
    run iphone18-pro-max "iPhone 18 Pro Max" iOS-27-2 3000 $TOUR $BUY || FAILED=1
    run ipad "iPad (A16)" iOS-27-2 3000 $TOUR -only-testing:CarglanceUITests/RandomTapTests $BUY || FAILED=1
    duo $TOUR/testARefusedAskToBuyStaysFree || FAILED=1 ;;
  *) echo "No such part: $SET"; FAILED=1 ;;
  esac
elif [ "$SET" = ios26 ]; then
  run iphone17 "iPhone 17" iOS-26-2 3900 -skip-testing:CarglanceUITests/StoreTests || FAILED=1
  run iphone-se "iPhone SE (3rd generation)" iOS-26-2 1800 $TOUR || FAILED=1
  # Pictures for the store page and the website, with the car from design/store-car.
  export TEST_RUNNER_STORE_CAR="$PWD/design/store-car"
  BAR_TIME=9:41 run store "iPhone 17" iOS-26-2 600 -only-testing:CarglanceUITests/StoreTests/testScreensForEachCountry || FAILED=1
  run store-home "iPhone 17" iOS-26-2 300 -only-testing:CarglanceUITests/StoreTests/testHomeScreenForTheStore || FAILED=1
  # iOS 26.2 is also the first iOS the app runs on. GitHub no longer has an older one to test with.
  scripts/check_release.sh || FAILED=1
elif [ "$SET" = ios26-changed ]; then
  # Only what the last change touched. A full run on ios26 and ios27 still comes before the App Store.
  run changed "iPhone 17" iOS-26-2 1500 -only-testing:CarglanceUITests/AuditTests -only-testing:CarglanceTests/SavingTests $TOUR/testEveryScreenWithTheLargestText \
    $TOUR/testPlusWithTwentyPhotos $TOUR/testDates $TOUR/testDeletingEverythingAsksFirst $TOUR/testATypedDateSurvivesClosingTheApp $TOUR/testWordsSurviveClosingTheApp || FAILED=1
  scripts/check_release.sh || FAILED=1
elif [ "$SET" = ios26-ends ]; then
  # The end of every page comes clear of the buttons at the bottom, in normal and largest letters, on a tall and a small iPhone.
  ENDS="$TOUR/testEveryScreen $TOUR/testEveryScreenWithTheLargestText $TOUR/testFittingACarThatWasCutOut $TOUR/testDates"
  run ends-iphone17 "iPhone 17" iOS-26-2 1500 $ENDS $TOUR/testGoingBackQuickly $TOUR/testARefusedAskToBuyStaysFree $TOUR/testBuyingPlusFromTheCarCard -only-testing:CarglanceTests/PurchaseTests || FAILED=1
  run ends-iphone-se "iPhone SE (3rd generation)" iOS-26-2 1200 $ENDS || FAILED=1
  # Then the same with a mistake put in on purpose: the buttons lie over the page. The tests have to notice.
  perl -0pi -e 's/(basedOnSize\)\s+)\.safeAreaInset\(edge: \.bottom, spacing: 0\)/$1.overlay(alignment: .bottom)/' App/Pieces.swift
  git diff --quiet App/Pieces.swift && { echo "The mistake was not put in"; FAILED=1; }
  xcodebuild build-for-testing "${FLAGS[@]}" -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
    CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build-planted.log" 2>&1 || { echo "The mistake does not build"; FAILED=1; }
  for name in testEveryScreen testEveryScreenWithTheLargestText testFittingACarThatWasCutOut; do
    run "planted-$name" "iPhone 17" iOS-26-2 600 $TOUR/$name
    grep -q "stays under the buttons\|Still under the buttons" "$OUT/planted-$name.log" || { echo "RESULT planted-$name: NOT NOTICED"; FAILED=1; }
  done
  git checkout App/Pieces.swift
elif [ "$SET" = ios27-changed ]; then
  run back "iPhone 17" iOS-27-2 900 $TOUR/testGoingBackQuickly $TOUR/testARefusedAskToBuyStaysFree $TOUR/testBuyingPlusFromTheCarCard || FAILED=1
  duo $TOUR/testARefusedAskToBuyStaysFree || FAILED=1
elif [ "$SET" = ios26-again ]; then
  # Now and then a tap on a row does nothing after Plus ended, or a purchase gets no answer. The app notes what it did.
  run again26 "iPhone 17" iOS-26-2 3300 $TOUR/testPayingAgainAfterPlusEnded -test-iterations 12 || FAILED=1
elif [ "$SET" = ios26-road ] || [ "$SET" = ios27-road ]; then
  # The widgets for the road: Drive, Parking, Service and Car facts, and every page and test that lists the widgets.
  ROAD="$TOUR/testEveryScreen $TOUR/testADriveAndAParkedCar $TOUR/testServiceAndCarFacts"
  RULES="-only-testing:CarglanceTests/RoadTests -only-testing:CarglanceTests/FaceTests -only-testing:CarglanceTests/SavingTests"
  if [ "$SET" = ios26-road ]; then
    run road "iPhone 17" iOS-26-2 2700 $RULES -only-testing:CarglanceTests/RulesTests -only-testing:CarglanceUITests/WidgetTests -only-testing:CarglanceUITests/AuditTests \
      $ROAD $TOUR/testDates $TOUR/testPlusWithTwentyPhotos $TOUR/testWordsSurviveClosingTheApp $TOUR/testDeletingEverythingAsksFirst $TOUR/testBuyingPlusFromTheCarCard || FAILED=1
    run road-se "iPhone SE (3rd generation)" iOS-26-2 1500 $ROAD $TOUR/testEveryScreenWithTheLargestText $TOUR/testBuyingPlusFromTheCarCard || FAILED=1
    scripts/check_release.sh || FAILED=1
  else
    run road "iPhone 17" iOS-27-2 1800 $RULES -only-testing:CarglanceUITests/WidgetTests $ROAD || FAILED=1
    duo $TOUR/testADriveAndAParkedCar $TOUR/testServiceAndCarFacts || FAILED=1
  fi
elif [ "$SET" = ios26-places ] || [ "$SET" = ios27-places ]; then
  # Photo scenes, words on the photo, the weather and the car card, and every page and test that shows them.
  R=iOS-26-2; [ "$SET" = ios27-places ] && R=iOS-27-2
  run places "iPhone 17" $R 3300 -only-testing:CarglanceTests/RoadTests -only-testing:CarglanceTests/FaceTests -only-testing:CarglanceTests/SavingTests -only-testing:CarglanceTests/RulesTests -only-testing:CarglanceTests/PhotoTests \
    $TOUR/testWeather $TOUR/testFittingACarThatWasCutOut $TOUR/testServiceAndCarFacts $TOUR/testWordsSurviveClosingTheApp $TOUR/testNothingHasToBeTypedBeforePlus $TOUR/testEveryScreen \
    $TOUR/testCancelingWorksWhenApplesPageDoesNotCome -only-testing:CarglanceUITests/WidgetTests || FAILED=1
elif [ "$SET" = ios26-lowest ]; then
  # After the lowest iOS changed: the app still builds, opens and passes the release check.
  run lowest "iPhone 17" iOS-26-2 1200 $TOUR/testEveryScreen $TOUR/testNewPersonLooksAroundThenPicksAPhoto || FAILED=1
  scripts/check_release.sh || FAILED=1
elif [ "$SET" = ios26-last ]; then
  # What the full test of the version with eight widgets left open.
  run audit26 "iPhone 17" iOS-26-2 1200 -only-testing:CarglanceUITests/AuditTests || FAILED=1
  run se-top "iPhone SE (3rd generation)" iOS-26-2 600 $TOUR/testATapAtTheTopScrollsUp || FAILED=1
elif [ "$SET" = ios27-last ]; then
  # What the full test of the final version left open.
  run shortcuts "iPhone 17" iOS-27-2 1200 -only-testing:CarglanceUITests/ShortcutsTests || FAILED=1
  run ipad-top "iPad (A16)" iOS-27-2 600 $TOUR/testATapAtTheTopScrollsUp || FAILED=1
  DUO_ONLY=$TOUR/testARefusedAskToBuyStaysFree duo || FAILED=1
elif [ "$SET" = ios26-looks ] || [ "$SET" = ios27-looks ]; then
  # Drives that stop by themselves, Plus before anything is typed, and the buttons in Apple's Shortcuts app.
  R=iOS-26-2; [ "$SET" = ios27-looks ] && R=iOS-27-2
  run shortcuts "iPhone 17" $R 900 -only-testing:CarglanceUITests/ShortcutsTests || FAILED=1
  run looks "iPhone 17" $R 2700 -only-testing:CarglanceTests/RoadTests -only-testing:CarglanceTests/RulesTests -only-testing:CarglanceTests/SavingTests \
    -only-testing:CarglanceUITests/AuditTests $TOUR/testEveryScreen $TOUR/testADriveAndAParkedCar $TOUR/testServiceAndCarFacts \
    $TOUR/testNothingHasToBeTypedBeforePlus $TOUR/testBuyingPlusFromTheCarCard $TOUR/testDeletingEverythingAsksFirst || FAILED=1
  if [ $R = iOS-26-2 ]; then
    run looks-se "iPhone SE (3rd generation)" $R 1500 $TOUR/testNothingHasToBeTypedBeforePlus $TOUR/testADriveAndAParkedCar $TOUR/testEveryScreenWithTheLargestText $TOUR/testATapAtTheTopScrollsUp || FAILED=1
  fi
elif [ "$SET" = ios26-shortcuts ] || [ "$SET" = ios27-shortcuts ] || [[ "$SET" = *-walk ]]; then
  R=iOS-26-2; [[ "$SET" = ios27* ]] && R=iOS-27-2; [[ "$SET" = *-walk ]] && ONLY_WALK=1
  # Apple's buttons in Shortcuts, and the Drive page that names them.
  run shortcuts "iPhone 17" $R 1800 -only-testing:CarglanceUITests/ShortcutsTests || FAILED=1
  # The page itself passed on both versions, so a repeat of the walk leaves it out.
  [ "$ONLY_WALK" ] || run drive-page "iPhone 17" $R 1800 $TOUR/testEveryScreen -only-testing:CarglanceUITests/AuditTests/testEveryScreen || FAILED=1
  [ "$ONLY_WALK" ] || [ $R = iOS-27-2 ] || run shortcuts-se "iPhone SE (3rd generation)" $R 900 $TOUR/testEveryScreenWithTheLargestText || FAILED=1
elif [ "$SET" = ios26-top ]; then
  run top26 "iPhone 17" iOS-26-2 600 $TOUR/testATapAtTheTopScrollsUp $TOUR/testGoingBackQuickly || FAILED=1
elif [ "$SET" = ios27-rest ]; then
  # What the full run on iOS 27 left open: a tap at the top no longer scrolled up, and the iPhone 18 Pro Max ran out of time.
  run rest "iPhone 17" iOS-27-2 1200 $TOUR/testATapAtTheTopScrollsUp $TOUR/testGoingBackQuickly -only-testing:CarglanceUITests/RandomTapTests || FAILED=1
  run iphone18-pro-max "iPhone 18 Pro Max" iOS-27-2 1800 $TOUR $BUY || FAILED=1
  duo || FAILED=1
elif [ "$SET" = ios27-top ]; then
  run top27 "iPhone 17" iOS-27-2 900 $TOUR/testATapAtTheTopScrollsUp -only-testing:CarglanceUITests/RandomTapTests || FAILED=1
  run top27-max "iPhone 18 Pro Max" iOS-27-2 400 $TOUR/testATapAtTheTopScrollsUp || FAILED=1
  # Then with the first version of the repair for the iPhone Duo: did it really switch this off on other iPhones?
  git fetch -q --depth 1 origin 8552ebdee327077e7bc37eae89dfab89660bc8f9 && git show FETCH_HEAD:App/Pieces.swift > App/Pieces.swift
  git diff --quiet App/Pieces.swift && { echo "The first version was not put in"; FAILED=1; }
  xcodebuild build-for-testing "${FLAGS[@]}" -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
    CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build-first.log" 2>&1 || { echo "The first version does not build"; FAILED=1; }
  run first-version "iPhone 17" iOS-27-2 400 $TOUR/testATapAtTheTopScrollsUp
  git checkout App/Pieces.swift
elif [ "$SET" = ios27-again ]; then
  # Only paying again. Then without the repair in buy(), to see that the test notices.
  run again "iPhone 17" iOS-27-2 600 $TOUR/testPayingAgainAfterPlusEnded || FAILED=1
  perl -0pi -e 's/end <= \.now \{/end <= .distantPast {/' App/Purchases.swift
  git diff --quiet App/Purchases.swift && { echo "The repair was not taken out"; FAILED=1; }
  xcodebuild build-for-testing "${FLAGS[@]}" -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
    CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build-planted.log" 2>&1 || { echo "Does not build without the repair"; FAILED=1; }
  run planted-again "iPhone 17" iOS-27-2 600 $TOUR/testPayingAgainAfterPlusEnded
  git checkout App/Purchases.swift
elif [ "$SET" = ios27-money ]; then
  MONEY="$TOUR/testAFailedCardWithoutExtraDaysTurnsPlusOff $TOUR/testAFailedCardKeepsPlusDuringTheExtraDays $TOUR/testPayingAgainAfterPlusEnded"
  run money "iPhone 17" iOS-27-2 1200 $MONEY $TOUR/testBuyingPlusFromTheCarCard || FAILED=1
  # Then without the two repairs, to see that the tests notice.
  perl -0pi -e 's/isUnpaid = status\.state == \.inBillingRetryPeriod/isUnpaid = false/; s/end <= \.now \{/end <= .distantPast {/' App/Purchases.swift
  [ "$(git diff --numstat App/Purchases.swift | cut -f1)" = 2 ] || { echo "The repairs were not taken out"; FAILED=1; }
  xcodebuild build-for-testing "${FLAGS[@]}" -destination "generic/platform=iOS Simulator" ARCHS=arm64 \
    CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/build-planted.log" 2>&1 || { echo "Does not build without the repairs"; FAILED=1; }
  run planted-money "iPhone 17" iOS-27-2 900 $MONEY
  git checkout App/Purchases.swift
elif [ "$SET" = arabic-changed ]; then
  export TEST_RUNNER_LANGUAGE=ar
  # On a busy Mac a tap or a start sometimes gets lost. A second try is allowed, and the first one stays in the log.
  AGAIN="-retry-tests-on-failure -test-iterations 2"
  CHANGED="-only-testing:CarglanceUITests/ArabicTests $TOUR/testDeletingEverythingAsksFirst $AGAIN"
  export PLACE=ar_SA TEST_RUNNER_PLACE=ar_SA
  run arabic-iphone-se "iPhone SE (3rd generation)" iOS-26-2 1500 $CHANGED $TOUR/testEveryScreenWithTheLargestText $TOUR/testPlusWithTwentyPhotos || FAILED=1
  export PLACE=ar_AE TEST_RUNNER_PLACE=ar_AE
  run arabic-emirates "iPhone 17" iOS-26-2 1200 $CHANGED || FAILED=1
elif [ "$SET" = arabic ]; then
  export TEST_RUNNER_LANGUAGE=ar
  ENGLISH="-skip-testing:CarglanceUITests/StoreTests -skip-testing:CarglanceUITests/RandomTapTests -skip-testing:CarglanceUITests/AuditTests -skip-testing:CarglanceUITests/TourTests/testOtherPlaces -skip-testing:CarglanceTests/PurchaseTests -skip-testing:CarglanceTests/RulesTests"
  MAIN="-only-testing:CarglanceUITests/ArabicTests $TOUR/testEveryScreen $TOUR/testEveryScreenWithTheLargestText $TOUR/testFittingACarThatWasCutOut $TOUR/testDates"
  export PLACE=ar_SA TEST_RUNNER_PLACE=ar_SA
  run arabic-iphone17 "iPhone 17" iOS-26-2 4200 $ENGLISH || FAILED=1
  run arabic-iphone-se "iPhone SE (3rd generation)" iOS-26-2 1500 $MAIN $TOUR/testBuyingPlusFromTheCarCard || FAILED=1
  export PLACE=ar_AE TEST_RUNNER_PLACE=ar_AE
  run arabic-emirates "iPhone 17" iOS-26-2 1500 $MAIN || FAILED=1
else
  run iphone17 "iPhone 17" iOS-27-2 3300 -skip-testing:CarglanceUITests/StoreTests -skip-testing:CarglanceTests/PurchaseTests || FAILED=1
  run iphone18-pro-max "iPhone 18 Pro Max" iOS-27-2 1800 $TOUR $BUY || FAILED=1
  run ipad "iPad (A16)" iOS-27-2 1800 $TOUR -only-testing:CarglanceUITests/RandomTapTests $BUY || FAILED=1
  duo $TOUR/testARefusedAskToBuyStaysFree || FAILED=1
fi
kill $MEMORY
exit $FAILED
