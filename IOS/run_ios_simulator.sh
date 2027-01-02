#!/bin/bash
set -e
cd "$(dirname "$0")/.."

echo "Opening iOS Simulator application..."
open -a Simulator 2>/dev/null || open -a /Applications/Xcode.app/Contents/Developer/Applications/Simulator.app 2>/dev/null || true
osascript -e 'tell application "Simulator" to activate' 2>/dev/null || true

echo "Building KMP iOS framework..."
./gradlew :IOS:assemble

echo "Finding available iOS Simulator device..."
DEVICE_ID=$(xcrun simctl list devices available | grep -E "iPhone|iPad" | head -n 1 | sed -E 's/.*\(([-A-F0-9]+)\).*/\1/')

if [ -n "$DEVICE_ID" ]; then
    xcrun simctl boot "$DEVICE_ID" 2>/dev/null || true
    xcrun simctl bootstatus "$DEVICE_ID" -b 2>/dev/null || true
fi

echo "Building AppTrace for iOS Simulator..."
xcodebuild -project IOS/AppTrace.xcodeproj -scheme AppTraceApp -sdk iphonesimulator -destination "id=$DEVICE_ID" build

APP_PATH=$(xcodebuild -project IOS/AppTrace.xcodeproj -scheme AppTraceApp -sdk iphonesimulator -destination "id=$DEVICE_ID" -showBuildSettings | grep -E "^\s*TARGET_BUILD_DIR =" | cut -d= -f2 | xargs)
APP_NAME=$(xcodebuild -project IOS/AppTrace.xcodeproj -scheme AppTraceApp -sdk iphonesimulator -destination "id=$DEVICE_ID" -showBuildSettings | grep -E "^\s*FULL_PRODUCT_NAME =" | cut -d= -f2 | xargs)

FULL_APP_PATH="$APP_PATH/$APP_NAME"
echo "Installing $FULL_APP_PATH on simulator $DEVICE_ID..."
xcrun simctl install "$DEVICE_ID" "$FULL_APP_PATH"

echo "Launching AppTrace on iOS Simulator..."
xcrun simctl launch "$DEVICE_ID" com.apptrace.sample
osascript -e 'tell application "Simulator" to activate' 2>/dev/null || true

echo "AppTrace iOS app is running successfully on iOS Simulator!"
