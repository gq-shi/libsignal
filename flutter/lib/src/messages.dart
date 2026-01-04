// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;

import 'native/libsignal_ffi_bindings.dart';
import 'error.dart';

/// Placeholder for SignalMessage class.
/// This will be implemented with proper FFI bindings in the next phase.
class SignalMessage {
  final ffi.Pointer<ffi.Opaque> _ptr;

  SignalMessage._(this._ptr);
  
  /// Internal constructor from CiphertextMessage pointer (package private)
  SignalMessage.fromCiphertext(ffi.Pointer<SignalCiphertextMessage> ptr) 
      : _ptr = ptr.cast<ffi.Opaque>();

  /// Gets the internal pointer to the signal message.
  ffi.Pointer<ffi.Opaque> get pointer => _ptr;

  /// Frees the native resources associated with this message.
  void dispose() {
    // Will be implemented when FFI bindings are added
  }
}

/// Placeholder for PreKeySignalMessage class.
/// This will be implemented with proper FFI bindings in the next phase.
class PreKeySignalMessage {
  final ffi.Pointer<SignalPreKeySignalMessage> _ptr;

  PreKeySignalMessage._(this._ptr);
  
  /// Internal constructor from CiphertextMessage pointer (package private)
  PreKeySignalMessage.fromCiphertext(ffi.Pointer<SignalCiphertextMessage> ptr) 
      : _ptr = ptr.cast<SignalPreKeySignalMessage>();

  /// Gets the internal pointer to the pre-key signal message.
  ffi.Pointer<SignalPreKeySignalMessage> get pointer => _ptr;

  /// Frees the native resources associated with this message.
  void dispose() {
    // Will be implemented when FFI bindings are added
  }
}

/// Represents a ciphertext message.
enum CiphertextMessageType {
  whisper(2),
  preKey(3),
  senderKey(7),
  plaintext(8);

  final int value;
  const CiphertextMessageType(this.value);

  static CiphertextMessageType fromValue(int value) {
    return CiphertextMessageType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => throw SignalException('Invalid ciphertext message type: $value'),
    );
  }
}
