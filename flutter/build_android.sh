#!/bin/bash

#
# Copyright (C) 2024 Signal Messenger, LLC.
# SPDX-License-Identifier: AGPL-3.0-only
#

set -euo pipefail

SCRIPT_DIR=$(dirname "$0")
cd "${SCRIPT_DIR}/.."

echo "Building libsignal-ffi for Android..."

# Android targets
ANDROID_TARGETS=(
    "aarch64-linux-android"
    "armv7-linux-androideabi"
    "i686-linux-android"
    "x86_64-linux-android"
)

# Check if Android NDK is available
if [ -z "${ANDROID_NDK_HOME:-}" ]; then
    echo "Error: ANDROID_NDK_HOME is not set"
    echo "Please set it to your Android NDK installation path"
    exit 1
fi

# Build for each target
for target in "${ANDROID_TARGETS[@]}"; do
    echo "Building for $target..."
    cargo build --release -p libsignal-ffi --target "$target"
    
    # Copy to Flutter Android jniLibs
    case $target in
        aarch64-linux-android)
            ABI="arm64-v8a"
            ;;
        armv7-linux-androideabi)
            ABI="armeabi-v7a"
            ;;
        i686-linux-android)
            ABI="x86"
            ;;
        x86_64-linux-android)
            ABI="x86_64"
            ;;
    esac
    
    OUTPUT_DIR="flutter/android/src/main/jniLibs/$ABI"
    mkdir -p "$OUTPUT_DIR"
    cp "target/$target/release/libsignal_ffi.so" "$OUTPUT_DIR/"
    echo "Copied to $OUTPUT_DIR/"
done

echo "Android build complete!"
