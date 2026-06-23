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

echo "==> Cleaning native cc-rs build dirs (force C recompile without LTO bitcode)"
# 关键：cc-rs 编译的 C 文件 (.o) 缓存在 target/<arch>/release/build/<dep>/out/，
# 不会因 CARGO_PROFILE_RELEASE_LTO 改变而重编译。必须显式删掉这些目录，
# 否则会留下旧的 LTO bitcode .o（808B 假对象），导致 ring_core_xxx 符号缺失。
for arch in aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios; do
    rm -rf "target/${arch}/release/build/ring-"* \
           "target/${arch}/release/build/boring-sys-"* \
           "target/${arch}/release/build/sha2-asm-"* \
           "target/${arch}/release/libsignal_ffi.a" 2>/dev/null || true
done

echo "==> Building libsignal_ffi for 3 iOS targets (release)"
# 强制关闭 LTO + embed-bitcode（Rust 端 + cc-rs C 端），确保 .a 内全部为 Mach-O 对象。
# bitcode 对象会让 xcodebuild -create-xcframework 报 "Unknown header: 0xb17c0de"，
# 也会导致 cc-rs 输出的 .o 只剩 800B 占位符，缺失 p256_point_mul_base_vartime 等符号。
export CARGO_PROFILE_RELEASE_LTO=off
export CARGO_PROFILE_RELEASE_EMBED_BITCODE=false
# cc-rs 在 release 默认带 -flto；显式禁用以确保产出真实 Mach-O 对象。
export CFLAGS="${CFLAGS:-} -fno-lto"
export CXXFLAGS="${CXXFLAGS:-} -fno-lto"
# 关键：临时移除 swift/build_ffi.sh 强加的 -DOPENSSL_SMALL。
# 该宏让 ring 的 crypto/fipsmodule/ec/p256-nistz.c 被 #if defined(OPENSSL_USE_NISTZ256)
# 整体跳过 → 808B 空 .o → p256_point_mul_base_vartime 等符号 undefined。
# Signal 上游靠 lto=fat 把 Rust 端未使用的引用 DCE 掉；我们关 LTO 后必须真编 nistz256。
echo "==> Patching swift/build_ffi.sh to disable -DOPENSSL_SMALL (restored on exit)"
cp swift/build_ffi.sh swift/build_ffi.sh.bak
trap 'mv -f swift/build_ffi.sh.bak swift/build_ffi.sh 2>/dev/null || true' EXIT
sed -i.tmp -e 's|^  export CFLAGS="-DOPENSSL_SMALL .*|  : # OPENSSL_SMALL disabled by release-spm.sh|' \
           -e 's|^  export CXXFLAGS="-DOPENSSL_SMALL .*|  : # OPENSSL_SMALL disabled by release-spm.sh|' \
           swift/build_ffi.sh
rm -f swift/build_ffi.sh.tmp
# boring-sys 4.15.0 (v0.73.3) 不给 bindgen 显式传 --target，bindgen 默认把 rust triple
# aarch64-apple-ios-sim 翻成 clang 'arm64-apple-ios-sim'，被当前 Xcode clang 拒绝
# （"version 'sim' in target triple ... is invalid"）。这里覆盖为合法的 -simulator 形式。
# 仅 aarch64-apple-ios-sim 受影响：device(aarch64-apple-ios) 与 x86_64-apple-ios 无 -sim 后缀。
export BINDGEN_EXTRA_CLANG_ARGS_aarch64_apple_ios_sim="--target=arm64-apple-ios-simulator"

SKIP_LTO=1 CARGO_BUILD_TARGET=aarch64-apple-ios     swift/build_ffi.sh --release
SKIP_LTO=1 CARGO_BUILD_TARGET=aarch64-apple-ios-sim swift/build_ffi.sh --release
SKIP_LTO=1 CARGO_BUILD_TARGET=x86_64-apple-ios      swift/build_ffi.sh --release
mv -f swift/build_ffi.sh.bak swift/build_ffi.sh
trap - EXIT

# ----------------------------------------------------------------------------
# Cargo's `staticlib` does NOT bundle native code from `cc` crates (ring,
# boringssl, sha2-asm 等). 我们必须手动用 libtool -static 把所有 *.a 合并，
# 否则消费方链接时会出现 ring_core_xxx 等未定义符号。
# ----------------------------------------------------------------------------
merge_static_libs() {
    local rust_target="$1"
    local out_dir="$2"

    mkdir -p "$out_dir"
    local out_file="$out_dir/libsignal_ffi.a"

    # 收集 rust 主 .a + 所有 cc-rs 产出的辅助 .a（build/<dep>/out/*.a，但排除 testdata）
    local libs=( "target/${rust_target}/release/libsignal_ffi.a" )
    while IFS= read -r lib; do
        libs+=( "$lib" )
    done < <(find "target/${rust_target}/release/build" -name "*.a" \
        ! -path "*/testdata/*" \
        ! -name "*_test.a" \
        2>/dev/null | sort -u)

    echo "    Merging ${#libs[@]} archives -> $out_file"
    libtool -static -o "$out_file" "${libs[@]}" 2>&1 | grep -v "has no symbols" || true
}

echo "==> Merging device archives (libsignal_ffi.a + cc-rs deps)"
merge_static_libs "aarch64-apple-ios" "build/device"

echo "==> Merging simulator-arm64 archives"
merge_static_libs "aarch64-apple-ios-sim" "build/sim-arm64"

echo "==> Merging simulator-x86_64 archives"
merge_static_libs "x86_64-apple-ios" "build/sim-x86_64"

echo "==> Lipo simulator slices (arm64 + x86_64) into fat .a"
mkdir -p build/sim
lipo -create \
    build/sim-arm64/libsignal_ffi.a \
    build/sim-x86_64/libsignal_ffi.a \
    -output build/sim/libsignal_ffi.a

echo "==> Assembling XCFramework"
HEADERS="swift/Sources/SignalFfi"
rm -rf build/libsignal_ffi.xcframework
xcodebuild -create-xcframework \
    -library build/device/libsignal_ffi.a -headers "$HEADERS" \
    -library build/sim/libsignal_ffi.a    -headers "$HEADERS" \
    -output build/libsignal_ffi.xcframework

echo "==> Sanity check: ring P-256 symbol must be defined (not 'U')"
for slice in build/libsignal_ffi.xcframework/*/libsignal_ffi.a; do
    arch="$(basename "$(dirname "$slice")")"
    # 静态库中同一符号会出现多行：1 行 'T'（定义）+ 若干 'U'（引用）。
    # 必须检查"是否存在任一 T 定义行"，不能用 head -1（nm 输出顺序可能把 U 排在前，
    # 导致定义存在却误判失败）。
    if nm -arch arm64 "$slice" 2>/dev/null \
        | grep "_ring_core_0_17_14__p256_point_mul_base_vartime" \
        | grep -q "^[0-9a-f]* T"; then
        echo "    ✅ $arch: defined"
    else
        echo "    ❌ $arch: symbol not defined (no 'T' entry)"
        echo "       FATAL: ring P-256 symbol still missing. Check merge_static_libs."
        exit 1
    fi
done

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
echo "  1. Create GitHub Release v0.73.3-spm on https://github.com/gq-shi/libsignal/releases/new"
echo "  2. Upload  build/libsignal_ffi.xcframework.zip"
echo "  3. Replace 'REPLACE_AFTER_RELEASE_SPM_BUILD' in root Package.swift with the checksum above"
echo "  4. git commit -am 'spm: release v0.73.3-spm' && git tag v0.73.3-spm && git push origin spm/v0.73.3 --tags"
