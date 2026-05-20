#!/bin/bash
# Build closed-source XCFramework for AperoServiceKitForSwift.
# Output: build/QwenKit.xcframework
#
# Usage: ./Scripts/build-xcframework.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SCHEME="AperoServiceKitSwift"
BUILD_DIR="$ROOT/build"
ARCHIVE_DIR="$BUILD_DIR/archives"
OUTPUT="$BUILD_DIR/AperoServiceKitSwift.xcframework"

rm -rf "$BUILD_DIR"
mkdir -p "$ARCHIVE_DIR"

cd "$ROOT"

echo "==> Archiving for iOS device..."
xcodebuild archive \
    -scheme "$SCHEME" \
    -destination "generic/platform=iOS" \
    -archivePath "$ARCHIVE_DIR/ios.xcarchive" \
    -derivedDataPath "$BUILD_DIR/derived-ios" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
    | xcbeautify || true

echo "==> Archiving for iOS Simulator..."
xcodebuild archive \
    -scheme "$SCHEME" \
    -destination "generic/platform=iOS Simulator" \
    -archivePath "$ARCHIVE_DIR/ios-sim.xcarchive" \
    -derivedDataPath "$BUILD_DIR/derived-sim" \
    SKIP_INSTALL=NO \
    BUILD_LIBRARY_FOR_DISTRIBUTION=YES \
    | xcbeautify || true

# Locate the produced framework inside the archive.
# SPM archives place frameworks under: Products/usr/local/lib/<Name>.framework
DEVICE_FW="$ARCHIVE_DIR/ios.xcarchive/Products/usr/local/lib/$SCHEME.framework"
SIM_FW="$ARCHIVE_DIR/ios-sim.xcarchive/Products/usr/local/lib/$SCHEME.framework"

if [ ! -d "$DEVICE_FW" ]; then
    echo "ERROR: Device framework not found at $DEVICE_FW"
    echo "Tip: SPM library targets sometimes need a wrapper Xcode project to emit .framework."
    echo "See README for the wrapper-project recipe."
    exit 1
fi

echo "==> Creating XCFramework at $OUTPUT"
xcodebuild -create-xcframework \
    -framework "$DEVICE_FW" \
    -framework "$SIM_FW" \
    -output "$OUTPUT"

echo "==> Done: $OUTPUT"
