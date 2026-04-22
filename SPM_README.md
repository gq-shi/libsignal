# SPM 分发支持（fork 自维护）

此分支在上游 v0.86.9 基础上添加根 `Package.swift` + `Scripts/release-spm.sh`，将 libsignal 以 SPM `binaryTarget` 的形式分发给下游（ushu）使用。

> 上游官方 `swift/Package.swift` 仅供本地开发（systemLibrary），无法作为远程 SPM 包消费。

## 文件清单

| 文件 | 作用 |
|------|------|
| `Package.swift`（根） | SPM manifest，声明 `LibSignalClient` library + `SignalFfi` binaryTarget |
| `Scripts/release-spm.sh` | 编译 Rust FFI → 三架构 `.a` → XCFramework → zip → checksum |

## 发布流程（每次升级版本时）

```bash
# 1. 基于上游 tag 拉新 spm 分支
git fetch upstream --tags
git checkout -b spm/vX.Y.Z vX.Y.Z

# 2. 复制本分支的 Package.swift 和 Scripts/release-spm.sh 到新分支
git checkout spm/v0.86.9 -- Package.swift Scripts/release-spm.sh
# 修改 Package.swift 中的版本号字符串（URL 和注释）

# 3. 构建 XCFramework
./Scripts/release-spm.sh
# 输出：build/libsignal_ffi.xcframework.zip + build/CHECKSUM.txt

# 4. 创建 GitHub Release vX.Y.Z-spm，上传 xcframework.zip

# 5. 把 CHECKSUM.txt 内容回填到 Package.swift 的 xcframeworkChecksum 常量

# 6. commit + tag + push
git add Package.swift
git commit -m "spm: release vX.Y.Z-spm"
git tag vX.Y.Z-spm
git push origin spm/vX.Y.Z --tags
```

## 下游消费方式

```swift
// Package.swift
.package(url: "https://github.com/gq-shi/libsignal", exact: "0.86.9-spm")

// target dependencies
.product(name: "LibSignalClient", package: "libsignal")
```
