#!/bin/bash
# Builds the version customers get and proves that nothing made for testing is inside.
OUT="$PWD/out"; mkdir -p "$OUT"; FAILED=0
xcodebuild build -project Carglance.xcodeproj -scheme Carglance -configuration Release -derivedDataPath dd-release \
  -destination "generic/platform=iOS Simulator" CODE_SIGN_IDENTITY=- CODE_SIGNING_REQUIRED=NO > "$OUT/release.log" 2>&1 \
  || { grep error: "$OUT/release.log"; exit 1; }
APP=dd-release/Build/Products/Release-iphonesimulator/Carglance.app
WIDGETS="$APP/PlugIns/CarglanceWidgets.appex/CarglanceWidgets"
find "$APP" -type f | sort > "$OUT/release-files.txt"
grep -E "storekit|xctest" "$OUT/release-files.txt" && { echo "RELEASE: test files inside"; FAILED=1; }
grep -E "/[a-zA-Z-]+\.lproj/" "$OUT/release-files.txt" | grep -vE "/(en|en-GB|en-CA|Base)\.lproj/" && { echo "RELEASE: a language that waits is inside"; FAILED=1; }
[ -f "$APP/PrivacyInfo.xcprivacy" ] || { echo "RELEASE: no privacy file"; FAILED=1; }
for binary in "$APP/Carglance" "$WIDGETS"; do
  strings -a "$binary" | grep -E -- "^-(demo|fresh|plus|fit|frame|many|nostore|noplanpage|once|time|weather|drive|break|park)$" && { echo "RELEASE: test shortcuts in $binary"; FAILED=1; }
done
# Swift hides short texts inside the code, so look for the test type by name too. AppModel proves that names can be read at all.
nm "$APP/Carglance" > "$OUT/names.txt" 2>/dev/null
grep -q "9Carglance8AppModel" "$OUT/names.txt" || { echo "RELEASE: the names in the app could not be read"; FAILED=1; }
grep -q "9Carglance4Demo" "$OUT/names.txt" && { echo "RELEASE: test starting points inside"; FAILED=1; }
strings -a "$WIDGETS" | grep -E 'Upgrade|Get Plus|Subscri|\$[0-9]+\.[0-9]{2}' && { echo "RELEASE: selling in the widgets"; FAILED=1; }
for link in $(strings -a "$APP/Carglance" | grep -oE "https?://[^ \"]+" | sort -u); do
  code=$(curl -sL -o /dev/null -m 20 -w "%{http_code}" "$link"); echo "LINK $code $link"
  # Apple's page to cancel answers only on an iPhone that is signed in and refuses everybody else (403). A page that is gone gives 404.
  [ "$code" = 200 ] || { [ "$link" = "https://apps.apple.com/account/subscriptions" ] && [ "$code" = 403 ]; } || FAILED=1
done
echo "RESULT release: $FAILED"; exit $FAILED
