// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'error.dart';
import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';

/// A Kyber pre-key record for post-quantum secure key exchange.
///
/// KyberPreKeyRecords contain a Kyber key pair and metadata for
/// establishing post-quantum secure sessions. They are similar to
/// regular pre-keys but use the Kyber key encapsulation mechanism (KEM).
class KyberPreKeyRecord {
  ffi.Pointer<SignalKyberPreKeyRecord>? _ptr;

  KyberPreKeyRecord._(this._ptr) {
    if (_ptr == null || _ptr == ffi.nullptr) {
      throw SignalException('Invalid KyberPreKeyRecord pointer');
    }
  }

  /// Creates a KyberPreKeyRecord from a native pointer (internal use only).
  /// 
  /// This is used by the FFI bridge to wrap native pointers.
  static KyberPreKeyRecord fromPointer(ffi.Pointer<SignalKyberPreKeyRecord> ptr) {
    return KyberPreKeyRecord._(ptr);
  }

  /// Creates a new Kyber pre-key record.
  ///
  /// [id] - The unique ID for this Kyber pre-key.
  /// [timestamp] - The timestamp when this key was created (milliseconds since epoch).
  /// [keyPair] - The Kyber key pair (public and secret).
  /// [signature] - The signature over the public key, signed by the identity key.
  ///
  /// Throws [SignalException] on error.
  factory KyberPreKeyRecord.create(
    int id,
    int timestamp,
    ffi.Pointer<SignalKyberKeyPair> keyPair,
    Uint8List signature,
  ) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerKyberPreKeyRecord>();
      
      // Prepare signature buffer
      final signatureBuffer = arena<SignalBorrowedBuffer>();
      signatureBuffer.ref.base = arena<ffi.Uint8>(signature.length).cast<ffi.UnsignedChar>();
      signatureBuffer.ref.base.cast<ffi.Uint8>().asTypedList(signature.length)
          .setAll(0, signature);
      signatureBuffer.ref.length = signature.length;
      
      // Wrap the key pair pointer
      final keyPairWrapper = calloc<SignalConstPointerKyberKeyPair>();
      keyPairWrapper.ref.raw = keyPair;
      
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_new(
          resultPtr,
          id,
          timestamp,
          keyPairWrapper.ref,
          signatureBuffer.ref,
        );
        
        checkError(error);
        
