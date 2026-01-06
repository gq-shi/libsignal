# libsignal Flutter 插件 - 平台适配总结

## ✅ 已完成的平台适配

### iOS
- ✅ 自动检测并安装 Rust 工具链
- ✅ 自动添加 iOS 交叉编译目标 (aarch64-apple-ios, x86_64-apple-ios)
- ✅ 使用 `-force_load` 强制加载所有符号
- ✅ 通过 CocoaPods prepare_command 自动构建
- ✅ 支持架构: arm64 (真机)
- ⚠️  模拟器支持需要修复 x86_64 编译问题

**配置文件**: `flutter/ios/libsignal_client.podspec`

### macOS
- ✅ 自动检测并安装 Rust 工具链
- ✅ 自动添加 macOS 目标
- ✅ 通过 CocoaPods prepare_command 自动构建
- ✅ 使用 DynamicLibrary.process() 加载符号

**配置文件**: `flutter/macos/libsignal_client.podspec`

### Android
- ✅ Gradle 自动构建任务
- ✅ 自动检测 cargo 和 NDK
- ✅ 自动添加 Android 交叉编译目标
- ✅ 支持架构: arm64-v8a, armeabi-v7a, x86, x86_64
- ⚠️  需要手动设置 ANDROID_NDK_HOME 环境变量

**配置文件**: `flutter/android/build.gradle`

## 🔧 环境要求

### 所有平台
```bash
# 安装 Rust
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
```

### Android 额外要求
```bash
# 设置 NDK 路径
export ANDROID_NDK_HOME=$HOME/Library/Android/sdk/ndk/25.1.8937393
```

## 📝 使用方式

### 作为 Git 依赖
```yaml
dependencies:
  libsignal_client:
    git:
      url: https://github.com/signalapp/libsignal.git
      path: flutter
```

首次构建时会：
1. 检测 Rust 工具链
2. 安装所需的交叉编译目标
3. 编译平台对应的原生库
4. 自动集成到应用中

### 手动构建
```bash
# iOS
cd libsignal/flutter
bash build_ios.sh

# Android
bash build_android.sh

# macOS
bash build_ffi.sh
```

## 🎯 FFI 加载策略

- **iOS/macOS**: 使用 `DynamicLibrary.process()` - 静态链接后从进程空间加载
- **Android/Linux**: 使用 `DynamicLibrary.open('libsignal_ffi.so')` - 动态加载 .so 文件
- **Windows**: 使用 `DynamicLibrary.open('signal_ffi.dll')` - 动态加载 .dll 文件

## 📦 构建产物

### iOS
- `flutter/ios/libsignal_ffi.a` - 静态库 (arm64)

### Android
- `flutter/android/src/main/jniLibs/arm64-v8a/libsignal_ffi.so`
- `flutter/android/src/main/jniLibs/armeabi-v7a/libsignal_ffi.so`
- `flutter/android/src/main/jniLibs/x86/libsignal_ffi.so`
- `flutter/android/src/main/jniLibs/x86_64/libsignal_ffi.so`

### macOS
- `flutter/bin/macos/libsignal_ffi.dylib` - 动态库

## 🐛 常见问题

### "symbol not found" 错误
- iOS: 确保使用了 `-force_load` 链接器标志
- 检查 `Pods-Runner` xcconfig 中的 `OTHER_LDFLAGS`

### "ANDROID_NDK_HOME is not set"
```bash
export ANDROID_NDK_HOME=/path/to/ndk
# 添加到 ~/.zshrc 或 ~/.bash_profile
```

### Cargo 未找到
```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
source $HOME/.cargo/env
```

### 清理重新构建
```bash
# Flutter
flutter clean
flutter pub get

# iOS
cd ios && pod install --repo-update

# Android
cd android && ./gradlew clean
```
