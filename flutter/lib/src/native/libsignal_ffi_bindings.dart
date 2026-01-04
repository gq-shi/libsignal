import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'libsignal_ffi.dart';

// ===== Opaque Types =====
final class SignalProtocolAddress extends ffi.Opaque {}

final class SignalPublicKey extends ffi.Opaque {}

final class SignalPrivateKey extends ffi.Opaque {}

final class SignalFfiError extends ffi.Opaque {}

final class SignalMessage extends ffi.Opaque {}

final class SignalPreKeySignalMessage extends ffi.Opaque {}

final class SignalSessionRecord extends ffi.Opaque {}

final class SignalSenderKeyRecord extends ffi.Opaque {}

final class SignalIdentityKeyPair extends ffi.Opaque {}

// ===== Structs =====

/// Borrowed buffer (pointer + length)
final class SignalBorrowedBuffer extends ffi.Struct {
  external ffi.Pointer<ffi.Uint8> base;
  @ffi.Size()
  external int length;
}

/// Owned buffer (pointer + length) - Rust will free this
final class SignalOwnedBuffer extends ffi.Struct {
  external ffi.Pointer<ffi.Uint8> base;
  @ffi.Size()
  external int length;
}

/// MutPointer wrapper for PublicKey
final class SignalMutPointerPublicKey extends ffi.Struct {
  external ffi.Pointer<SignalPublicKey> raw;
}

/// MutPointer wrapper for PrivateKey
final class SignalMutPointerPrivateKey extends ffi.Struct {
  external ffi.Pointer<SignalPrivateKey> raw;
}

/// Pair output for identitykeypair_deserialize
final class SignalPairOfMutPointerPublicKeyMutPointerPrivateKey extends ffi.Struct {
  external SignalMutPointerPublicKey first;
  external SignalMutPointerPrivateKey second;
}

// ===== FFI Function Signatures =====

/// Type definitions for FFI functions
typedef SignalFfiErrorPtr = ffi.Pointer<SignalFfiError>;

// Error handling
typedef signal_error_get_message_native = ffi.Pointer<ffi.Char> Function(
    SignalFfiErrorPtr);
typedef SignalErrorGetMessage = ffi.Pointer<ffi.Char> Function(
    SignalFfiErrorPtr);

typedef signal_error_get_type_native = ffi.Uint32 Function(SignalFfiErrorPtr);
typedef SignalErrorGetType = int Function(SignalFfiErrorPtr);

typedef signal_error_free_native = ffi.Void Function(SignalFfiErrorPtr);
typedef SignalErrorFree = void Function(SignalFfiErrorPtr);

typedef signal_free_string_native = ffi.Void Function(ffi.Pointer<ffi.Char>);
typedef SignalFreeString = void Function(ffi.Pointer<ffi.Char>);

typedef signal_free_buffer_native = ffi.Void Function(
    ffi.Pointer<ffi.Uint8>, ffi.Size);
typedef SignalFreeBuffer = void Function(ffi.Pointer<ffi.Uint8>, int);

// ProtocolAddress functions
typedef signal_address_new_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalProtocolAddress>>,
  ffi.Pointer<ffi.Char>,
  ffi.Uint32,
);
typedef SignalAddressNew = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalProtocolAddress>>,
  ffi.Pointer<ffi.Char>,
  int,
);

typedef signal_address_get_name_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<ffi.Char>>,
  ffi.Pointer<SignalProtocolAddress>,
);
typedef SignalAddressGetName = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<ffi.Char>>,
  ffi.Pointer<SignalProtocolAddress>,
);

typedef signal_address_get_device_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalProtocolAddress>,
);
typedef SignalAddressGetDeviceId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalProtocolAddress>,
);

typedef signal_address_destroy_native = ffi.Void Function(
    ffi.Pointer<SignalProtocolAddress>);
typedef SignalAddressDestroy = void Function(
    ffi.Pointer<SignalProtocolAddress>);

// PublicKey functions
typedef signal_publickey_deserialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<ffi.Uint8>,
  ffi.Size,
);
typedef SignalPublicKeyDeserialize = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<ffi.Uint8>,
  int,
);

typedef signal_publickey_serialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPublicKey>,
);
typedef SignalPublicKeySerialize = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPublicKey>,
);

