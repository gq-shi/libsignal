import 'dart:ffi' as ffi;
import 'package:ffi/ffi.dart';

import 'libsignal_ffi_bindings.dart';
import '../error.dart';

/// Singleton accessor for FFI bindings
class Ffi {
  static SignalFfiBindings? _instance;

  static SignalFfiBindings get instance {
    _instance ??= SignalFfiBindings();
    return _instance!;
  }
}

/// Checks for FFI errors and throws appropriate Dart exceptions
void checkError(ffi.Pointer<SignalFfiError> error) {
  if (error == ffi.nullptr) {
    return;
  }

  try {
    final messagePtr = Ffi.instance.errorGetMessage(error);
    final code = Ffi.instance.errorGetCode(error);

    String message = 'Unknown error';
    if (messagePtr != ffi.nullptr) {
      message = messagePtr.cast<Utf8>().toDartString();
    }

    throw _createException(message, code);
  } finally {
    Ffi.instance.errorFree(error);
  }
}

/// Creates the appropriate exception type based on error code
Exception _createException(String message, int code) {
  // Error codes from signal_ffi.h
  const invalidKey = 40;
  const invalidSignature = 41;
  const untrustedIdentity = 60;
  const invalidProtocolAddress = 84;

  switch (code) {
    case invalidKey:
    case invalidSignature:
      return InvalidKeyException(message, code: code);
    case untrustedIdentity:
      return UntrustedIdentityException(message, code: code);
    case invalidProtocolAddress:
      return SignalProtocolException(message, code: code);
    default:
      return SignalException(message, code: code);
  }
}

/// Helper to free owned buffers
void freeOwnedBuffer(ffi.Pointer<SignalOwnedBuffer> buffer) {
  if (buffer == ffi.nullptr) return;

  final buf = buffer.ref;
  if (buf.base != ffi.nullptr && buf.length > 0) {
    Ffi.instance.freeBuffer(buf.base, buf.length);
  }
}

/// Helper to free strings
void freeString(ffi.Pointer<ffi.Char> str) {
  if (str != ffi.nullptr) {
    Ffi.instance.freeString(str);
  }
}
