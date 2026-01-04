// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'native/libsignal_ffi_bindings.dart';
import 'native/ffi_bridge.dart';
import 'error.dart';
import 'identity_key.dart';

/// Represents a Signal Protocol pre-key record.
/// 
/// Pre-keys are used in the initial key exchange to establish a session.
/// Each pre-key has a unique ID and an associated key pair.
class PreKeyRecord {
  final ffi.Pointer<SignalPreKeyRecord> _ptr;

  PreKeyRecord._(this._ptr);

  /// Creates a new pre-key record.
  /// 
  /// [id] - The unique ID for this pre-key.
  /// [publicKey] - The public key.
  /// [privateKey] - The private key.
  /// 
  /// Throws [SignalException] on error.
  factory PreKeyRecord.create(
    int id,
    PublicKey publicKey,
    PrivateKey privateKey,
  ) {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Pointer<SignalPreKeyRecord>>();
      
      final error = Ffi.instance.signal_pre_key_record_new(
        resultPtr,
        id,
        publicKey.pointer,
        privateKey.pointer,
      );

      checkError(error);

      return PreKeyRecord._(resultPtr.value);
    });
  }

  /// Deserializes a pre-key record from bytes.
  /// 
  /// Throws [SignalException] if deserialization fails.
  factory PreKeyRecord.deserialize(Uint8List bytes) {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Pointer<SignalPreKeyRecord>>();
      final buffer = arena<SignalBorrowedBuffer>();
      buffer.ref.base = arena<ffi.Uint8>(bytes.length);
      buffer.ref.base.cast<ffi.Uint8>().asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.length = bytes.length;

      final error = Ffi.instance.signal_pre_key_record_deserialize(
        resultPtr,
        buffer.ref,
      );

      checkError(error);

      return PreKeyRecord._(resultPtr.value);
    });
  }

  /// Serializes this pre-key record to bytes.
  /// 
  /// Throws [SignalException] if serialization fails.
  Uint8List serialize() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      
      final error = Ffi.instance.signal_pre_key_record_serialize(
        buffer,
        _ptr,
      );

      checkError(error);

      try {
        final result = Uint8List.fromList(
          buffer.ref.base.cast<ffi.Uint8>().asTypedList(buffer.ref.length)
        );
        return result;
      } finally {
        // Free the buffer allocated by Rust
        freeOwnedBuffer(buffer);
      }
    });
  }

  /// Gets the ID of this pre-key.
  /// 
  /// Returns the pre-key ID.
  /// Throws [SignalException] on error.
  int getId() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      
      final error = Ffi.instance.signal_pre_key_record_get_id(
        resultPtr,
        _ptr,
      );

      checkError(error);

      return resultPtr.value;
    });
  }

  /// Gets the public key from this pre-key record.
  /// 
  /// Returns the public key.
  /// Throws [SignalException] on error.
  PublicKey getPublicKey() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Pointer<SignalPublicKey>>();
      
      final error = Ffi.instance.signal_pre_key_record_get_public_key(
        resultPtr,
        _ptr,
      );

      checkError(error);

      return PublicKey.fromPointer(resultPtr.value);
    });
  }

  /// Gets the private key from this pre-key record.
  /// 
  /// Returns the private key.
  /// Throws [SignalException] on error.
  PrivateKey getPrivateKey() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Pointer<SignalPrivateKey>>();
      
      final error = Ffi.instance.signal_pre_key_record_get_private_key(
        resultPtr,
        _ptr,
      );

      checkError(error);

      return PrivateKey.fromPointer(resultPtr.value);
    });
  }

  /// Gets the internal pointer to the pre-key record.
  /// 
  /// This is used internally for FFI calls.
  ffi.Pointer<SignalPreKeyRecord> get pointer => _ptr;

  /// Frees the native resources associated with this pre-key record.
  void dispose() {
    Ffi.instance.signal_pre_key_record_destroy(_ptr);
  }
}