typedef signal_publickey_verify_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Bool>,
  ffi.Pointer<SignalPublicKey>,
  SignalBorrowedBuffer,
  SignalBorrowedBuffer,
);
typedef SignalPublicKeyVerify = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Bool>,
  ffi.Pointer<SignalPublicKey>,
  SignalBorrowedBuffer,
  SignalBorrowedBuffer,
);

typedef signal_publickey_destroy_native = ffi.Void Function(
    ffi.Pointer<SignalPublicKey>);
typedef SignalPublicKeyDestroy = void Function(ffi.Pointer<SignalPublicKey>);

// PrivateKey functions
typedef signal_privatekey_generate_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
);
typedef SignalPrivateKeyGenerate = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
);

typedef signal_privatekey_deserialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
  ffi.Pointer<ffi.Uint8>,
  ffi.Size,
);
typedef SignalPrivateKeyDeserialize = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
  ffi.Pointer<ffi.Uint8>,
  int,
);

typedef signal_privatekey_serialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPrivateKey>,
);
typedef SignalPrivateKeySerialize = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPrivateKey>,
);

typedef signal_privatekey_get_public_key_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPrivateKey>,
);
typedef SignalPrivateKeyGetPublicKey = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPrivateKey>,
);

typedef signal_privatekey_sign_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPrivateKey>,
  ffi.Pointer<ffi.Uint8>,
  ffi.Size,
);
typedef SignalPrivateKeySign = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPrivateKey>,
  ffi.Pointer<ffi.Uint8>,
  int,
);

typedef signal_privatekey_agree_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPrivateKey>,
  ffi.Pointer<SignalPublicKey>,
);
typedef SignalPrivateKeyAgree = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPrivateKey>,
  ffi.Pointer<SignalPublicKey>,
);

typedef signal_privatekey_destroy_native = ffi.Void Function(
    ffi.Pointer<SignalPrivateKey>);
typedef SignalPrivateKeyDestroy = void Function(
    ffi.Pointer<SignalPrivateKey>);

// IdentityKeyPair functions
typedef signal_identitykeypair_serialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPublicKey>,
  ffi.Pointer<SignalPrivateKey>,
);
typedef SignalIdentityKeyPairSerialize = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPublicKey>,
  ffi.Pointer<SignalPrivateKey>,
);

typedef signal_identitykeypair_deserialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalPairOfMutPointerPublicKeyMutPointerPrivateKey>,
  SignalBorrowedBuffer,
);

typedef SignalIdentityKeyPairDeserialize = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalPairOfMutPointerPublicKeyMutPointerPrivateKey>,
  SignalBorrowedBuffer,
);

/// Main FFI bindings class
class SignalFfiBindings {
  final ffi.DynamicLibrary _dylib;

  SignalFfiBindings() : _dylib = LibSignalFfi.dylib {
    _loadFunctions();
  }

  // Error handling
  late final SignalErrorGetMessage errorGetMessage;
  late final SignalErrorGetType errorGetType;
  late final SignalErrorFree errorFree;
  late final SignalFreeString freeString;
  late final SignalFreeBuffer freeBuffer;

  // ProtocolAddress
  late final SignalAddressNew addressNew;
  late final SignalAddressGetName addressGetName;
  late final SignalAddressGetDeviceId addressGetDeviceId;
  late final SignalAddressDestroy addressDestroy;

  // PublicKey
  late final SignalPublicKeyDeserialize publicKeyDeserialize;
  late final SignalPublicKeySerialize publicKeySerialize;
  late final SignalPublicKeyVerify publicKeyVerify;
  late final SignalPublicKeyDestroy publicKeyDestroy;

  // PrivateKey
  late final SignalPrivateKeyGenerate privateKeyGenerate;
  late final SignalPrivateKeyDeserialize privateKeyDeserialize;
  late final SignalPrivateKeySerialize privateKeySerialize;
  late final SignalPrivateKeyGetPublicKey privateKeyGetPublicKey;
  late final SignalPrivateKeySign privateKeySign;
  late final SignalPrivateKeyAgree privateKeyAgree;
  late final SignalPrivateKeyDestroy privateKeyDestroy;

