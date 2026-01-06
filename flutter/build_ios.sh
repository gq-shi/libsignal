#!/bin/bash

#
# Copyright (C) 2024 Signal Messenger, LLC.
# SPDX-License-Identifier: AGPL-3.0-only
#

set -euo pipefail

SCRIPT_DIR=$(dirname "$0")
cd "${SCRIPT_DIR}/.."

echo "Building libsignal-ffi for iOS..."

# Set minimum iOS version to avoid SDK mismatch
export IPHONEOS_DEPLOYMENT_TARGET="12.0"
export SDKROOT=$(xcrun --sdk iphoneos --show-sdk-path)

# iOS targets
IOS_TARGETS=(
    "aarch64-apple-ios"
    "x86_64-apple-ios"
)

# Build for each target
for target in "${IOS_TARGETS[@]}"; do
    echo "Building for $target..."
    # Set target-specific flags to use correct SDK
    RUSTFLAGS="-C link-arg=-isysroot -C link-arg=$SDKROOT -C link-arg=-mios-version-min=12.0" \
    cargo build --release -p libsignal-ffi --target "$target"
done

# Create XCFramework
OUTPUT_DIR="flutter/ios"
mkdir -p "$OUTPUT_DIR"

echo "Creating iOS fat library..."
lipo -create \
    target/aarch64-apple-ios/release/libsignal_ffi.a \
    target/x86_64-apple-ios/release/libsignal_ffi.a \
    -output "$OUTPUT_DIR/libsignal_ffi.a"

echo "iOS build complete! Library at $OUTPUT_DIR/libsignal_ffi.a"
