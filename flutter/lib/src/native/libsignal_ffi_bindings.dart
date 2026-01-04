import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'libsignal_ffi.dart';

// ===== Opaque Types =====
final class SignalProtocolAddress extends ffi.Opaque {}

final class SignalPublicKey extends ffi.Opaque {}

final class SignalPrivateKey extends ffi.Opaque {}

final class SignalFfiError extends ffi.Opaque {}

final class SignalMessageOpaque extends ffi.Opaque {}

final class SignalPreKeySignalMessageOpaque extends ffi.Opaque {}

final class SignalSessionRecord extends ffi.Opaque {}

final class SignalSenderKeyRecord extends ffi.Opaque {}

final class SignalIdentityKeyPair extends ffi.Opaque {}

final class SignalPreKeyRecord extends ffi.Opaque {}

final class SignalSignedPreKeyRecord extends ffi.Opaque {}

final class SignalKyberPreKeyRecord extends ffi.Opaque {}

final class SignalPreKeyBundle extends ffi.Opaque {}

final class SignalKyberPublicKey extends ffi.Opaque {}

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

// SessionRecord functions
typedef signal_session_record_deserialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalSessionRecord>>,
  SignalBorrowedBuffer,
);
typedef SessionRecordDeserialize = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalSessionRecord>>,
  SignalBorrowedBuffer,
);

typedef signal_session_record_serialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalSessionRecord>,
);
typedef SessionRecordSerialize = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalSessionRecord>,
);

typedef signal_session_record_has_usable_sender_chain_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Bool>,
  ffi.Pointer<SignalSessionRecord>,
  ffi.Uint64,
);
typedef SessionRecordHasUsableSenderChain = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Bool>,
  ffi.Pointer<SignalSessionRecord>,
  int,
);

typedef signal_session_record_archive_current_state_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalSessionRecord>,
);
typedef SessionRecordArchiveCurrentState = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalSessionRecord>,
);

typedef signal_session_record_get_remote_registration_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalSessionRecord>,
);
typedef SessionRecordGetRemoteRegistrationId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalSessionRecord>,
);

typedef signal_session_record_current_ratchet_key_matches_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Bool>,
  ffi.Pointer<SignalSessionRecord>,
  ffi.Pointer<SignalPublicKey>,
);
typedef SessionRecordCurrentRatchetKeyMatches = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Bool>,
  ffi.Pointer<SignalSessionRecord>,
  ffi.Pointer<SignalPublicKey>,
);

typedef signal_session_record_destroy_native = ffi.Void Function(
  ffi.Pointer<SignalSessionRecord>,
);
typedef SessionRecordDestroy = void Function(
  ffi.Pointer<SignalSessionRecord>,
);

// PreKeyRecord functions
typedef signal_pre_key_record_new_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPreKeyRecord>>,
  ffi.Uint32,
  ffi.Pointer<SignalPublicKey>,
  ffi.Pointer<SignalPrivateKey>,
);
typedef PreKeyRecordNew = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPreKeyRecord>>,
  int,
  ffi.Pointer<SignalPublicKey>,
  ffi.Pointer<SignalPrivateKey>,
);

typedef signal_pre_key_record_deserialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPreKeyRecord>>,
  SignalBorrowedBuffer,
);
typedef PreKeyRecordDeserialize = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPreKeyRecord>>,
  SignalBorrowedBuffer,
);

typedef signal_pre_key_record_serialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPreKeyRecord>,
);
typedef PreKeyRecordSerialize = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPreKeyRecord>,
);

typedef signal_pre_key_record_get_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyRecord>,
);
typedef PreKeyRecordGetId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyRecord>,
);

typedef signal_pre_key_record_get_public_key_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyRecord>,
);
typedef PreKeyRecordGetPublicKey = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyRecord>,
);

typedef signal_pre_key_record_get_private_key_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
  ffi.Pointer<SignalPreKeyRecord>,
);
typedef PreKeyRecordGetPrivateKey = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
  ffi.Pointer<SignalPreKeyRecord>,
);

typedef signal_pre_key_record_destroy_native = ffi.Void Function(
  ffi.Pointer<SignalPreKeyRecord>,
);
typedef PreKeyRecordDestroy = void Function(
  ffi.Pointer<SignalPreKeyRecord>,
);

