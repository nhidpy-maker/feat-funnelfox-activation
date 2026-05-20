#!/bin/bash
# Build closed-source XCFramework for AperoServiceKitSwift.
# Output: build/AperoServiceKitSwift.xcframework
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

# Assemble a .framework from SPM build artifacts.
# SPM archives produce a .o (not a .framework), so we create the structure manually.
# All diagnostic output goes to stderr so the function return value (stdout) is only the path.
#
# Arguments:
#   $1  ARCHIVE_TAG    - archive directory suffix: ios | ios-sim
#   $2  DERIVED_TAG    - derived data directory suffix: ios | sim
#   $3  PRODUCTS_DIR   - xcodebuild products subdir: Release-iphoneos | Release-iphonesimulator
assemble_framework() {
    local ARCHIVE_TAG="$1"
    local DERIVED_TAG="$2"
    local PRODUCTS_DIR="$3"

    local OBJ="$ARCHIVE_DIR/${ARCHIVE_TAG}.xcarchive/Products/Users/$(whoami)/Objects/${SCHEME}.o"
    local SWIFTMODULE_SRC="$BUILD_DIR/derived-${DERIVED_TAG}/Build/Intermediates.noindex/ArchiveIntermediates/${SCHEME}/BuildProductsPath/${PRODUCTS_DIR}/${SCHEME}.swiftmodule"
    local FW="$BUILD_DIR/frameworks/${ARCHIVE_TAG}/${SCHEME}.framework"

    if [ ! -f "$OBJ" ]; then
        echo "ERROR: object not found: $OBJ" >&2
        exit 1
    fi

    mkdir -p "$FW/Modules"

    # libtool handles fat (universal) binaries correctly; ar does not
    libtool -static -o "$FW/$SCHEME" "$OBJ" 2>/dev/null

    if [ -d "$SWIFTMODULE_SRC" ]; then
        cp -r "$SWIFTMODULE_SRC" "$FW/Modules/"
    else
        echo "WARNING: swiftmodule not found: $SWIFTMODULE_SRC" >&2
    fi

    cat > "$FW/Info.plist" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>${SCHEME}</string>
    <key>CFBundleIdentifier</key>
    <string>vn.apero.AperoServiceKitSwift</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${SCHEME}</string>
    <key>CFBundlePackageType</key>
    <string>FMWK</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>MinimumOSVersion</key>
    <string>16.0</string>
</dict>
</plist>
PLIST

    echo "$FW"
}

echo "==> Assembling iOS device framework..."
DEVICE_FW=$(assemble_framework "ios" "ios" "Release-iphoneos")

echo "==> Assembling iOS Simulator framework..."
SIM_FW=$(assemble_framework "ios-sim" "sim" "Release-iphonesimulator")

echo "==> Creating XCFramework at $OUTPUT"
xcodebuild -create-xcframework \
    -framework "$DEVICE_FW" \
    -framework "$SIM_FW" \
    -output "$OUTPUT"

echo "==> Done: $OUTPUT"
