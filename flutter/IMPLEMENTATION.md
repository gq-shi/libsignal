# Flutter Bridge Implementation

This document describes the Flutter bridge implementation for libsignal.

## Overview

The Flutter bridge provides Dart/Flutter bindings to the libsignal Rust library using FFI (Foreign Function Interface). This allows Flutter applications to use the Signal Protocol for end-to-end encrypted messaging.

## Architecture

```
┌─────────────────┐
│  Flutter App    │
│  (Dart code)    │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  Dart FFI       │
│  Bindings       │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  libsignal-ffi  │
│  (Rust cdylib)  │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│  libsignal-core │
│  (Rust library) │
└─────────────────┘
```

## Project Structure

```
flutter/
├── lib/
│   ├── libsignal_client.dart          # Main library export
│   └── src/
│       ├── signal_client.dart         # Main client interface
│       ├── protocol_address.dart      # Protocol address types
│       ├── identity_key.dart          # Identity key types
│       ├── error.dart                 # Error types
│       └── native/
│           ├── libsignal_ffi.dart     # FFI library loader
│           └── ffi_helpers.dart       # FFI utility functions
├── test/
│   └── libsignal_client_test.dart     # Unit tests
├── example/
│   └── lib/
│       └── main.dart                  # Example Flutter app
├── android/                            # Android platform configuration
├── ios/                                # iOS platform configuration
├── build_ffi.sh                       # Build script for desktop platforms
├── build_android.sh                   # Build script for Android
├── build_ios.sh                       # Build script for iOS
├── pubspec.yaml                       # Dart package configuration
└── README.md                          # Documentation
```

## Changes Made

### 1. Rust FFI Configuration

**File:** `rust/bridge/ffi/Cargo.toml`

Changed the crate-type to include both `staticlib` (for iOS) and `cdylib` (for Android, Linux, macOS, Windows):

```toml
[lib]
name = "signal_ffi"
crate-type = ["staticlib", "cdylib"]
```

### 2. Flutter Package Structure

Created a complete Flutter plugin package with:

- **Dart API layer**: High-level Dart APIs that wrap the FFI calls
- **FFI bindings**: Low-level FFI bindings to the Rust library
- **Platform support**: Configuration for Android, iOS, Linux, macOS, and Windows
- **Example app**: Demonstration of the library usage
- **Tests**: Unit tests for the Dart API

### 3. Build Scripts

Created three build scripts:

1. **build_ffi.sh**: Builds the native library for the current desktop platform
2. **build_android.sh**: Builds for all Android architectures (arm64-v8a, armeabi-v7a, x86, x86_64)
3. **build_ios.sh**: Builds for iOS architectures (arm64, x86_64 simulator)

## Building

### Prerequisites

- Rust toolchain installed
- Flutter SDK installed
- For Android: Android NDK installed and `ANDROID_NDK_HOME` set
- For iOS: Xcode and Xcode command line tools installed

### Building for Desktop (macOS, Linux, Windows)

```bash
cd flutter
./build_ffi.sh
```

### Building for Android

```bash
cd flutter
./build_android.sh
```

### Building for iOS

```bash
cd flutter
./build_ios.sh
```

### Running Tests

```bash
cd flutter
flutter test
```

### Running the Example App

```bash
cd flutter/example
flutter run
```

## Usage Example

```dart
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  // Initialize the library
  SignalClient.initialize();

  // Create a protocol address
  final address = ProtocolAddress('alice', 1);
  print('Address: $address');

  // Generate random bytes
  final randomBytes = SignalClient.generateRandomBytes(32);
  print('Generated ${randomBytes.length} random bytes');

  // Create an identity key
  final keyBytes = List.generate(32, (i) => i);
  final identityKey = IdentityKey.fromList(keyBytes);
  print('Identity key: ${identityKey.toHexString()}');
}
```

## API Coverage

Currently implemented:

- ✅ Library initialization
- ✅ ProtocolAddress (name + device ID)
- ✅ IdentityKey (public key representation)
- ✅ Error handling
- ✅ Random byte generation (placeholder)

To be implemented (requires additional FFI bindings):

- [ ] Session management
- [ ] Message encryption/decryption
- [ ] Group operations
- [ ] Key agreement
- [ ] Sealed sender
- [ ] And more...

## Testing

The implementation includes:

1. **Unit tests** (`test/libsignal_client_test.dart`): Tests for the Dart API layer
2. **Example app** (`example/lib/main.dart`): Interactive demonstration of the APIs

## Platform Support

| Platform | Architecture | Status |
|----------|-------------|--------|
| Android  | arm64-v8a   | ✅ Configured |
| Android  | armeabi-v7a | ✅ Configured |
| Android  | x86_64      | ✅ Configured |
| Android  | x86         | ✅ Configured |
| iOS      | arm64       | ✅ Configured |
| iOS      | x86_64      | ✅ Configured |
| macOS    | arm64       | ✅ Configured |
| macOS    | x86_64      | ✅ Configured |
| Linux    | x86_64      | ✅ Configured |
| Windows  | x86_64      | ✅ Configured |

## Next Steps

1. **Generate FFI bindings**: Use `ffigen` to automatically generate Dart FFI bindings from the C header file
2. **Implement core APIs**: Add Dart wrappers for session management, encryption, etc.
3. **Add integration tests**: Test the full stack from Dart to Rust
4. **Optimize performance**: Profile and optimize FFI calls
5. **Add documentation**: Write comprehensive API documentation
6. **Publish**: Consider publishing to pub.dev if appropriate

## Contributing

When adding new APIs:

1. Add the Rust FFI function in `rust/bridge/ffi/`
2. Update the C header file with `cbindgen`
3. Regenerate Dart FFI bindings with `ffigen`
4. Add high-level Dart wrapper in `lib/src/`
5. Export from `lib/libsignal_client.dart`
6. Add tests in `test/`
7. Update example app if needed

## License

Copyright 2024 Signal Messenger, LLC

Licensed under the GNU AGPLv3: https://www.gnu.org/licenses/agpl-3.0.html