  // IdentityKeyPair
  late final SignalIdentityKeyPairSerialize identityKeyPairSerialize;
  late final SignalIdentityKeyPairDeserialize identityKeyPairDeserialize;

  void _loadFunctions() {
    // Error handling
    errorGetMessage = _dylib
        .lookup<ffi.NativeFunction<signal_error_get_message_native>>(
            'signal_error_get_message')
        .asFunction();
    errorGetType = _dylib
        .lookup<ffi.NativeFunction<signal_error_get_type_native>>(
            'signal_error_get_type')
        .asFunction();
    errorFree = _dylib
        .lookup<ffi.NativeFunction<signal_error_free_native>>(
            'signal_error_free')
        .asFunction();
    freeString = _dylib
        .lookup<ffi.NativeFunction<signal_free_string_native>>(
            'signal_free_string')
        .asFunction();
    freeBuffer = _dylib
        .lookup<ffi.NativeFunction<signal_free_buffer_native>>(
            'signal_free_buffer')
        .asFunction();

    // ProtocolAddress
    addressNew = _dylib
        .lookup<ffi.NativeFunction<signal_address_new_native>>(
            'signal_address_new')
        .asFunction();
    addressGetName = _dylib
        .lookup<ffi.NativeFunction<signal_address_get_name_native>>(
            'signal_address_get_name')
        .asFunction();
    addressGetDeviceId = _dylib
        .lookup<ffi.NativeFunction<signal_address_get_device_id_native>>(
            'signal_address_get_device_id')
        .asFunction();
    addressDestroy = _dylib
        .lookup<ffi.NativeFunction<signal_address_destroy_native>>(
            'signal_address_destroy')
        .asFunction();

    // PublicKey
    publicKeyDeserialize = _dylib
        .lookup<ffi.NativeFunction<signal_publickey_deserialize_native>>(
            'signal_publickey_deserialize')
        .asFunction();
    publicKeySerialize = _dylib
        .lookup<ffi.NativeFunction<signal_publickey_serialize_native>>(
            'signal_publickey_serialize')
        .asFunction();
    publicKeyVerify = _dylib
        .lookup<ffi.NativeFunction<signal_publickey_verify_native>>(
            'signal_publickey_verify')
        .asFunction();
    publicKeyDestroy = _dylib
        .lookup<ffi.NativeFunction<signal_publickey_destroy_native>>(
            'signal_publickey_destroy')
        .asFunction();

    // PrivateKey
    privateKeyGenerate = _dylib
        .lookup<ffi.NativeFunction<signal_privatekey_generate_native>>(
            'signal_privatekey_generate')
        .asFunction();
    privateKeyDeserialize = _dylib
        .lookup<ffi.NativeFunction<signal_privatekey_deserialize_native>>(
            'signal_privatekey_deserialize')
        .asFunction();
    privateKeySerialize = _dylib
        .lookup<ffi.NativeFunction<signal_privatekey_serialize_native>>(
            'signal_privatekey_serialize')
        .asFunction();
    privateKeyGetPublicKey = _dylib
        .lookup<ffi.NativeFunction<signal_privatekey_get_public_key_native>>(
            'signal_privatekey_get_public_key')
        .asFunction();
    privateKeySign = _dylib
        .lookup<ffi.NativeFunction<signal_privatekey_sign_native>>(
            'signal_privatekey_sign')
        .asFunction();
    privateKeyAgree = _dylib
        .lookup<ffi.NativeFunction<signal_privatekey_agree_native>>(
            'signal_privatekey_agree')
        .asFunction();
    privateKeyDestroy = _dylib
        .lookup<ffi.NativeFunction<signal_privatekey_destroy_native>>(
            'signal_privatekey_destroy')
        .asFunction();

    // IdentityKeyPair
    identityKeyPairSerialize = _dylib
        .lookup<ffi.NativeFunction<signal_identitykeypair_serialize_native>>(
            'signal_identitykeypair_serialize')
        .asFunction();
    identityKeyPairDeserialize = _dylib
        .lookup<
                ffi.NativeFunction<signal_identitykeypair_deserialize_native>>(
            'signal_identitykeypair_deserialize')
        .asFunction();
  }
}
