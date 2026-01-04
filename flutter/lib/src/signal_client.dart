import 'dart:ffi' as ffi;
import 'dart:math';
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'error.dart';
import 'native/libsignal_ffi.dart';
import 'native/ffi_bridge.dart';

/// Main client interface for libsignal
class SignalClient {
  static bool _initialized = false;

  /// Initializes the libsignal library
  static void initialize() {
    if (_initialized) {
      return;
    }

    // Load the native library to ensure it's available
    LibSignalFfi.dylib;

    // Initialize FFI bindings
    Ffi.instance;

    _initialized = true;
  }

  /// Generates cryptographically secure random bytes
  static Uint8List generateRandomBytes(int length) {
    if (length <= 0) {
      throw SignalException('Length must be positive');
    }

    // Use Dart's secure random number generator
    final random = Random.secure();
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = random.nextInt(256);
    }
    return bytes;
  }

  /// Gets the version of the libsignal library
  static String getVersion() {
    // This matches the pubspec.yaml version
    return '0.86.6';
  }
}
