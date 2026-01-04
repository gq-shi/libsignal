// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:typed_data';
import 'dart:ffi' as ffi;
import 'package:ffi/ffi.dart';

import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';
import 'protocol_address.dart';
import 'identity_key.dart';

/// Represents a Signal Protocol message
class SignalMessage {
  ffi.Pointer<SignalMessageOpaque>? _nativeHandle;

  /// Creates a SignalMessage from an existing native handle (internal use)
  SignalMessage._fromNativeHandle(this._nativeHandle) {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('Invalid native handle');
    }
  }

  /// Deserializes a SignalMessage from bytes
  factory SignalMessage.deserialize(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw SignalException('SignalMessage bytes cannot be empty');
    }

    final outputPtr = malloc<ffi.Pointer<SignalMessageOpaque>>();
    final dataPtr = malloc<ffi.Uint8>(bytes.length);

    try {
      dataPtr.asTypedList(bytes.length).setAll(0, bytes);
      
      final bufferPtr = malloc<SignalBorrowedBuffer>();
      bufferPtr.ref.base = dataPtr;
      bufferPtr.ref.length = bytes.length;

      final error = Ffi.instance.signalMessageDeserialize(outputPtr, bufferPtr.ref);
      checkError(error);

      return SignalMessage._fromNativeHandle(outputPtr.value);
    } finally {
      malloc.free(bufferPtr);
      malloc.free(dataPtr);
      malloc.free(outputPtr);
    }
  }

  /// Serializes the SignalMessage to bytes
  Uint8List serialize() {
    final bufferPtr = malloc<SignalOwnedBuffer>();

    try {
      final error = Ffi.instance.signalMessageSerialize(bufferPtr, nativeHandle);
      checkError(error);

      final buffer = bufferPtr.ref;
      final bytes = buffer.base.asTypedList(buffer.length);
      return Uint8List.fromList(bytes);
    } finally {
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
    }
  }

  /// Gets the sender's ratchet key
  PublicKey getSenderRatchetKey() {
    final outputPtr = malloc<ffi.Pointer<SignalPublicKey>>();

    try {
      final error = Ffi.instance.signalMessageGetSenderRatchetKey(outputPtr, nativeHandle);
      checkError(error);

      return PublicKey.fromNativeHandle(outputPtr.value);
    } finally {
      malloc.free(outputPtr);
    }
  }

  /// Gets the message body
  Uint8List getBody() {
    final bufferPtr = malloc<SignalOwnedBuffer>();

    try {
      final error = Ffi.instance.signalMessageGetBody(bufferPtr, nativeHandle);
      checkError(error);

      final buffer = bufferPtr.ref;
      final bytes = buffer.base.asTypedList(buffer.length);
      return Uint8List.fromList(bytes);
    } finally {
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
    }
  }

  /// Gets the message version
  int getMessageVersion() {
    final resultPtr = malloc<ffi.Uint32>();

    try {
      final error = Ffi.instance.signalMessageGetMessageVersion(resultPtr, nativeHandle);
      checkError(error);

      return resultPtr.value;
    } finally {
      malloc.free(resultPtr);
    }
  }

  /// Gets the counter (chain key index)
  int getCounter() {
    final resultPtr = malloc<ffi.Uint32>();

    try {
      final error = Ffi.instance.signalMessageGetCounter(resultPtr, nativeHandle);
      checkError(error);

      return resultPtr.value;
    } finally {
      malloc.free(resultPtr);
    }
  }

  /// Gets the native handle (internal use)
  ffi.Pointer<SignalMessageOpaque> get nativeHandle {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('SignalMessage has been disposed');
    }
    return _nativeHandle!;
  }

  /// Disposes the native resources
  void dispose() {
    if (_nativeHandle != null && _nativeHandle != ffi.nullptr) {
      Ffi.instance.signalMessageDestroy(_nativeHandle!);
      _nativeHandle = null;
    }
  }
}

/// Represents a PreKey Signal Protocol message
class PreKeySignalMessage {
  ffi.Pointer<SignalPreKeySignalMessageOpaque>? _nativeHandle;

