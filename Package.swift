// swift-tools-version:5.9
//
// Copyright 2020-2026 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only
//
// SPM 远程依赖封装（gq-shi fork 自维护，供 ushu 项目使用）。
// 上游：https://github.com/signalapp/libsignal v0.92.2
//
// 与官方 swift/Package.swift 的区别：
//   - 官方 swift/Package.swift 使用 systemLibrary，仅供本地开发
//   - 本文件使用 binaryTarget(url: checksum:) 指向 fork Releases 上传的预编译 XCFramework
//
// 发布流程见 Scripts/release-spm.sh。
//
// 升级版本步骤：
//   1. git checkout -b spm/vX.Y.Z vX.Y.Z（从上游 tag）
//   2. ./Scripts/release-spm.sh（产出 build/libsignal_ffi.xcframework.zip + CHECKSUM.txt）
//   3. 创建 GitHub Release vX.Y.Z-spm，上传 xcframework.zip
//   4. 更新本文件 xcframeworkURL 和 xcframeworkChecksum
//   5. git tag vX.Y.Z-spm && git push --tags

import PackageDescription

private let xcframeworkURL = "https://github.com/gq-shi/libsignal/releases/download/v0.92.2-spm.1/libsignal_ffi.xcframework.zip"
// 占位 — 跑完 Scripts/release-spm.sh 后用 build/CHECKSUM.txt 内容替换
private let xcframeworkChecksum = "75751768c6602f3ac028910edc8d1a33b7ee11d425e12f0d42cbdb11c460fd0d"

let package = Package(
    name: "LibSignalClient",
    platforms: [
        .iOS(.v15),
        .macOS(.v12),
    ],
    products: [
        .library(
            name: "LibSignalClient",
            targets: ["LibSignalClient"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "SignalFfi",
            url: xcframeworkURL,
            checksum: xcframeworkChecksum
        ),
        .target(
            name: "LibSignalClient",
            dependencies: ["SignalFfi"],
            // 复用上游 swift/Sources/LibSignalClient 的 Swift 源码，不复制
            path: "swift/Sources/LibSignalClient",
            swiftSettings: [
                .enableExperimentalFeature("StrictConcurrency"),
            ]
        ),
    ]
)
