# libsignal_client for Flutter

A Flutter plugin providing Dart bindings for the Signal Protocol implementation.

## Getting started

Add this to your package's `pubspec.yaml` file:

```yaml
dependencies:
  libsignal_client: ^0.86.6
```

## Usage

```dart
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  // Initialize the library
  SignalClient.initialize();

  // Create a protocol address
  final address = ProtocolAddress('alice', 1);
  print('Created address: $address');

  // Generate random bytes
  final randomBytes = SignalClient.generateRandomBytes(32);
  print('Generated ${randomBytes.length} random bytes');

  // Get library version
  final version = SignalClient.getVersion();
  print('libsignal version: $version');
}
```

## Building from source

1. Ensure you have Rust installed
2. Run the build script:

```bash
cd flutter
./build_ffi.sh
```

This will build the native library for your platform.

## Platform support

- ✅ Android
- ✅ iOS
- ✅ Linux
- ✅ macOS
- ✅ Windows

## Additional information

This is a Flutter binding for [libsignal](https://github.com/signalapp/libsignal).
For more information about the Signal Protocol, visit [signal.org](https://signal.org/docs/).
