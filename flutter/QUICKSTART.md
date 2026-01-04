# Flutter Bridge 快速开始指南

## 已完成的工作

✅ 创建了 `flutter-support` Git 分支  
✅ 建立了完整的 Flutter 插件项目结构  
✅ 实现了 Dart FFI 桥接层  
✅ 添加了高级 Dart API  
✅ 配置了多平台支持（Android, iOS, macOS, Linux, Windows）  
✅ 创建了示例应用和测试  
✅ 修改了 Rust FFI 配置以支持动态库编译  

## 项目结构

```
libsignal/
├── flutter/                    # 新增的 Flutter 插件
│   ├── lib/                    # Dart 源代码
│   │   ├── src/
│   │   │   ├── signal_client.dart
│   │   │   ├── protocol_address.dart
│   │   │   ├── identity_key.dart
│   │   │   ├── error.dart
│   │   │   └── native/         # FFI 绑定
│   │   └── libsignal_client.dart
│   ├── test/                   # 单元测试
│   ├── example/                # 示例应用
│   ├── android/                # Android 配置
│   ├── ios/                    # iOS 配置
│   ├── build_ffi.sh           # 桌面平台构建脚本
│   ├── build_android.sh       # Android 构建脚本
│   ├── build_ios.sh           # iOS 构建脚本
│   └── pubspec.yaml           # Flutter 包配置
└── rust/bridge/ffi/Cargo.toml # 已修改：添加 cdylib 支持
```

## 快速开始

### 1. 构建本地库

**桌面平台（macOS/Linux/Windows）：**
```bash
cd flutter
./build_ffi.sh
```

**Android：**
```bash
cd flutter
./build_android.sh  # 需要设置 ANDROID_NDK_HOME
```

**iOS：**
```bash
cd flutter
./build_ios.sh
```

### 2. 运行测试

```bash
cd flutter
flutter test
```

### 3. 运行示例应用

```bash
cd flutter/example
flutter run
```

## API 示例

```dart
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  // 初始化库
  SignalClient.initialize();

  // 创建协议地址
  final address = ProtocolAddress('alice', 1);
  print('地址: $address');  // 输出: 地址: alice:1

  // 生成随机字节
  final bytes = SignalClient.generateRandomBytes(32);
  print('生成了 ${bytes.length} 个随机字节');

  // 创建身份密钥
  final keyBytes = List.generate(32, (i) => i);
  final key = IdentityKey.fromList(keyBytes);
  print('身份密钥: ${key.toHexString()}');
}
```

## 已实现的功能

- ✅ 库初始化
- ✅ ProtocolAddress（协议地址）
- ✅ IdentityKey（身份密钥）
- ✅ 异常处理
- ✅ 随机字节生成（占位实现）

## 待实现功能

需要完善更多 FFI 绑定以支持：

- [ ] 会话管理
- [ ] 消息加密/解密
- [ ] 群组操作
- [ ] 密钥协商
- [ ] Sealed Sender
- [ ] 更多核心功能...

## 技术要点

### Rust FFI 修改

修改了 `rust/bridge/ffi/Cargo.toml`：

```toml
[lib]
name = "signal_ffi"
crate-type = ["staticlib", "cdylib"]  # 添加了 cdylib
```

- `staticlib`：用于 iOS（静态链接）
- `cdylib`：用于 Android、macOS、Linux、Windows（动态链接）

### FFI 桥接方式

使用 Dart FFI 直接调用 Rust C API：

```
Flutter App (Dart)
    ↓
Dart FFI Bindings
    ↓
libsignal_ffi.so/.dylib/.dll (Rust)
    ↓
libsignal Core (Rust)
```

### 平台支持

| 平台 | 架构 | 库类型 | 状态 |
|------|------|--------|------|
| Android | arm64/armv7/x86_64/x86 | .so | ✅ |
| iOS | arm64/x86_64 | .a | ✅ |
| macOS | arm64/x86_64 | .dylib | ✅ |
| Linux | x86_64 | .so | ✅ |
| Windows | x86_64 | .dll | ✅ |

## 下一步

1. **生成 FFI 绑定**：使用 `ffigen` 从 C 头文件自动生成完整的 Dart FFI 绑定
2. **实现核心 API**：添加会话管理、加密等功能的 Dart 包装
3. **性能优化**：分析和优化 FFI 调用
4. **文档完善**：编写完整的 API 文档
5. **测试覆盖**：增加集成测试

## 文档

- [README.md](README.md) - 用户文档
- [IMPLEMENTATION.md](IMPLEMENTATION.md) - 实现细节
- [CHANGELOG.md](CHANGELOG.md) - 变更日志

## Git 分支信息

- **分支名称**：`flutter-support`
- **提交数量**：1 个提交
- **文件变更**：26 个新文件，1 个修改

查看更改：
```bash
git log flutter-support
git diff main..flutter-support
```

## 许可证

Copyright 2024 Signal Messenger, LLC  
Licensed under the GNU AGPLv3