        final result = KyberPreKeyRecord._(resultPtr.ref.raw);
        return result;
      } finally {
        calloc.free(resultPtr);
        calloc.free(keyPairWrapper);
      }
    });
  }

  /// Deserializes a Kyber pre-key record from bytes.
  ///
  /// [bytes] - The serialized Kyber pre-key record.
  ///
  /// Returns the deserialized record.
  /// Throws [SignalException] on error.
  factory KyberPreKeyRecord.deserialize(Uint8List bytes) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerKyberPreKeyRecord>();
      
      final buffer = arena<SignalBorrowedBuffer>();
      buffer.ref.base = arena<ffi.Uint8>(bytes.length).cast<ffi.UnsignedChar>();
      buffer.ref.base.cast<ffi.Uint8>().asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.length = bytes.length;
      
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_deserialize(
          resultPtr,
          buffer.ref,
        );
        
        checkError(error);
        
        final result = KyberPreKeyRecord._(resultPtr.ref.raw);
        return result;
      } finally {
        calloc.free(resultPtr);
      }
    });
  }

  /// Gets the ID of this Kyber pre-key.
  ///
  /// Returns the pre-key ID.
  /// Throws [SignalException] on error.
  int getId() {
    final wrapper = calloc<SignalConstPointerKyberPreKeyRecord>();
    wrapper.ref.raw = _ptr!;
    
    try {
      final result = calloc<ffi.Uint32>();
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_get_id(
          result,
          wrapper.ref,
        );
        checkError(error);
        return result.value;
      } finally {
        calloc.free(result);
      }
    } finally {
      calloc.free(wrapper);
    }
  }

  /// Gets the timestamp of this Kyber pre-key.
  ///
  /// Returns the timestamp in milliseconds since epoch.
  /// Throws [SignalException] on error.
  int getTimestamp() {
    final wrapper = calloc<SignalConstPointerKyberPreKeyRecord>();
    wrapper.ref.raw = _ptr!;
    
    try {
      final result = calloc<ffi.Uint64>();
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_get_timestamp(
          result,
          wrapper.ref,
        );
        checkError(error);
        return result.value;
      } finally {
        calloc.free(result);
      }
    } finally {
      calloc.free(wrapper);
    }
  }

  /// Gets the public key from this Kyber pre-key record.
  ///
  /// Returns the Kyber public key.
  /// Throws [SignalException] on error.
  ffi.Pointer<SignalKyberPublicKey> getPublicKey() {
    final wrapper = calloc<SignalConstPointerKyberPreKeyRecord>();
    wrapper.ref.raw = _ptr!;
    
    try {
      final resultPtr = calloc<SignalMutPointerKyberPublicKey>();
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_get_public_key(
          resultPtr,
          wrapper.ref,
        );
        checkError(error);
        return resultPtr.ref.raw;
      } finally {
        calloc.free(resultPtr);
      }
    } finally {
      calloc.free(wrapper);
    }
  }

  /// Gets the secret key from this Kyber pre-key record.
  ///
  /// Returns the Kyber secret key.
  /// Throws [SignalException] on error.
  ffi.Pointer<SignalKyberSecretKey> getSecretKey() {
    final wrapper = calloc<SignalConstPointerKyberPreKeyRecord>();
    wrapper.ref.raw = _ptr!;
    
    try {
      final resultPtr = calloc<SignalMutPointerKyberSecretKey>();
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_get_secret_key(
          resultPtr,
          wrapper.ref,
        );
        checkError(error);
        return resultPtr.ref.raw;
      } finally {
        calloc.free(resultPtr);
      }
    } finally {
      calloc.free(wrapper);
    }
  }

  /// Gets the signature of this Kyber pre-key.
  ///
  /// Returns the signature bytes.
  /// Throws [SignalException] on error.
  Uint8List getSignature() {
    final wrapper = calloc<SignalConstPointerKyberPreKeyRecord>();
    wrapper.ref.raw = _ptr!;
    
    try {
      final bufferPtr = calloc<SignalOwnedBuffer>();
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_get_signature(
          bufferPtr,
          wrapper.ref,
        );
        checkError(error);
        
        final buffer = bufferPtr.ref;
        final bytes = buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length);
        final result = Uint8List.fromList(bytes);
        
        // Free the owned buffer
        Ffi.instance.signal_free_buffer(buffer.base, buffer.length);
        return result;
      } finally {
        calloc.free(bufferPtr);
      }
    } finally {
      calloc.free(wrapper);
    }
  }

  /// Serializes this Kyber pre-key record to bytes.
  ///
  /// Returns the serialized bytes.
  /// Throws [SignalException] on error.
  Uint8List serialize() {
    final wrapper = calloc<SignalConstPointerKyberPreKeyRecord>();
    wrapper.ref.raw = _ptr!;
    
    try {
      final bufferPtr = calloc<SignalOwnedBuffer>();
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_serialize(
          bufferPtr,
          wrapper.ref,
        );
        checkError(error);
        
        final buffer = bufferPtr.ref;
        final bytes = buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length);
        final result = Uint8List.fromList(bytes);
        
        // Free the owned buffer
        Ffi.instance.signal_free_buffer(buffer.base, buffer.length);
        return result;
      } finally {
        calloc.free(bufferPtr);
      }
    } finally {
      calloc.free(wrapper);
    }
  }

  /// Gets the native handle pointer (for internal FFI use).
  ffi.Pointer<SignalKyberPreKeyRecord> get nativeHandle {
    if (_ptr == null) {
      throw SignalException('KyberPreKeyRecord has been disposed');
    }
    return _ptr!;
  }

  /// Disposes the native resources.
  void dispose() {
    if (_ptr != null && _ptr != ffi.nullptr) {
      final wrapper = calloc<SignalMutPointerKyberPreKeyRecord>();
      wrapper.ref.raw = _ptr!;
      Ffi.instance.signal_kyber_pre_key_record_destroy(wrapper.ref);
      calloc.free(wrapper);
      _ptr = null;
    }
  }
}
