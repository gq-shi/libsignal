# libsignal-client for Flutter

Flutter/Dart bindings for the Signal Protocol using FFI (Foreign Function Interface).

[![Tests](https://img.shields.io/badge/tests-48%2F48%20passing-brightgreen)](test/)
[![Platform](https://img.shields.io/badge/platform-iOS%20%7C%20Android%20%7C%20macOS%20%7C%20Linux%20%7C%20Windows-blue)](#platform-support)

## 功能特性

- ✅ **1对1 加密通信**: 完整的 Signal Protocol 端到端加密
- ✅ **双向通信**: Alice ↔ Bob 完全支持
- ✅ **后量子加密**: Kyber 密钥支持
- ✅ **安全验证**: 数字指纹和 QR 码扫描验证
- ✅ **群组消息**: Sender Key 基础支持
- ✅ **多设备**: 支持每个用户多个设备

## 快速开始

### 1. 添加依赖

在你的项目 `pubspec.yaml` 中添加：

**本地路径**:
```yaml
dependencies:
  libsignal_client:
    path: /path/to/libsignal/flutter
```

**Git 仓库**:
```yaml
dependencies:
  libsignal_client:
    git:
      url: https://github.com/signalapp/libsignal.git
      path: flutter
```

### 2. 环境准备

#### 所有平台
安装 Rust 工具链：
```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
```

#### Android 额外要求
设置 Android NDK 环境变量：
```bash
export ANDROID_NDK_HOME=$HOME/Library/Android/sdk/ndk/25.1.8937393
# 或
export ANDROID_NDK_ROOT=$HOME/Library/Android/sdk/ndk/25.1.8937393
```

> **注意**：首次构建时，iOS/macOS/Android 会自动编译 Rust 原生库，这可能需要几分钟时间。后续构建会直接使用已编译的库。

### 3. 导入库

```dart
import 'package:libsignal_client/libsignal_client.dart';
```

**无需显式初始化**，库会自动加载 native 动态库。

### 4. 基础使用示例

```dart
import 'package:libsignal_client/libsignal_client.dart';
import 'dart:convert';
import 'dart:typed_data';

Future<void> main() async {
  // 1. 生成身份密钥
  final aliceIdentity = IdentityKeyPair.generate();
  final bobIdentity = IdentityKeyPair.generate();

  // 2. 创建存储
  final aliceStore = InMemorySessionStore();
  final bobStore = InMemorySessionStore();

  // 3. Bob 生成 PreKey Bundle
  final bobBundle = PreKeyBundle(/* ... */);

  // 4. Alice 建立会话
  final sessionBuilder = SessionBuilder(
    remoteAddress: ProtocolAddress('+14152222222', 1),
    sessionStore: aliceStore,
    identityKeyStore: InMemoryIdentityKeyStore(
      identityKeyPair: aliceIdentity,
      localRegistrationId: 1,
   自动构建

### 工作原理

本项目通过平台原生构建系统实现自动编译：

- **iOS/macOS**: CocoaPods `prepare_command` 在首次 `pod install` 时自动构建
- **Android**: Gradle `buildRustLibrary` 任务在首次编译前自动构建

### 构建流程

首次构建时会自动：
1. ✅ 检测 Rust 工具链（cargo）
2. ✅ 检测平台要求（iOS/macOS 自动，Android 需要 NDK）
3. ✅ 安装交叉编译目标
4. ✅ 编译 Rust 原生库
5. ✅ 集成到 Flutter 应用

### 手动构建（可选）

如果需要手动预编译原生库：

```bash
cd flutter

# iOS
bash build_ios.sh

# Android
export ANDROID_NDK_HOME=/path/to/ndk
bash build_android.sh

# macOS
bash build_ffi.sh
```

### 清理重新构建

```bash
# Flutter 清理
flutter clean
flutter pub get

# iOS
cd ios && rm -rf Pods Podfile.lock && pod install

# Android
cd android && ./gradlew clean

# macOS
cd macos && rm -rf Pods Podfile.lock && pod install
  final plaintext = await cipher.decrypt(ciphertext);
  print(utf8.decode(plaintext)); // Hello!
}
```

完整示例请查看 [USAGE.md](USAGE.md)。

## 构建 Native 库

首次使用或更新 Rust 代码后需要构建：

```bash
cd flutter
./build_ffi.sh  # iOS/macOS/Linux
# 或
./build_android.sh  # Android
./build_ios.sh      # iOS
```

## 测试

运行测试套件：

```bash
flutter test
```

当前测试: **48/48 通过 ✅**
自动构建 | 状态 |
|------|------|----------|------|
| Android | arm64-v8a, armeabi-v7a, x86_64, x86 | ✅ Gradle | ✅ 已测试 |
| iOS | arm64, x86_64 (Simulator) | ✅ CocoaPods | ✅ 已测试 |
| macOS | arm64 (Apple Silicon), x86_64 (Intel) | ✅ CocoaPods | ✅ 已测试 |
| Linux | x86_64 | ⚠️ 手动 | ✅ 支持 |
| Windows | x86_64 | ⚠️ 手动 | ✅ 支持 |

### 平台特性

- **iOS/macOS**: 使用 `DynamicLibrary.process()` 静态链接，所有符号通过 `-force_load` 强制加载
- *平台集成说明](PLATFORM_INTEGRATION.md) - 自动构建配置详情
- [Android 配置](android/README.md) - Android NDK 设置
- [*Android**: 使用 `DynamicLibrary.open()` 动态加载 .so 文件
- **Linux/Windows**: 需要手动预编译并放置库文件

## 故障排除

### iOS: "symbol not found" 错误
确保 CocoaPods 正确应用了 `-force_load` 标志：
```bash
cd ios && pod install
grep "force_load" Pods/Target\ Support\ Files/Pods-Runner/*.xcconfig
```

### Android: "ANDROID_NDK_HOME is not set"
```bash
export ANDROID_NDK_HOME=$HOME/Library/Android/sdk/ndk/25.1.8937393
# 添加到 ~/.zshrc 或 ~/.bash_profile 永久生效
```

### Cargo 未找到
```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source $HOME/.cargo/env
```

### 首次构建时间较长
Rust 原生库首次编译需要几分钟，这是正常的。后续构建会快很多。可以查看构建日志：
- iOS/macOS: `pod install` 输出
- Android: Gradle 构建输出
- `IdentityKeyStore` - 身份密钥
- `PreKeyStore` - 一次性预密钥
- `SignedPreKeyStore` - 签名预密钥
- `KyberPreKeyStore` - Kyber 预密钥（后量子）

提供了 `InMemory*` 实现用于测试，**生产环境必须使用持久化存储**。

### 消息类型

- `PreKeySignalMessage` - 首次建立会话的消息
- `SignalMessage` - 会话建立后的消息
- `SenderKeyDistributionMessage` - 群组密钥分发

### 安全验证

```dart
final generator = NumericFingerprintGenerator(iterations: 5200);
final fingerprint = generator.create(
  version: 1,
  localIdentifier: utf8.encode(myPhone),
  localKey: myIdentity.publicKey.publicKey,
  remoteIdentifier: utf8.encode(theirPhone),
  remoteKey: theirIdentity.publicKey.publicKey,
);

// 显示 60 位数字安全码
print(fingerprint.displayable.formatted);

// 或生成 QR 码
final qrData = fingerprint.scannable.encoding;
```

## 平台支持

| 平台 | 架构 | 状态 |
|------|------|------|
| Android | arm64-v8a, armeabi-v7a, x86_64, x86 | ✅ |
| iOS | arm64, x86_64 (Simulator) | ✅ |
| macOS | arm64 (Apple Silicon), x86_64 (Intel) | ✅ |
| Linux | x86_64 | ✅ |
| Windows | x86_64 | ✅ |

## 文档

- [详细使用指南](USAGE.md) - 完整的 API 使用说明
- [测试用例](test/) - 48 个测试示例
- [Signal Protocol 规范](https://signal.org/docs/)

## 许可证

AGPL-3.0 - 与 [libsignal](https://github.com/signalapp/libsignal) 相同

## 贡献

欢迎提交 Issue 和 Pull Request！

## Architecture

This Flutter package uses Dart FFI to call into the native Rust library. The structure is:

- `lib/src/native/` - Dart FFI bindings generated from C headers
- `lib/src/` - High-level Dart APIs
- Native library built from `rust/bridge/ffi/`
