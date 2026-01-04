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

  /// Gets the internal native handle.
  /// 
  /// This is used internally for FFI interop with the native library.
  ffi.Pointer<SignalPreKeyRecord> get nativeHandle => _ptr;

  /// Creates a PreKeyRecord from a native pointer (internal/FFI use only).
  /// 
  /// This is used by the FFI bridge to wrap native pointers.
  static PreKeyRecord fromFfiPointer(ffi.Pointer<SignalPreKeyRecord> ptr) {
    return PreKeyRecord._(ptr);
  }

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
      final resultPtr = calloc<SignalMutPointerPreKeyRecord>();
      final publicWrapper = calloc<SignalConstPointerPublicKey>();
      publicWrapper.ref.raw = publicKey.pointer;
      final privateWrapper = calloc<SignalConstPointerPrivateKey>();
      privateWrapper.ref.raw = privateKey.pointer;
      
      final error = Ffi.instance.signal_pre_key_record_new(
        resultPtr,
        id,
        publicWrapper.ref,
        privateWrapper.ref,
      );

      checkError(error);

      final result = PreKeyRecord._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      calloc.free(publicWrapper);
      calloc.free(privateWrapper);
      return result;
    });
  }

  /// Deserializes a pre-key record from bytes.
  /// 
  /// Throws [SignalException] if deserialization fails.
  factory PreKeyRecord.deserialize(Uint8List bytes) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPreKeyRecord>();
      final buffer = arena<SignalBorrowedBuffer>();
      buffer.ref.base = arena<ffi.Uint8>(bytes.length).cast<ffi.UnsignedChar>();
      buffer.ref.base.cast<ffi.Uint8>().asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.length = bytes.length;

      final error = Ffi.instance.signal_pre_key_record_deserialize(
        resultPtr,
        buffer.ref,
      );

      checkError(error);

      final result = PreKeyRecord._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      return result;
    });
  }

  /// Serializes this pre-key record to bytes.
  /// 
  /// Throws [SignalException] if serialization fails.
  Uint8List serialize() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      final wrapper = calloc<SignalConstPointerPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_record_serialize(
        buffer,
        wrapper.ref,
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
      final wrapper = calloc<SignalConstPointerPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_record_get_id(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Gets the public key from this pre-key record.
  /// 
  /// Returns the public key.
  /// Throws [SignalException] on error.
  PublicKey getPublicKey() {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPublicKey>();
      final wrapper = calloc<SignalConstPointerPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_record_get_public_key(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      final result = PublicKey.fromPointer(resultPtr.ref.raw);
      calloc.free(resultPtr);
      calloc.free(wrapper);
      return result;
    });
  }

  /// Gets the private key from this pre-key record.
  /// 
  /// Returns the private key.
  /// Throws [SignalException] on error.
  PrivateKey getPrivateKey() {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPrivateKey>();
      final wrapper = calloc<SignalConstPointerPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_record_get_private_key(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      final result = PrivateKey.fromPointer(resultPtr.ref.raw);
      calloc.free(resultPtr);
      calloc.free(wrapper);
      return result;
    });
  }

  /// Gets the internal pointer to the pre-key record.
  /// 
  /// This is used internally for FFI calls.
  ffi.Pointer<SignalPreKeyRecord> get pointer => _ptr;

  /// Frees the native resources associated with this pre-key record.
  void dispose() {
    final wrapper = calloc<SignalMutPointerPreKeyRecord>();
    wrapper.ref.raw = _ptr;
    Ffi.instance.signal_pre_key_record_destroy(wrapper.ref);
    calloc.free(wrapper);
  }
}
