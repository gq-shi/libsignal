# 当前状态和已知问题

## ⚠️ 重要提示

**当前 FFI 实现还不能运行！** 需要以下步骤才能实际使用：

### 必需步骤

#### 1. 安装 Rust 工具链

```bash
# 安装 Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

# 添加到 PATH
source ~/.cargo/env

# 验证安装
cargo --version
rustc --version
```

#### 2. 构建本地库

**macOS (当前平台):**
```bash
cd flutter
./build_ffi.sh
```

这会：
- 编译 `rust/bridge/ffi` 为动态库
- 生成 `flutter/bin/macos/libsignal_ffi.dylib`

**其他平台:**
- Android: `./build_android.sh` (需要 NDK)
- iOS: `./build_ios.sh` (需要 Xcode)

#### 3. 验证构建

```bash
# 应该能看到库文件
ls -lh flutter/bin/macos/libsignal_ffi.dylib
```

#### 4. 运行测试

```bash
cd flutter
flutter test
```

### 已知问题

#### 问题 1: FFI 函数签名未验证 ⚠️

我们手动编写的 FFI 绑定基于 `signal_ffi.h` 头文件，但是：
- **没有通过实际编译验证**
- 某些函数签名可能不匹配
- 结构体布局可能有差异

**解决方案：**
1. 实际构建库
2. 运行测试验证
3. 根据错误调整绑定

#### 问题 2: 内存管理未充分测试 ⚠️

虽然实现了 `dispose()` 方法，但：
- 没有实际测试内存泄漏
- 没有验证 Rust 端的生命周期管理
- 没有压力测试

**建议：**
- 使用 Valgrind/Instruments 检测泄漏
- 添加生命周期测试
- 大量对象创建/销毁测试

#### 问题 3: 错误码映射可能不完整 ⚠️

`ffi_bridge.dart` 中只映射了几个常见错误码：
```dart
const invalidKey = 40;
const invalidSignature = 41;
const untrustedIdentity = 60;
const invalidProtocolAddress = 84;
```

完整的错误码列表在 `signal_ffi.h` 中有 50+ 个。

#### 问题 4: 某些 API 调用可能失败 🔴

特别是：
- `signal_identitykeypair_deserialize` 的返回类型
- `SignalKeyPairOutput` 结构体可能不正确

这些需要查看实际的 C 头文件定义。

### 修复优先级

#### 🔴 高优先级（必须修复）
1. ✅ 安装 Rust
2. ✅ 构建本地库
3. ⚠️  验证 FFI 函数签名
4. ⚠️  运行测试并修复错误

#### 🟡 中优先级（应该修复）
1. 完善错误码映射
2. 添加内存泄漏测试
3. 优化性能

#### 🟢 低优先级（可以优化）
1. 添加更多便利方法
2. 改进文档
3. 添加更多示例

## 正确的工作流程

### 步骤 1: 环境准备
```bash
# 1. 安装 Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh

# 2. 重新加载 shell 配置
source ~/.cargo/env

# 3. 验证
cargo --version
```

### 步骤 2: 构建库
```bash
cd /Volumes/ZHITAI_TiPlus7100_1TB/Code/Signal/libsignal/flutter
./build_ffi.sh
```

预期输出：
```
Building libsignal-ffi for macos (arm64/x86_64)...
   Compiling libsignal-ffi v0.86.6
    Finished release [optimized] target(s) in XX.XXs
Build complete! Library copied to flutter/bin/macos/
```

### 步骤 3: 测试
```bash
cd flutter
flutter test
```

### 步骤 4: 根据错误调整

如果看到类似错误：
```
Error: cannot open shared object file
```
→ 库路径配置问题

```
Error: undefined symbol: signal_xxx
```
→ 函数名不匹配，检查 FFI 绑定

```
Segmentation fault
```
→ 函数签名错误，检查参数类型

## 验证 FFI 绑定的方法

### 方法 1: 使用 ffigen（推荐）

```bash
cd flutter
flutter pub run ffigen
```

这会根据 `signal_ffi.h` 自动生成绑定到 `lib/src/native/libsignal_ffi_bindings_generated.dart`。

然后对比我们手写的版本。

### 方法 2: 手动验证

查看 `swift/Sources/SignalFfi/signal_ffi.h` 中的函数签名：

```c
// 例如 ProtocolAddress
SignalFfiError *signal_address_new(
    SignalMutPointerProtocolAddress *out, 
    const char *name, 
    uint32_t device_id
);
```

确保 Dart 绑定匹配：
```dart
typedef signal_address_new_native = SignalFfiErrorPtr Function(
  Pointer<Pointer<SignalProtocolAddress>>,  // out
  Pointer<Char>,                            // name  
  Uint32,                                   // device_id
);
```

## 下一步行动

**立即行动：**
1. 安装 Rust 工具链
2. 运行 `./build_ffi.sh`
3. 运行 `flutter test`
4. 根据错误修复 FFI 绑定

**之后：**
1. 验证所有测试通过
2. 检查内存泄漏
3. 添加更多功能

## 估计工作量

- **环境准备**: 10-20 分钟
- **首次构建**: 5-10 分钟（下载依赖）
- **修复 FFI 错误**: 1-3 小时
- **完整测试和验证**: 2-4 小时
- **总计**: 约 4-8 小时

## 总结

当前的代码是一个**完整的骨架实现**，包含：
- ✅ 正确的项目结构
- ✅ 完整的 Dart API 设计
- ✅ 手动编写的 FFI 绑定
- ✅ 全面的测试用例
- ✅ 示例应用

但需要：
- ❌ 实际构建本地库
- ❌ 验证 FFI 绑定正确性
- ❌ 通过所有测试

**下一步最重要的是：安装 Rust 并构建库！**
