#!/usr/bin/env bash
#
# 编译 libsignal_ffi 并打包成 XCFramework，供 SPM binaryTarget 消费。
#
# 用法：
#   ./Scripts/release-spm.sh
#
# 输出：
#   build/libsignal_ffi.xcframework.zip   ← 上传到 GitHub Release
#   build/CHECKSUM.txt                    ← 回填到根 Package.swift
#
# 前置：
#   - Rust toolchain（运行 bin/mac_setup.sh 一次）
#   - rustup target add aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios
#   - protoc, cmake（bin/mac_setup.sh 处理）

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$REPO_ROOT"

echo "==> Adding Rust targets (idempotent)"
rustup target add aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios

echo "==> Building libsignal_ffi for 3 iOS targets (release)"
# SKIP_LTO=1: fat LTO produces LLVM bitcode objects; xcodebuild -create-xcframework requires Mach-O
SKIP_LTO=1 CARGO_BUILD_TARGET=aarch64-apple-ios     swift/build_ffi.sh --release
SKIP_LTO=1 CARGO_BUILD_TARGET=aarch64-apple-ios-sim swift/build_ffi.sh --release
SKIP_LTO=1 CARGO_BUILD_TARGET=x86_64-apple-ios      swift/build_ffi.sh --release

echo "==> Merging simulator slices (arm64 + x86_64) into single fat .a"
mkdir -p build/sim
lipo -create \
    target/aarch64-apple-ios-sim/release/libsignal_ffi.a \
    target/x86_64-apple-ios/release/libsignal_ffi.a \
    -output build/sim/libsignal_ffi.a

echo "==> Assembling XCFramework"
HEADERS="swift/Sources/SignalFfi"
rm -rf build/libsignal_ffi.xcframework
xcodebuild -create-xcframework \
    -library target/aarch64-apple-ios/release/libsignal_ffi.a -headers "$HEADERS" \
    -library build/sim/libsignal_ffi.a                         -headers "$HEADERS" \
    -output build/libsignal_ffi.xcframework

echo "==> Zipping XCFramework"
cd build
rm -f libsignal_ffi.xcframework.zip
zip -ry libsignal_ffi.xcframework.zip libsignal_ffi.xcframework

echo "==> Computing SPM checksum"
swift package compute-checksum libsignal_ffi.xcframework.zip | tee CHECKSUM.txt

echo ""
echo "✅ Done."
echo ""
echo "Next steps:"
echo "  1. Create GitHub Release v0.92.2-spm on https://github.com/gq-shi/libsignal/releases/new"
echo "  2. Upload  build/libsignal_ffi.xcframework.zip"
echo "  3. Replace 'REPLACE_AFTER_RELEASE_SPM_BUILD' in root Package.swift with the checksum above"
echo "  4. git commit -am 'spm: release v0.92.2-spm' && git tag v0.92.2-spm && git push origin spm/v0.92.2 --tags"