  /// Creates a PreKeySignalMessage from an existing native handle (internal use)
  PreKeySignalMessage._fromNativeHandle(this._nativeHandle) {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('Invalid native handle');
    }
  }

  /// Deserializes a PreKeySignalMessage from bytes
  factory PreKeySignalMessage.deserialize(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw SignalException('PreKeySignalMessage bytes cannot be empty');
    }

    final outputPtr = malloc<ffi.Pointer<SignalPreKeySignalMessageOpaque>>();
    final dataPtr = malloc<ffi.Uint8>(bytes.length);

    try {
      dataPtr.asTypedList(bytes.length).setAll(0, bytes);
      
      final bufferPtr = malloc<SignalBorrowedBuffer>();
      bufferPtr.ref.base = dataPtr;
      bufferPtr.ref.length = bytes.length;

      final error = Ffi.instance.preKeySignalMessageDeserialize(outputPtr, bufferPtr.ref);
      checkError(error);

      return PreKeySignalMessage._fromNativeHandle(outputPtr.value);
    } finally {
      malloc.free(bufferPtr);
      malloc.free(dataPtr);
      malloc.free(outputPtr);
    }
  }

  /// Serializes the PreKeySignalMessage to bytes
  Uint8List serialize() {
    final bufferPtr = malloc<SignalOwnedBuffer>();

    try {
      final error = Ffi.instance.preKeySignalMessageSerialize(bufferPtr, nativeHandle);
      checkError(error);

      final buffer = bufferPtr.ref;
      final bytes = buffer.base.asTypedList(buffer.length);
      return Uint8List.fromList(bytes);
    } finally {
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
    }
  }

  /// Gets the message version
  int getMessageVersion() {
    final resultPtr = malloc<ffi.Uint8>();

    try {
      final error = Ffi.instance.preKeySignalMessageGetVersion(resultPtr, nativeHandle);
      checkError(error);

      return resultPtr.value;
    } finally {
      malloc.free(resultPtr);
    }
  }

  /// Gets the registration ID
  int getRegistrationId() {
    final resultPtr = malloc<ffi.Uint32>();

    try {
      final error = Ffi.instance.preKeySignalMessageGetRegistrationId(resultPtr, nativeHandle);
      checkError(error);

      return resultPtr.value;
    } finally {
      malloc.free(resultPtr);
    }
  }

  /// Gets the PreKey ID (if present)
  int? getPreKeyId() {
    final hasValuePtr = malloc<ffi.Bool>();
    final valuePtr = malloc<ffi.Uint32>();

    try {
      final error = Ffi.instance.preKeySignalMessageGetPreKeyId(
        hasValuePtr,
        valuePtr,
        nativeHandle,
      );
      checkError(error);

      return hasValuePtr.value ? valuePtr.value : null;
    } finally {
      malloc.free(hasValuePtr);
      malloc.free(valuePtr);
    }
  }

  /// Gets the signed PreKey ID
  int getSignedPreKeyId() {
    final resultPtr = malloc<ffi.Uint32>();

    try {
      final error = Ffi.instance.preKeySignalMessageGetSignedPreKeyId(resultPtr, nativeHandle);
      checkError(error);

      return resultPtr.value;
    } finally {
      malloc.free(resultPtr);
    }
  }

  /// Gets the base key
  PublicKey getBaseKey() {
    final outputPtr = malloc<ffi.Pointer<SignalPublicKey>>();

    try {
      final error = Ffi.instance.preKeySignalMessageGetBaseKey(outputPtr, nativeHandle);
      checkError(error);

      return PublicKey.fromNativeHandle(outputPtr.value);
    } finally {
      malloc.free(outputPtr);
    }
  }

  /// Gets the identity key
  IdentityKey getIdentityKey() {
    final outputPtr = malloc<ffi.Pointer<SignalPublicKey>>();

    try {
      final error = Ffi.instance.preKeySignalMessageGetIdentityKey(outputPtr, nativeHandle);
      checkError(error);

      return IdentityKey.fromPublicKey(PublicKey.fromNativeHandle(outputPtr.value));
    } finally {
      malloc.free(outputPtr);
    }
  }

  /// Gets the embedded SignalMessage
  SignalMessage getSignalMessage() {
    final outputPtr = malloc<ffi.Pointer<SignalMessageOpaque>>();

    try {
      final error = Ffi.instance.preKeySignalMessageGetSignalMessage(outputPtr, nativeHandle);
      checkError(error);

      return SignalMessage._fromNativeHandle(outputPtr.value);
    } finally {
      malloc.free(outputPtr);
    }
  }

  /// Gets the native handle (internal use)
  ffi.Pointer<SignalPreKeySignalMessageOpaque> get nativeHandle {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('PreKeySignalMessage has been disposed');
    }
    return _nativeHandle!;
  }

  /// Disposes the native resources
  void dispose() {
    if (_nativeHandle != null && _nativeHandle != ffi.nullptr) {
      Ffi.instance.preKeySignalMessageDestroy(_nativeHandle!);
      _nativeHandle = null;
    }
  }
}

/// Represents a ciphertext message (either SignalMessage or PreKeySignalMessage)
enum CiphertextMessageType {
  whisper(2),
  preKey(3),
  senderKey(7),
  plaintext(8);

  final int value;
  const CiphertextMessageType(this.value);
}

class CiphertextMessage {
  final dynamic _message; // SignalMessage or PreKeySignalMessage
  final CiphertextMessageType type;

  CiphertextMessage._(this._message, this.type);

  factory CiphertextMessage.fromSignalMessage(SignalMessage message) {
    return CiphertextMessage._(message, CiphertextMessageType.whisper);
  }

  factory CiphertextMessage.fromPreKeySignalMessage(PreKeySignalMessage message) {
    return CiphertextMessage._(message, CiphertextMessageType.preKey);
  }

  Uint8List serialize() {
    if (_message is SignalMessage) {
      return (_message as SignalMessage).serialize();
    } else if (_message is PreKeySignalMessage) {
      return (_message as PreKeySignalMessage).serialize();
    }
    throw SignalException('Unknown message type');
  }

  SignalMessage? asSignalMessage() => _message is SignalMessage ? _message : null;
  PreKeySignalMessage? asPreKeySignalMessage() => _message is PreKeySignalMessage ? _message : null;

  void dispose() {
    if (_message is SignalMessage) {
      (_message as SignalMessage).dispose();
    } else if (_message is PreKeySignalMessage) {
      (_message as PreKeySignalMessage).dispose();
    }
  }
}

class SignalException implements Exception {
  final String message;
  final int? code;

  SignalException(this.message, [this.code]);

  @override
  String toString() {
    if (code != null) {
      return 'SignalException(code: $code, message: $message)';
    }
    return 'SignalException: $message';
  }
}
