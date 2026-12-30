#!/bin/bash
# store.sh build: the customers' version for real iPhones, without any key.
# store.sh send: Apple signs it and it goes to TestFlight. Needs the three ASC secrets.
set -euo pipefail
ARCHIVE="$PWD/dd-store/Carglance.xcarchive"; APP="$ARCHIVE/Products/Applications/Carglance.app"
case "$1" in
build)
  xcodebuild archive -project Carglance.xcodeproj -scheme Carglance -configuration Release -derivedDataPath dd-store/data \
    -destination "generic/platform=iOS" -archivePath "$ARCHIVE" CURRENT_PROJECT_VERSION="$BUILD" CODE_SIGNING_ALLOWED=NO \
    > store.log 2>&1 || { grep error: store.log; exit 1; }
  # Writes the rights (app group, weather) into the programs, so that Apple's signing keeps them.
  for part in "$APP/PlugIns/CarglanceWidgets.appex" "$APP"; do
    codesign --force --sign - --entitlements Config/Carglance.entitlements --generate-entitlement-der "$part"
    codesign -d --entitlements - --xml "$part" 2>/dev/null | grep -q weatherkit || { echo "No rights in $part"; exit 1; }
  done
  /usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" -c "Print CFBundleVersion" "$APP/Info.plist" ;;
send)
  for name in ASC_KEY ASC_KEY_ID ASC_ISSUER_ID; do [ -n "${!name:-}" ] || { echo "The secret $name is missing"; exit 1; }; done
  KEYS=$(mktemp -d); trap 'rm -rf "$KEYS"' EXIT; umask 077
  printf '%s\n' "$ASC_KEY" > "$KEYS/key.p8"
  grep -q "BEGIN PRIVATE KEY" "$KEYS/key.p8" || { echo "ASC_KEY is not the whole text of Apple's file"; exit 1; }
  xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportPath "$KEYS/sent" -exportOptionsPlist Config/Store.plist -allowProvisioningUpdates \
    -authenticationKeyPath "$KEYS/key.p8" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID" ;;
esac
