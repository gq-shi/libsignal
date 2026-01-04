// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'native/libsignal_ffi_bindings.dart';
import 'native/ffi_bridge.dart';
import 'error.dart';

/// Represents a Kyber key pair for post-quantum secure key encapsulation.
/// 
/// Kyber is a post-quantum key encapsulation mechanism (KEM) used in Signal Protocol v3
/// to provide security against quantum computer attacks. Each key pair consists of:
/// - A public key that can be shared with others
/// - A secret key that must be kept private
/// 
/// Kyber keys are used in the initial key exchange when establishing a new session.
class KyberKeyPair {
  final ffi.Pointer<SignalKyberKeyPair> _ptr;

  KyberKeyPair._(this._ptr);

  /// Gets the internal native handle.
  /// 
  /// This is used internally for FFI interop with the native library.
  ffi.Pointer<SignalKyberKeyPair> get nativeHandle => _ptr;

  /// Generates a new random Kyber key pair.
  /// 
  /// This uses cryptographically secure random number generation to create
  /// a fresh key pair suitable for use in establishing secure sessions.
  /// 
  /// Returns a new [KyberKeyPair] instance.
  /// 
  /// Throws [SignalException] if key generation fails.
  /// 
  /// Example:
  /// ```dart
  /// final keyPair = KyberKeyPair.generate();
  /// final publicKey = keyPair.getPublicKey();
  /// final secretKey = keyPair.getSecretKey();
  /// ```
  factory KyberKeyPair.generate() {
    final resultPtr = calloc<SignalMutPointerKyberKeyPair>();
    try {
      final error = Ffi.instance.signal_kyber_key_pair_generate(resultPtr);
      checkError(error);
      return KyberKeyPair._(resultPtr.ref.raw);
    } finally {
      calloc.free(resultPtr);
    }
  }

  /// Gets the public key from this key pair.
  /// 
  /// The public key can be safely shared with others and is used to establish
  /// secure sessions. It's typically included in a PreKeyBundle.
  /// 
  /// Returns a pointer to the native [SignalKyberPublicKey] structure.
  /// The returned pointer is owned by this key pair and should not be freed.
  /// 
  /// Throws [SignalException] on error.
  ffi.Pointer<SignalKyberPublicKey> getPublicKey() {
    final resultPtr = calloc<SignalMutPointerKyberPublicKey>();
    try {
      final keyPairWrapper = calloc<SignalConstPointerKyberKeyPair>();
      keyPairWrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_kyber_key_pair_get_public_key(
        resultPtr,
        keyPairWrapper.ref,
      );
      checkError(error);
      
      calloc.free(keyPairWrapper);
      return resultPtr.ref.raw;
    } finally {
      calloc.free(resultPtr);
    }
  }

  /// Gets the secret key from this key pair.
  /// 
  /// The secret key must be kept private and is used to decrypt messages
  /// sent to the owner of this key pair. It should be stored securely in
  /// a KyberPreKeyStore.
  /// 
  /// Returns a pointer to the native [SignalKyberSecretKey] structure.
  /// The returned pointer is owned by this key pair and should not be freed.
  /// 
  /// Throws [SignalException] on error.
  ffi.Pointer<SignalKyberSecretKey> getSecretKey() {
    final resultPtr = calloc<SignalMutPointerKyberSecretKey>();
    try {
      final keyPairWrapper = calloc<SignalConstPointerKyberKeyPair>();
      keyPairWrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_kyber_key_pair_get_secret_key(
        resultPtr,
        keyPairWrapper.ref,
      );
      checkError(error);
      
      calloc.free(keyPairWrapper);
      return resultPtr.ref.raw;
    } finally {
      calloc.free(resultPtr);
    }
  }

  /// Serializes the public key to bytes.
  /// 
  /// Returns a [Uint8List] containing the serialized public key.
  /// This can be included in a PreKeyBundle for transmission.
  /// 
  /// Throws [SignalException] on error.
  Uint8List serializePublicKey() {
    return using((Arena arena) {
      final bufferPtr = calloc<SignalOwnedBuffer>();
      
      final publicKey = getPublicKey();
      final publicKeyWrapper = calloc<SignalConstPointerKyberPublicKey>();
      publicKeyWrapper.ref.raw = publicKey;
      
      final error = Ffi.instance.signal_kyber_public_key_serialize(
        bufferPtr,
        publicKeyWrapper.ref,
      );
      
      checkError(error);
      
      final length = bufferPtr.ref.length;
      final bytes = Uint8List.fromList(
        bufferPtr.ref.base.cast<ffi.Uint8>().asTypedList(length),
      );
      
      Ffi.instance.signal_free_buffer(bufferPtr.ref.base, bufferPtr.ref.length);
      calloc.free(bufferPtr);
      calloc.free(publicKeyWrapper);
      
      return bytes;
    });
  }

  /// Frees the native resources held by this key pair.
  /// 
  /// After calling dispose(), this object should not be used.
  void dispose() {
    final keyPairWrapper = calloc<SignalMutPointerKyberKeyPair>();
    keyPairWrapper.ref.raw = _ptr;
    Ffi.instance.signal_kyber_key_pair_destroy(keyPairWrapper.ref);
    calloc.free(keyPairWrapper);
  }
}
