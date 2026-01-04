// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'native/libsignal_ffi_bindings.dart';
import 'native/ffi_bridge.dart';
import 'error.dart';
import 'identity_key.dart';

/// Represents a Signal Protocol signed pre-key record.
/// 
/// Signed pre-keys are similar to pre-keys but include a signature
/// from the identity key to prevent man-in-the-middle attacks.
class SignedPreKeyRecord {
  final ffi.Pointer<SignalSignedPreKeyRecord> _ptr;

  SignedPreKeyRecord._(this._ptr);

  /// Gets the internal native handle.
  /// 
  /// This is used internally for FFI interop with the native library.
  ffi.Pointer<SignalSignedPreKeyRecord> get nativeHandle => _ptr;

  /// Creates a SignedPreKeyRecord from a native pointer (internal/FFI use only).
  /// 
  /// This is used by the FFI bridge to wrap native pointers.
  static SignedPreKeyRecord fromFfiPointer(ffi.Pointer<SignalSignedPreKeyRecord> ptr) {
    return SignedPreKeyRecord._(ptr);
  }

  /// Creates a new signed pre-key record.
  /// 
  /// [id] - The unique ID for this signed pre-key.
  /// [timestamp] - The timestamp when this key was created (in milliseconds).
  /// [publicKey] - The public key.
  /// [privateKey] - The private key.
  /// [signature] - The signature over the public key.
  /// 
  /// Throws [SignalException] on error.
  factory SignedPreKeyRecord.create(
    int id,
    int timestamp,
    PublicKey publicKey,
    PrivateKey privateKey,
    Uint8List signature,
  ) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerSignedPreKeyRecord>();
      final buffer = arena<SignalBorrowedBuffer>();
      buffer.ref.base = arena<ffi.Uint8>(signature.length).cast<ffi.UnsignedChar>();
      buffer.ref.base.cast<ffi.Uint8>().asTypedList(signature.length).setAll(0, signature);
      buffer.ref.length = signature.length;
      
      final publicWrapper = calloc<SignalConstPointerPublicKey>();
      publicWrapper.ref.raw = publicKey.pointer;
      final privateWrapper = calloc<SignalConstPointerPrivateKey>();
      privateWrapper.ref.raw = privateKey.pointer;
      
      final error = Ffi.instance.signal_signed_pre_key_record_new(
        resultPtr,
        id,
        timestamp,
        publicWrapper.ref,
        privateWrapper.ref,
        buffer.ref,
      );

      checkError(error);
      final result = SignedPreKeyRecord._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      calloc.free(publicWrapper);
      calloc.free(privateWrapper);
      return result;
    });
  }

  /// Deserializes a signed pre-key record from bytes.
  /// 
  /// Throws [SignalException] if deserialization fails.
  factory SignedPreKeyRecord.deserialize(Uint8List bytes) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerSignedPreKeyRecord>();
      final buffer = arena<SignalBorrowedBuffer>();
      buffer.ref.base = arena<ffi.Uint8>(bytes.length).cast<ffi.UnsignedChar>();
      buffer.ref.base.cast<ffi.Uint8>().asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.length = bytes.length;

      final error = Ffi.instance.signal_signed_pre_key_record_deserialize(
        resultPtr,
        buffer.ref,
      );

      checkError(error);

      final result = SignedPreKeyRecord._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      return result;
    });
  }

  /// Serializes this signed pre-key record to bytes.
  /// 
  /// Throws [SignalException] if serialization fails.
  Uint8List serialize() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      final wrapper = calloc<SignalConstPointerSignedPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_signed_pre_key_record_serialize(
        buffer,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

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

  /// Gets the ID of this signed pre-key.
  /// 
  /// Returns the signed pre-key ID.
  /// Throws [SignalException] on error.
  int getId() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerSignedPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_signed_pre_key_record_get_id(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Gets the timestamp when this signed pre-key was created.
  /// 
  /// Returns the timestamp in milliseconds.
  /// Throws [SignalException] on error.
  int getTimestamp() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint64>();
      final wrapper = calloc<SignalConstPointerSignedPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_signed_pre_key_record_get_timestamp(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Gets the public key from this signed pre-key record.
  /// 
  /// Returns the public key.
  /// Throws [SignalException] on error.
  PublicKey getPublicKey() {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPublicKey>();
      final wrapper = calloc<SignalConstPointerSignedPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_signed_pre_key_record_get_public_key(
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

  /// Gets the private key from this signed pre-key record.
  /// 
  /// Returns the private key.
  /// Throws [SignalException] on error.
  PrivateKey getPrivateKey() {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPrivateKey>();
      final wrapper = calloc<SignalConstPointerSignedPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_signed_pre_key_record_get_private_key(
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

  /// Gets the signature over the public key.
  /// 
  /// Returns the signature bytes.
  /// Throws [SignalException] on error.
  Uint8List getSignature() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      final wrapper = calloc<SignalConstPointerSignedPreKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_signed_pre_key_record_get_signature(
        buffer,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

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

  /// Gets the internal pointer to the signed pre-key record.
  /// 
  /// This is used internally for FFI calls.
  ffi.Pointer<SignalSignedPreKeyRecord> get pointer => _ptr;

  /// Frees the native resources associated with this signed pre-key record.
  void dispose() {
    final wrapper = calloc<SignalMutPointerSignedPreKeyRecord>();
    wrapper.ref.raw = _ptr;
    Ffi.instance.signal_signed_pre_key_record_destroy(wrapper.ref);
    calloc.free(wrapper);
  }
}
