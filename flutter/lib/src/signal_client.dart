import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'error.dart';
import 'native/libsignal_ffi.dart';

/// Main client interface for libsignal
class SignalClient {
  /// Initializes the libsignal library
  static void initialize() {
    // Load the native library to ensure it's available
    LibSignalFfi.dylib;
  }

  /// Generates a random 32-byte value
  static Uint8List generateRandomBytes(int length) {
    if (length <= 0) {
      throw SignalException('Length must be positive');
    }
    
    // This is a placeholder - in a real implementation, this would call
    // into the native library's random generation
    final bytes = Uint8List(length);
    for (int i = 0; i < length; i++) {
      bytes[i] = DateTime.now().microsecondsSinceEpoch % 256;
    }
    return bytes;
  }

  /// Gets the version of the libsignal library
  static String getVersion() {
    // This would normally call into the native library
    return '0.86.6';
  }
}
