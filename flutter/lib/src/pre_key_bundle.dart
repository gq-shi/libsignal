// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'native/libsignal_ffi_bindings.dart';
import 'native/ffi_bridge.dart';
import 'error.dart';
import 'identity_key.dart';

/// Represents a bundle of pre-keys sent from one device to another.
/// 
/// A pre-key bundle contains all the information needed to establish
/// a new session with a remote device, including:
/// - Registration ID and device ID
/// - One-time pre-key (optional)
/// - Signed pre-key
/// - Identity key
/// - Kyber pre-key (optional, for post-quantum security)
class PreKeyBundle {
  final ffi.Pointer<SignalPreKeyBundle> _ptr;

  PreKeyBundle._(this._ptr);
  
  /// Gets the internal native handle.
  ffi.Pointer<SignalPreKeyBundle> get nativeHandle => _ptr;

  /// Creates a new pre-key bundle.
  /// 
  /// [registrationId] - The remote registration ID.
  /// [deviceId] - The remote device ID.
  /// [preKeyId] - The one-time pre-key ID (null if not present).
  /// [preKey] - The one-time pre-key public key (null if not present).
  /// [signedPreKeyId] - The signed pre-key ID.
  /// [signedPreKey] - The signed pre-key public key.
  /// [signedPreKeySignature] - The signature over the signed pre-key.
  /// [identityKey] - The identity key of the remote device.
  /// [kyberPreKeyId] - The Kyber pre-key ID.
  /// [kyberPreKey] - The Kyber pre-key public key.
  /// [kyberPreKeySignature] - The signature over the Kyber pre-key.
  /// 
  /// NOTE: Kyber keys are REQUIRED in Signal Protocol v3 for post-quantum security.
  /// This constructor requires all Kyber parameters to be provided. 
  /// TODO: Add a convenience constructor that generates Kyber keys automatically.
  /// 
  /// Throws [SignalException] on error.
  factory PreKeyBundle.create({
    required int registrationId,
    required int deviceId,
    int? preKeyId,
    PublicKey? preKey,
    required int signedPreKeyId,
    required PublicKey signedPreKey,
    required Uint8List signedPreKeySignature,
    required PublicKey identityKey,
    required int kyberPreKeyId,
    required ffi.Pointer<SignalKyberPublicKey> kyberPreKey,
    required Uint8List kyberPreKeySignature,
  }) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPreKeyBundle>();
      
      // Prepare signed pre-key signature buffer
      final signedBuffer = arena<SignalBorrowedBuffer>();
      signedBuffer.ref.base = arena<ffi.Uint8>(signedPreKeySignature.length).cast<ffi.UnsignedChar>();
      signedBuffer.ref.base.cast<ffi.Uint8>().asTypedList(signedPreKeySignature.length)
          .setAll(0, signedPreKeySignature);
      signedBuffer.ref.length = signedPreKeySignature.length;
      
      // Prepare Kyber pre-key signature buffer
      final kyberBuffer = arena<SignalBorrowedBuffer>();
      kyberBuffer.ref.base = arena<ffi.Uint8>(kyberPreKeySignature.length).cast<ffi.UnsignedChar>();
      kyberBuffer.ref.base.cast<ffi.Uint8>().asTypedList(kyberPreKeySignature.length)
          .setAll(0, kyberPreKeySignature);
      kyberBuffer.ref.length = kyberPreKeySignature.length;
      
      // Create wrappers for all key pointers
      final preKeyWrapper = calloc<SignalConstPointerPublicKey>();
      if (preKey != null) {
        preKeyWrapper.ref.raw = preKey.pointer;
      } else {
        preKeyWrapper.ref.raw = ffi.nullptr;
      }
      final signedPreKeyWrapper = calloc<SignalConstPointerPublicKey>();
      signedPreKeyWrapper.ref.raw = signedPreKey.pointer;
      final identityKeyWrapper = calloc<SignalConstPointerPublicKey>();
      identityKeyWrapper.ref.raw = identityKey.pointer;
      final kyberPreKeyWrapper = calloc<SignalConstPointerKyberPublicKey>();
      kyberPreKeyWrapper.ref.raw = kyberPreKey;
      
      final error = Ffi.instance.signal_pre_key_bundle_new(
        resultPtr,
        registrationId,
        deviceId,
        preKeyId ?? 0,
        preKeyWrapper.ref,
        signedPreKeyId,
        signedPreKeyWrapper.ref,
        signedBuffer.ref,
        identityKeyWrapper.ref,
        kyberPreKeyId,
        kyberPreKeyWrapper.ref,
        kyberBuffer.ref,
      );

      checkError(error);

      final result = PreKeyBundle._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      calloc.free(preKeyWrapper);
      calloc.free(signedPreKeyWrapper);
      calloc.free(identityKeyWrapper);
      calloc.free(kyberPreKeyWrapper);
      return result;
    });
  }

  /// Gets the registration ID from this bundle.
  /// 
  /// Returns the registration ID.
  /// Throws [SignalException] on error.
  int getRegistrationId() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_registration_id(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Gets the device ID from this bundle.
  /// 
  /// Returns the device ID.
  /// Throws [SignalException] on error.
  int getDeviceId() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_device_id(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Gets the one-time pre-key ID from this bundle.
  /// 
  /// Returns the pre-key ID, or 0 if not present.
  /// Throws [SignalException] on error.
  int getPreKeyId() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_pre_key_id(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Gets the one-time pre-key public key from this bundle.
  /// 
  /// Returns the public key, or null if not present.
  /// Throws [SignalException] on error.
  PublicKey? getPreKeyPublic() {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPublicKey>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_pre_key_public(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);

      if (resultPtr.ref.raw == ffi.nullptr) {
        calloc.free(resultPtr);
        calloc.free(wrapper);
        return null;
      }

      final result = PublicKey.fromPointer(resultPtr.ref.raw);
      calloc.free(resultPtr);
      calloc.free(wrapper);
      return result;
    });
  }

  /// Gets the signed pre-key ID from this bundle.
  /// 
  /// Returns the signed pre-key ID.
  /// Throws [SignalException] on error.
  int getSignedPreKeyId() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_signed_pre_key_id(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Gets the signed pre-key public key from this bundle.
  /// 
  /// Returns the public key.
  /// Throws [SignalException] on error.
  PublicKey getSignedPreKeyPublic() {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPublicKey>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_signed_pre_key_public(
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

  /// Gets the signature over the signed pre-key.
  /// 
  /// Returns the signature bytes.
  /// Throws [SignalException] on error.
  Uint8List getSignedPreKeySignature() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_signed_pre_key_signature(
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

  /// Gets the identity key from this bundle.
  /// 
  /// Returns the identity key.
  /// Throws [SignalException] on error.
  PublicKey getIdentityKey() {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerPublicKey>();
      final wrapper = calloc<SignalConstPointerPreKeyBundle>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_pre_key_bundle_get_identity_key(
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

  /// Gets the internal pointer to the pre-key bundle.
  /// 
  /// This is used internally for FFI calls.
  ffi.Pointer<SignalPreKeyBundle> get pointer => _ptr;

  /// Frees the native resources associated with this pre-key bundle.
  void dispose() {
    final wrapper = calloc<SignalMutPointerPreKeyBundle>();
    wrapper.ref.raw = _ptr;
    Ffi.instance.signal_pre_key_bundle_destroy(wrapper.ref);
    calloc.free(wrapper);
  }
}
