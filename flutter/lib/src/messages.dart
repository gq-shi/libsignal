// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'package:ffi/ffi.dart';

import 'native/libsignal_ffi_bindings.dart' as bindings;
import 'native/ffi_bridge.dart';
import 'error.dart';

// Type aliases to avoid naming conflicts with our Dart classes
typedef NativeSignalMessage = bindings.SignalMessage;
typedef NativeSignalCiphertextMessage = bindings.SignalCiphertextMessage;
typedef NativePreKeySignalMessage = bindings.SignalPreKeySignalMessage;

/// A Signal Protocol encrypted message (Whisper message).
/// 
/// This represents a message encrypted using the Double Ratchet algorithm
/// in an established session. Used for all messages after the initial 
/// PreKeySignalMessage exchange.
class SignalMessage {
  final ffi.Pointer<NativeSignalMessage> _ptr;

  SignalMessage._(this._ptr);
  
  /// Creates a SignalMessage from a native pointer.
  /// The pointer must be a valid SignalMessage pointer.
  SignalMessage.fromPointer(ffi.Pointer<NativeSignalMessage> ptr) : _ptr = ptr;
  
  /// Internal constructor from CiphertextMessage pointer.
  /// 
  /// This properly converts a CiphertextMessage (which contains a SignalMessage)
  /// to a native SignalMessage pointer by serializing and deserializing.
  factory SignalMessage.fromCiphertext(ffi.Pointer<NativeSignalCiphertextMessage> ciphertextPtr) {
    // Step 1: Serialize the CiphertextMessage to get the raw bytes
    final serializedBuffer = calloc<bindings.SignalOwnedBuffer>();
    try {
      final ciphertextWrapper = calloc<bindings.SignalConstPointerCiphertextMessage>();
      ciphertextWrapper.ref.raw = ciphertextPtr;
      
      final serializeError = Ffi.instance.signal_ciphertext_message_serialize(
        serializedBuffer,
        ciphertextWrapper.ref,
      );
      
      calloc.free(ciphertextWrapper);
      
      if (serializeError != ffi.nullptr) {
        checkError(serializeError);
      }
      
      // Step 2: Deserialize as SignalMessage
      final messagePtr = calloc<bindings.SignalMutPointerSignalMessage>();
      
      final borrowedBuffer = calloc<bindings.SignalBorrowedBuffer>();
      borrowedBuffer.ref.base = serializedBuffer.ref.base;
      borrowedBuffer.ref.length = serializedBuffer.ref.length;
      
      final deserializeError = Ffi.instance.signal_message_deserialize(
        messagePtr,
        borrowedBuffer.ref,
      );
      
      calloc.free(borrowedBuffer);
      
      if (deserializeError != ffi.nullptr) {
        // Free the owned buffer before throwing
        if (serializedBuffer.ref.base != ffi.nullptr) {
          Ffi.instance.signal_free_buffer(
            serializedBuffer.ref.base,
            serializedBuffer.ref.length,
          );
        }
        checkError(deserializeError);
      }
      
      // Free the serialized buffer (no longer needed)
      if (serializedBuffer.ref.base != ffi.nullptr) {
        Ffi.instance.signal_free_buffer(
          serializedBuffer.ref.base,
          serializedBuffer.ref.length,
        );
      }
      
      final result = SignalMessage._(messagePtr.ref.raw);
      calloc.free(messagePtr);
      return result;
    } finally {
      calloc.free(serializedBuffer);
    }
  }

  /// Gets the internal pointer to the signal message.
  ffi.Pointer<NativeSignalMessage> get pointer => _ptr;

  /// Frees the native resources associated with this message.
  void dispose() {
    // Will be implemented when FFI bindings are added
  }
}

/// A PreKey Signal Protocol message.
/// 
/// This is the first message sent when establishing a new session.
/// It contains the necessary key material for the recipient to establish
/// their side of the session.
class PreKeySignalMessage {
  final ffi.Pointer<NativePreKeySignalMessage> _ptr;

  PreKeySignalMessage._(this._ptr);
  
  /// Creates a PreKeySignalMessage from a native pointer.
  PreKeySignalMessage.fromPointer(ffi.Pointer<NativePreKeySignalMessage> ptr) : _ptr = ptr;
  
  /// Internal constructor from CiphertextMessage pointer.
  /// 
  /// This properly converts a CiphertextMessage (which contains a PreKeySignalMessage)
  /// to a native PreKeySignalMessage pointer by serializing and deserializing.
  factory PreKeySignalMessage.fromCiphertext(ffi.Pointer<NativeSignalCiphertextMessage> ciphertextPtr) {
    // Step 1: Serialize the CiphertextMessage to get the raw bytes
    final serializedBuffer = calloc<bindings.SignalOwnedBuffer>();
    try {
      final ciphertextWrapper = calloc<bindings.SignalConstPointerCiphertextMessage>();
      ciphertextWrapper.ref.raw = ciphertextPtr;
      
      final serializeError = Ffi.instance.signal_ciphertext_message_serialize(
        serializedBuffer,
        ciphertextWrapper.ref,
      );
      
      calloc.free(ciphertextWrapper);
      
      if (serializeError != ffi.nullptr) {
        checkError(serializeError);
      }
      
      // Step 2: Deserialize as PreKeySignalMessage
      final messagePtr = calloc<bindings.SignalMutPointerPreKeySignalMessage>();
      
      final borrowedBuffer = calloc<bindings.SignalBorrowedBuffer>();
      borrowedBuffer.ref.base = serializedBuffer.ref.base;
      borrowedBuffer.ref.length = serializedBuffer.ref.length;
      
      final deserializeError = Ffi.instance.signal_pre_key_signal_message_deserialize(
        messagePtr,
        borrowedBuffer.ref,
      );
      
      calloc.free(borrowedBuffer);
      
      if (deserializeError != ffi.nullptr) {
        // Free the owned buffer before throwing
        if (serializedBuffer.ref.base != ffi.nullptr) {
          Ffi.instance.signal_free_buffer(
            serializedBuffer.ref.base,
            serializedBuffer.ref.length,
          );
        }
        checkError(deserializeError);
      }
      
      // Free the serialized buffer (no longer needed)
      if (serializedBuffer.ref.base != ffi.nullptr) {
        Ffi.instance.signal_free_buffer(
          serializedBuffer.ref.base,
          serializedBuffer.ref.length,
        );
      }
      
      final result = PreKeySignalMessage._(messagePtr.ref.raw);
      calloc.free(messagePtr);
      return result;
    } finally {
      calloc.free(serializedBuffer);
    }
  }

  /// Gets the internal pointer to the pre-key signal message.
  ffi.Pointer<NativePreKeySignalMessage> get pointer => _ptr;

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
