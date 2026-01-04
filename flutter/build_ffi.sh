#!/bin/bash

#
# Copyright (C) 2024 Signal Messenger, LLC.
# SPDX-License-Identifier: AGPL-3.0-only
#

set -euo pipefail

SCRIPT_DIR=$(dirname "$0")
cd "${SCRIPT_DIR}"

LIBSIGNAL_FFI_DIR=../rust/bridge/ffi

# Detect the current platform
OS=$(uname -s)
ARCH=$(uname -m)

if [[ "$OS" == "Darwin" ]]; then
    PLATFORM="macos"
    if [[ "$ARCH" == "arm64" ]]; then
        TARGET="aarch64-apple-darwin"
    else
        TARGET="x86_64-apple-darwin"
    fi
    LIB_EXTENSION="dylib"
elif [[ "$OS" == "Linux" ]]; then
    PLATFORM="linux"
    TARGET="x86_64-unknown-linux-gnu"
    LIB_EXTENSION="so"
elif [[ "$OS" =~ ^MINGW|^MSYS ]]; then
    PLATFORM="windows"
    TARGET="x86_64-pc-windows-msvc"
    LIB_EXTENSION="dll"
else
    echo "Unsupported platform: $OS"
    exit 1
fi

echo "Building libsignal-ffi for $PLATFORM ($TARGET)..."

# Build the Rust library
cd ..
cargo build --release -p libsignal-ffi --target "$TARGET"

# Copy the built library to the Flutter plugin location
OUTPUT_DIR="flutter/bin/$PLATFORM"
mkdir -p "$OUTPUT_DIR"

LIBRARY_NAME="libsignal_ffi"
if [[ "$PLATFORM" == "windows" ]]; then
    LIBRARY_NAME="signal_ffi"
fi

cp "target/$TARGET/release/${LIBRARY_NAME}.${LIB_EXTENSION}" "$OUTPUT_DIR/"

echo "Build complete! Library copied to $OUTPUT_DIR/"
