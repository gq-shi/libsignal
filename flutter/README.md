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
      url: https://github.com/your-username/libsignal.git
      path: flutter
      ref: flutter-support
```

### 2. 导入库

```dart
import 'package:libsignal_client/libsignal_client.dart';
```

**无需显式初始化**，库会自动加载 native 动态库。

### 3. 基础使用示例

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
    ),
  );
  await sessionBuilder.processPreKeyBundle(bobBundle);

  // 5. 加密消息
  final cipher = SessionCipher(/* ... */);
  final message = Uint8List.fromList(utf8.encode('Hello!'));
  final ciphertext = await cipher.encrypt(message);
  
  // 6. 解密消息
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

## 核心概念

### Store 接口

必须实现的存储接口：
- `SessionStore` - 会话状态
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