// SignedPreKeyRecord functions
typedef signal_signed_pre_key_record_new_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalSignedPreKeyRecord>>,
  ffi.Uint32,
  ffi.Uint64,
  ffi.Pointer<SignalPublicKey>,
  ffi.Pointer<SignalPrivateKey>,
  SignalBorrowedBuffer,
);
typedef SignedPreKeyRecordNew = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalSignedPreKeyRecord>>,
  int,
  int,
  ffi.Pointer<SignalPublicKey>,
  ffi.Pointer<SignalPrivateKey>,
  SignalBorrowedBuffer,
);

typedef signal_signed_pre_key_record_deserialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalSignedPreKeyRecord>>,
  SignalBorrowedBuffer,
);
typedef SignedPreKeyRecordDeserialize = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalSignedPreKeyRecord>>,
  SignalBorrowedBuffer,
);

typedef signal_signed_pre_key_record_serialize_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);
typedef SignedPreKeyRecordSerialize = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);

typedef signal_signed_pre_key_record_get_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);
typedef SignedPreKeyRecordGetId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);

typedef signal_signed_pre_key_record_get_timestamp_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint64>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);
typedef SignedPreKeyRecordGetTimestamp = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint64>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);

typedef signal_signed_pre_key_record_get_public_key_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);
typedef SignedPreKeyRecordGetPublicKey = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);

typedef signal_signed_pre_key_record_get_private_key_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);
typedef SignedPreKeyRecordGetPrivateKey = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPrivateKey>>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);

typedef signal_signed_pre_key_record_get_signature_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);
typedef SignedPreKeyRecordGetSignature = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalSignedPreKeyRecord>,
);

typedef signal_signed_pre_key_record_destroy_native = ffi.Void Function(
  ffi.Pointer<SignalSignedPreKeyRecord>,
);
typedef SignedPreKeyRecordDestroy = void Function(
  ffi.Pointer<SignalSignedPreKeyRecord>,
);

// PreKeyBundle functions
typedef signal_pre_key_bundle_new_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPreKeyBundle>>,
  ffi.Uint32,
  ffi.Uint32,
  ffi.Uint32,
  ffi.Pointer<SignalPublicKey>,
  ffi.Uint32,
  ffi.Pointer<SignalPublicKey>,
  SignalBorrowedBuffer,
  ffi.Pointer<SignalPublicKey>,
  ffi.Uint32,
  ffi.Pointer<SignalKyberPublicKey>,
  SignalBorrowedBuffer,
);
typedef PreKeyBundleNew = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPreKeyBundle>>,
  int,
  int,
  int,
  ffi.Pointer<SignalPublicKey>,
  int,
  ffi.Pointer<SignalPublicKey>,
  SignalBorrowedBuffer,
  ffi.Pointer<SignalPublicKey>,
  int,
  ffi.Pointer<SignalKyberPublicKey>,
  SignalBorrowedBuffer,
);

