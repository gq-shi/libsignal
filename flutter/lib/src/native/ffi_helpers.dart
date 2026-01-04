import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'libsignal_ffi.dart';

/// Type definitions for FFI callbacks and structures
typedef SignalFfiErrorPtr = ffi.Pointer<ffi.Void>;
typedef SignalFfiBufferPtr = ffi.Pointer<ffi.Uint8>;

/// Helper class for FFI operations
class FfiHelpers {
  /// Converts a Dart string to a native C string
  static ffi.Pointer<ffi.Char> stringToNative(String str) {
    return str.toNativeUtf8().cast<ffi.Char>();
  }

  /// Converts a native C string to a Dart string
  static String nativeToString(ffi.Pointer<ffi.Char> ptr) {
    return ptr.cast<Utf8>().toDartString();
  }

  /// Converts a Uint8List to a native buffer
  static ffi.Pointer<ffi.Uint8> uint8ListToNative(Uint8List data) {
    final ptr = malloc.allocate<ffi.Uint8>(data.length);
    final list = ptr.asTypedList(data.length);
    list.setAll(0, data);
    return ptr;
  }

  /// Converts a native buffer to a Uint8List
  static Uint8List nativeToUint8List(ffi.Pointer<ffi.Uint8> ptr, int length) {
    return Uint8List.fromList(ptr.asTypedList(length));
  }

  /// Frees a native pointer
  static void freeNative(ffi.Pointer ptr) {
    malloc.free(ptr);
  }
}

/// Wrapper for calling FFI functions with error handling
class FfiCall {
  /// Calls an FFI function and handles errors
  static T call<T>(T Function() fn, String operation) {
    try {
      return fn();
    } catch (e) {
      throw Exception('FFI error during $operation: $e');
    }
  }
}
