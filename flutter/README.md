# libsignal-client for Flutter

This package provides Flutter/Dart bindings for libsignal-client using FFI (Foreign Function Interface).

## Building

To build the native library for Flutter:

```shell
$ cd flutter
$ ./build_ffi.sh
```

This will build the Rust library as a dynamic library for your platform.

## Testing

To run the tests:

```shell
$ flutter test
```

## Usage

Add this to your `pubspec.yaml`:

```yaml
dependencies:
  libsignal_client:
    path: ../libsignal/flutter
```

Then in your Dart code:

```dart
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  // Use libsignal APIs
}
```

## Platform Support

- ✅ Android (arm64-v8a, armeabi-v7a, x86_64, x86)
- ✅ iOS (arm64, x86_64)
- ✅ Linux (x86_64)
- ✅ macOS (arm64, x86_64)
- ✅ Windows (x86_64)

## Architecture

This Flutter package uses Dart FFI to call into the native Rust library. The structure is:

- `lib/src/native/` - Dart FFI bindings generated from C headers
- `lib/src/` - High-level Dart APIs
- Native library built from `rust/bridge/ffi/`