typedef signal_pre_key_bundle_get_registration_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetRegistrationId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_get_device_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetDeviceId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_get_pre_key_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetPreKeyId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_get_pre_key_public_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetPreKeyPublic = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_get_signed_pre_key_id_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetSignedPreKeyId = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Uint32>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_get_signed_pre_key_public_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetSignedPreKeyPublic = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_get_signed_pre_key_signature_native = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetSignedPreKeySignature = SignalFfiErrorPtr Function(
  ffi.Pointer<SignalOwnedBuffer>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_get_identity_key_native = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleGetIdentityKey = SignalFfiErrorPtr Function(
  ffi.Pointer<ffi.Pointer<SignalPublicKey>>,
  ffi.Pointer<SignalPreKeyBundle>,
);

typedef signal_pre_key_bundle_destroy_native = ffi.Void Function(
  ffi.Pointer<SignalPreKeyBundle>,
);
typedef PreKeyBundleDestroy = void Function(
  ffi.Pointer<SignalPreKeyBundle>,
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

  // SessionRecord
  late final SessionRecordDeserialize sessionRecordDeserialize;
  late final SessionRecordSerialize sessionRecordSerialize;
  late final SessionRecordHasUsableSenderChain sessionRecordHasUsableSenderChain;
  late final SessionRecordArchiveCurrentState sessionRecordArchiveCurrentState;
  late final SessionRecordGetRemoteRegistrationId sessionRecordGetRemoteRegistrationId;
  late final SessionRecordCurrentRatchetKeyMatches sessionRecordCurrentRatchetKeyMatches;
  late final SessionRecordDestroy sessionRecordDestroy;

  // PreKeyRecord
  late final PreKeyRecordNew preKeyRecordNew;
  late final PreKeyRecordDeserialize preKeyRecordDeserialize;
  late final PreKeyRecordSerialize preKeyRecordSerialize;
  late final PreKeyRecordGetId preKeyRecordGetId;
  late final PreKeyRecordGetPublicKey preKeyRecordGetPublicKey;
  late final PreKeyRecordGetPrivateKey preKeyRecordGetPrivateKey;
  late final PreKeyRecordDestroy preKeyRecordDestroy;

  // SignedPreKeyRecord
  late final SignedPreKeyRecordNew signedPreKeyRecordNew;
  late final SignedPreKeyRecordDeserialize signedPreKeyRecordDeserialize;
  late final SignedPreKeyRecordSerialize signedPreKeyRecordSerialize;
  late final SignedPreKeyRecordGetId signedPreKeyRecordGetId;
  late final SignedPreKeyRecordGetTimestamp signedPreKeyRecordGetTimestamp;
  late final SignedPreKeyRecordGetPublicKey signedPreKeyRecordGetPublicKey;
  late final SignedPreKeyRecordGetPrivateKey signedPreKeyRecordGetPrivateKey;
  late final SignedPreKeyRecordGetSignature signedPreKeyRecordGetSignature;
  late final SignedPreKeyRecordDestroy signedPreKeyRecordDestroy;

  // PreKeyBundle
  late final PreKeyBundleNew preKeyBundleNew;
  late final PreKeyBundleGetRegistrationId preKeyBundleGetRegistrationId;
  late final PreKeyBundleGetDeviceId preKeyBundleGetDeviceId;
  late final PreKeyBundleGetPreKeyId preKeyBundleGetPreKeyId;
  late final PreKeyBundleGetPreKeyPublic preKeyBundleGetPreKeyPublic;
  late final PreKeyBundleGetSignedPreKeyId preKeyBundleGetSignedPreKeyId;
  late final PreKeyBundleGetSignedPreKeyPublic preKeyBundleGetSignedPreKeyPublic;
  late final PreKeyBundleGetSignedPreKeySignature preKeyBundleGetSignedPreKeySignature;
  late final PreKeyBundleGetIdentityKey preKeyBundleGetIdentityKey;
  late final PreKeyBundleDestroy preKeyBundleDestroy;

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

    // SessionRecord
    sessionRecordDeserialize = _dylib
        .lookup<ffi.NativeFunction<signal_session_record_deserialize_native>>(
            'signal_session_record_deserialize')
        .asFunction();
    sessionRecordSerialize = _dylib
        .lookup<ffi.NativeFunction<signal_session_record_serialize_native>>(
            'signal_session_record_serialize')
        .asFunction();
    sessionRecordHasUsableSenderChain = _dylib
        .lookup<ffi.NativeFunction<signal_session_record_has_usable_sender_chain_native>>(
            'signal_session_record_has_usable_sender_chain')
        .asFunction();
    sessionRecordArchiveCurrentState = _dylib
        .lookup<ffi.NativeFunction<signal_session_record_archive_current_state_native>>(
            'signal_session_record_archive_current_state')
        .asFunction();
    sessionRecordGetRemoteRegistrationId = _dylib
        .lookup<ffi.NativeFunction<signal_session_record_get_remote_registration_id_native>>(
            'signal_session_record_get_remote_registration_id')
        .asFunction();
    sessionRecordCurrentRatchetKeyMatches = _dylib
        .lookup<ffi.NativeFunction<signal_session_record_current_ratchet_key_matches_native>>(
            'signal_session_record_current_ratchet_key_matches')
        .asFunction();
    sessionRecordDestroy = _dylib
        .lookup<ffi.NativeFunction<signal_session_record_destroy_native>>(
            'signal_session_record_destroy')
        .asFunction();

    // PreKeyRecord
    preKeyRecordNew = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_record_new_native>>(
            'signal_pre_key_record_new')
        .asFunction();
    preKeyRecordDeserialize = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_record_deserialize_native>>(
            'signal_pre_key_record_deserialize')
        .asFunction();
    preKeyRecordSerialize = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_record_serialize_native>>(
            'signal_pre_key_record_serialize')
        .asFunction();
    preKeyRecordGetId = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_record_get_id_native>>(
            'signal_pre_key_record_get_id')
        .asFunction();
    preKeyRecordGetPublicKey = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_record_get_public_key_native>>(
            'signal_pre_key_record_get_public_key')
        .asFunction();
    preKeyRecordGetPrivateKey = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_record_get_private_key_native>>(
            'signal_pre_key_record_get_private_key')
        .asFunction();
    preKeyRecordDestroy = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_record_destroy_native>>(
            'signal_pre_key_record_destroy')
        .asFunction();

    // SignedPreKeyRecord
    signedPreKeyRecordNew = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_new_native>>(
            'signal_signed_pre_key_record_new')
        .asFunction();
    signedPreKeyRecordDeserialize = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_deserialize_native>>(
            'signal_signed_pre_key_record_deserialize')
        .asFunction();
    signedPreKeyRecordSerialize = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_serialize_native>>(
            'signal_signed_pre_key_record_serialize')
        .asFunction();
    signedPreKeyRecordGetId = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_get_id_native>>(
            'signal_signed_pre_key_record_get_id')
        .asFunction();
    signedPreKeyRecordGetTimestamp = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_get_timestamp_native>>(
            'signal_signed_pre_key_record_get_timestamp')
        .asFunction();
    signedPreKeyRecordGetPublicKey = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_get_public_key_native>>(
            'signal_signed_pre_key_record_get_public_key')
        .asFunction();
    signedPreKeyRecordGetPrivateKey = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_get_private_key_native>>(
            'signal_signed_pre_key_record_get_private_key')
        .asFunction();
    signedPreKeyRecordGetSignature = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_get_signature_native>>(
            'signal_signed_pre_key_record_get_signature')
        .asFunction();
    signedPreKeyRecordDestroy = _dylib
        .lookup<ffi.NativeFunction<signal_signed_pre_key_record_destroy_native>>(
            'signal_signed_pre_key_record_destroy')
        .asFunction();

    // PreKeyBundle
    preKeyBundleNew = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_new_native>>(
            'signal_pre_key_bundle_new')
        .asFunction();
    preKeyBundleGetRegistrationId = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_registration_id_native>>(
            'signal_pre_key_bundle_get_registration_id')
        .asFunction();
    preKeyBundleGetDeviceId = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_device_id_native>>(
            'signal_pre_key_bundle_get_device_id')
        .asFunction();
    preKeyBundleGetPreKeyId = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_pre_key_id_native>>(
            'signal_pre_key_bundle_get_pre_key_id')
        .asFunction();
    preKeyBundleGetPreKeyPublic = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_pre_key_public_native>>(
            'signal_pre_key_bundle_get_pre_key_public')
        .asFunction();
    preKeyBundleGetSignedPreKeyId = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_signed_pre_key_id_native>>(
            'signal_pre_key_bundle_get_signed_pre_key_id')
        .asFunction();
    preKeyBundleGetSignedPreKeyPublic = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_signed_pre_key_public_native>>(
            'signal_pre_key_bundle_get_signed_pre_key_public')
        .asFunction();
    preKeyBundleGetSignedPreKeySignature = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_signed_pre_key_signature_native>>(
            'signal_pre_key_bundle_get_signed_pre_key_signature')
        .asFunction();
    preKeyBundleGetIdentityKey = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_get_identity_key_native>>(
            'signal_pre_key_bundle_get_identity_key')
        .asFunction();
    preKeyBundleDestroy = _dylib
        .lookup<ffi.NativeFunction<signal_pre_key_bundle_destroy_native>>(
            'signal_pre_key_bundle_destroy')
        .asFunction();
  }
}
