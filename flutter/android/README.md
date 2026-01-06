# Android 构建配置

## 自动构建

此 Android 插件会在首次构建时自动编译 Rust 库。

## 前提条件

1. **Rust 工具链**
   ```bash
   curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
   ```

2. **Android NDK**
   - 通过 Android Studio SDK Manager 安装 NDK (建议版本 25.x)
   - 或从 https://developer.android.com/ndk/downloads 下载

3. **设置环境变量**
   ```bash
   export ANDROID_NDK_HOME=$HOME/Library/Android/sdk/ndk/25.1.8937393
   # 或
   export ANDROID_NDK_ROOT=$HOME/Library/Android/sdk/ndk/25.1.8937393
   ```

## 手动构建

如果需要手动构建 Rust 库：

```bash
cd /path/to/libsignal
bash flutter/build_android.sh
```

## 支持的架构

- arm64-v8a (64位 ARM)
- armeabi-v7a (32位 ARM)
- x86 (32位 x86)
- x86_64 (64位 x86)

## 故障排除

### 错误：cargo not found
安装 Rust: https://rustup.rs

### 错误：ANDROID_NDK_HOME is not set
设置 NDK 路径:
```bash
export ANDROID_NDK_HOME=/path/to/android/ndk
```

### 清理构建
```bash
cd flutter/android
./gradlew clean
```
