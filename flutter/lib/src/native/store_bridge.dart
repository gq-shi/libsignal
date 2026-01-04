// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import '../stores.dart';
import '../protocol_address.dart';
import '../session_record.dart';
import '../pre_key_record.dart';
import '../signed_pre_key_record.dart';
import '../kyber_pre_key_record.dart';
import '../identity_key.dart';
import '../error.dart';
import 'libsignal_ffi_bindings.dart';
import 'ffi_bridge.dart';

/// Bridge that converts Dart Store implementations to C callback structures.
/// 
/// This class manages the lifecycle of Store callbacks and ensures proper
/// memory management when passing Dart Store objects to native code.
class StoreBridge {
  StoreBridge._();

  // Error code to return from callbacks on exception
  static const int _errorCode = -1;

  /// Creates a SignalSessionStore struct from a Dart SessionStore.
  /// 
  /// The returned pointer must be freed after use by calling [freeSessionStore].
  static ffi.Pointer<SignalSessionStore> createSessionStore(
    SessionStore store,
  ) {
    final storeStruct = calloc<SignalSessionStore>();
    
    // Store the Dart object in a stable pointer
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    // Set callback function pointers
    storeStruct.ref.load_session = ffi.Pointer.fromFunction<SignalLoadSessionFunction>(
      _loadSessionCallback,
      _errorCode, // Return error code on exception
    );
    storeStruct.ref.store_session = ffi.Pointer.fromFunction<SignalStoreSessionFunction>(
      _storeSessionCallback,
      _errorCode,
    );
    
    return storeStruct;
  }

  /// Frees a SignalSessionStore struct created by [createSessionStore].
  static void freeSessionStore(ffi.Pointer<SignalSessionStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      calloc.free(store);
    }
  }

  /// Creates a SignalIdentityKeyStore struct from a Dart IdentityKeyStore.
  /// 
  /// The returned pointer must be freed after use by calling [freeIdentityKeyStore].
  static ffi.Pointer<SignalIdentityKeyStore> createIdentityKeyStore(
    IdentityKeyStore store,
  ) {
    final storeStruct = calloc<SignalIdentityKeyStore>();
    
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    storeStruct.ref.get_identity_key_pair = ffi.Pointer.fromFunction<SignalGetIdentityKeyPairFunction>(
      _getIdentityKeyPairCallback,
      _errorCode,
    );
    storeStruct.ref.get_local_registration_id = ffi.Pointer.fromFunction<SignalGetLocalRegistrationIdFunction>(
      _getLocalRegistrationIdCallback,
      _errorCode,
    );
    storeStruct.ref.save_identity = ffi.Pointer.fromFunction<SignalSaveIdentityKeyFunction>(
      _saveIdentityCallback,
      _errorCode,
    );
    storeStruct.ref.get_identity = ffi.Pointer.fromFunction<SignalGetIdentityKeyFunction>(
      _getIdentityCallback,
      _errorCode,
    );
    storeStruct.ref.is_trusted_identity = ffi.Pointer.fromFunction<SignalIsTrustedIdentityFunction>(
      _isTrustedIdentityCallback,
      _errorCode,
    );
    
    return storeStruct;
  }

  /// Frees a SignalIdentityKeyStore struct.
  static void freeIdentityKeyStore(ffi.Pointer<SignalIdentityKeyStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      calloc.free(store);
    }
  }

  /// Creates a SignalPreKeyStore struct from a Dart PreKeyStore.
  static ffi.Pointer<SignalPreKeyStore> createPreKeyStore(
    PreKeyStore store,
  ) {
    final storeStruct = calloc<SignalPreKeyStore>();
    
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    storeStruct.ref.load_pre_key = ffi.Pointer.fromFunction<SignalLoadPreKeyFunction>(
      _loadPreKeyCallback,
      _errorCode,
    );
    storeStruct.ref.store_pre_key = ffi.Pointer.fromFunction<SignalStorePreKeyFunction>(
      _storePreKeyCallback,
      _errorCode,
    );
    storeStruct.ref.remove_pre_key = ffi.Pointer.fromFunction<SignalRemovePreKeyFunction>(
      _removePreKeyCallback,
      _errorCode,
    );
    
    return storeStruct;
  }

  /// Frees a SignalPreKeyStore struct.
  static void freePreKeyStore(ffi.Pointer<SignalPreKeyStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      calloc.free(store);
    }
  }

  /// Creates a SignalSignedPreKeyStore struct from a Dart SignedPreKeyStore.
  static ffi.Pointer<SignalSignedPreKeyStore> createSignedPreKeyStore(
    SignedPreKeyStore store,
  ) {
    final storeStruct = calloc<SignalSignedPreKeyStore>();
    
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    storeStruct.ref.load_signed_pre_key = ffi.Pointer.fromFunction<SignalLoadSignedPreKeyFunction>(
      _loadSignedPreKeyCallback,
      _errorCode,
    );
    storeStruct.ref.store_signed_pre_key = ffi.Pointer.fromFunction<SignalStoreSignedPreKeyFunction>(
      _storeSignedPreKeyCallback,
      _errorCode,
    );
    
    return storeStruct;
  }

  /// Frees a SignalSignedPreKeyStore struct.
  static void freeSignedPreKeyStore(ffi.Pointer<SignalSignedPreKeyStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      calloc.free(store);
    }
  }

  /// Creates a SignalKyberPreKeyStore struct from a Dart KyberPreKeyStore.
  ///
  /// The returned pointer must be freed after use by calling [freeKyberPreKeyStore].
  static ffi.Pointer<SignalKyberPreKeyStore> createKyberPreKeyStore(
    KyberPreKeyStore store,
  ) {
    final storeStruct = calloc<SignalKyberPreKeyStore>();
    
    // Store the Dart object in a stable pointer
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    // Set callback function pointers
    storeStruct.ref.load_kyber_pre_key = ffi.Pointer.fromFunction<SignalLoadKyberPreKeyFunction>(
      _loadKyberPreKeyCallback,
      _errorCode,
    );
    storeStruct.ref.store_kyber_pre_key = ffi.Pointer.fromFunction<SignalStoreKyberPreKeyFunction>(
      _storeKyberPreKeyCallback,
      _errorCode,
    );
    storeStruct.ref.mark_kyber_pre_key_used = ffi.Pointer.fromFunction<SignalMarkKyberPreKeyUsedFunction>(
      _markKyberPreKeyUsedCallback,
      _errorCode,
    );
    
    return storeStruct;
  }

  /// Frees a SignalKyberPreKeyStore struct.
  static void freeKyberPreKeyStore(ffi.Pointer<SignalKyberPreKeyStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      calloc.free(store);
    }
  }

  // ============================================================================
  // SessionStore Callbacks
  // ============================================================================

  static int _loadSessionCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerSessionRecord> recordPtr,
    SignalConstPointerProtocolAddress addressPtr,
  ) {
    try {
      final store = _StoreHolder.get<SessionStore>(storeCtx);
      if (store == null) return _errorCode;

      // Convert address
      final address = ProtocolAddress.fromFfiPointer(addressPtr.raw);
      
      // Load session from Dart store
      final session = store.loadSession(address);
      
      if (session == null) {
        // No session found - return nullptr
        recordPtr.ref.raw = ffi.nullptr;
        return 0;
      }
      
      // Clone the session record for C code to use
      final wrapper = calloc<SignalConstPointerSessionRecord>();
      wrapper.ref.raw = session.nativeHandle;
      
      final error = Ffi.instance.signal_session_record_clone(
        recordPtr,
        wrapper.ref,
      );
      
      calloc.free(wrapper);
      
      if (error != ffi.nullptr) {
        return _errorCode;
      }
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _storeSessionCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerSessionRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<SessionStore>(storeCtx);
      if (store == null) return _errorCode;

      // Convert address
      final address = ProtocolAddress.fromFfiPointer(addressPtr.raw);
      
      // Clone the session record for Dart to own
      final clonedRecordPtr = calloc<SignalMutPointerSessionRecord>();
      final error = Ffi.instance.signal_session_record_clone(
        clonedRecordPtr,
        recordPtr,
      );
      
      if (error != ffi.nullptr) {
        calloc.free(clonedRecordPtr);
        return _errorCode;
      }
      
      // Create SessionRecord from cloned pointer
      final record = SessionRecord.fromFfiPointer(clonedRecordPtr.ref.raw);
      calloc.free(clonedRecordPtr);
      
      // Store in Dart store
      store.storeSession(record, address);
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  // ============================================================================
  // IdentityKeyStore Callbacks
  // ============================================================================

  static int _getIdentityKeyPairCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerPrivateKey> keyPtr,
  ) {
    try {
      final store = _StoreHolder.get<IdentityKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      final keyPair = store.getIdentityKeyPair();
      
      // Clone the private key for C code to use
      final privateKeyWrapper = calloc<SignalConstPointerPrivateKey>();
      privateKeyWrapper.ref.raw = keyPair.privateKey.nativeHandle;
      
      final error = Ffi.instance.signal_privatekey_clone(
        keyPtr,
        privateKeyWrapper.ref,
      );
      
      calloc.free(privateKeyWrapper);
      
      if (error != ffi.nullptr) {
        return _errorCode;
      }
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _getLocalRegistrationIdCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<ffi.Uint32> idPtr,
  ) {
    try {
      final store = _StoreHolder.get<IdentityKeyStore>(storeCtx);
      if (store == null) return -1;

      final id = store.getLocalRegistrationId();
      idPtr.value = id;
      
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _saveIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerPublicKey identityKeyPtr,
  ) {
    try {
      final store = _StoreHolder.get<IdentityKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      // Convert address
      final address = ProtocolAddress.fromFfiPointer(addressPtr.raw);
      
      // Convert identity key - clone it first for safety
      final clonedKeyPtr = calloc<SignalMutPointerPublicKey>();
      final cloneError = Ffi.instance.signal_publickey_clone(
        clonedKeyPtr,
        identityKeyPtr,
      );
      if (cloneError != ffi.nullptr) {
        calloc.free(clonedKeyPtr);
        return _errorCode;
      }
      final publicKey = PublicKey.fromPointer(clonedKeyPtr.ref.raw);
      calloc.free(clonedKeyPtr);
      
      final identityKey = IdentityKey(publicKey);
      
      // Save identity synchronously
      store.saveIdentity(address, identityKey);
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _getIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerPublicKey> keyPtr,
    SignalConstPointerProtocolAddress addressPtr,
  ) {
    try {
      final store = _StoreHolder.get<IdentityKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      // Convert address
      final address = ProtocolAddress.fromFfiPointer(addressPtr.raw);
      
      // Get identity key synchronously
      final identityKey = store.getIdentity(address);
      
      if (identityKey == null) {
        keyPtr.ref.raw = ffi.nullptr;
        return 0;
      }
      
      // Clone the identity key for C code
      final clonedKeyPtr = calloc<SignalMutPointerPublicKey>();
      final wrapper = calloc<SignalConstPointerPublicKey>();
      wrapper.ref.raw = identityKey.publicKey.pointer;
      
      final cloneError = Ffi.instance.signal_publickey_clone(
        clonedKeyPtr,
        wrapper.ref,
      );
      calloc.free(wrapper);
      
      if (cloneError != ffi.nullptr) {
        calloc.free(clonedKeyPtr);
        return _errorCode;
      }
      
      keyPtr.ref.raw = clonedKeyPtr.ref.raw;
      calloc.free(clonedKeyPtr);
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _isTrustedIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerPublicKey identityKeyPtr,
    int direction,
  ) {
    try {
      final store = _StoreHolder.get<IdentityKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      // Convert address
      final address = ProtocolAddress.fromFfiPointer(addressPtr.raw);
      
      // Convert identity key
      final clonedKeyPtr = calloc<SignalMutPointerPublicKey>();
      final cloneError = Ffi.instance.signal_publickey_clone(
        clonedKeyPtr,
        identityKeyPtr,
      );
      if (cloneError != ffi.nullptr) {
        calloc.free(clonedKeyPtr);
        return _errorCode;
      }
      final publicKey = PublicKey.fromPointer(clonedKeyPtr.ref.raw);
      calloc.free(clonedKeyPtr);
      
      final identityKey = IdentityKey(publicKey);
      
      // Convert direction (0 = sending, 1 = receiving)
      final dir = direction == 0 ? Direction.sending : Direction.receiving;
      
      // Check if trusted
      final isTrusted = store.isTrustedIdentity(identityKey, address, dir);
      
      return isTrusted ? 1 : 0; // Return 1 for trusted, 0 for not trusted
    } catch (e) {
      return _errorCode;
    }
  }

  // ============================================================================
  // PreKeyStore Callbacks
  // ============================================================================

  static int _loadPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerPreKeyRecord> recordPtr,
    int preKeyId,
  ) {
    try {
      final store = _StoreHolder.get<PreKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      final record = store.loadPreKey(preKeyId);
      
      // Clone the record for C code to use
      final wrapper = calloc<SignalConstPointerPreKeyRecord>();
      wrapper.ref.raw = record.nativeHandle;
      
      final error = Ffi.instance.signal_pre_key_record_clone(
        recordPtr,
        wrapper.ref,
      );
      
      calloc.free(wrapper);
      
      if (error != ffi.nullptr) {
        return _errorCode;
      }
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _storePreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int preKeyId,
    SignalConstPointerPreKeyRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<PreKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      // Clone the record for Dart to own
      final clonedPtr = calloc<SignalMutPointerPreKeyRecord>();
      final error = Ffi.instance.signal_pre_key_record_clone(
        clonedPtr,
        recordPtr,
      );
      
      if (error != ffi.nullptr) {
        calloc.free(clonedPtr);
        return _errorCode;
      }
      
      final record = PreKeyRecord.fromFfiPointer(clonedPtr.ref.raw);
      calloc.free(clonedPtr);
      
      store.storePreKey(record, preKeyId);
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _removePreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int preKeyId,
  ) {
    try {
      final store = _StoreHolder.get<PreKeyStore>(storeCtx);
      if (store == null) return -1;

      store.removePreKey(preKeyId);
      
      return 0;
    } catch (e) {
      return -1;
    }
  }

  // ============================================================================
  // SignedPreKeyStore Callbacks
  // ============================================================================

  static int _loadSignedPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerSignedPreKeyRecord> recordPtr,
    int signedPreKeyId,
  ) {
    try {
      final store = _StoreHolder.get<SignedPreKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      final record = store.loadSignedPreKey(signedPreKeyId);
      
      // Clone the record for C code to use
      final wrapper = calloc<SignalConstPointerSignedPreKeyRecord>();
      wrapper.ref.raw = record.nativeHandle;
      
      final error = Ffi.instance.signal_signed_pre_key_record_clone(
        recordPtr,
        wrapper.ref,
      );
      
      calloc.free(wrapper);
      
      if (error != ffi.nullptr) {
        return _errorCode;
      }
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _storeSignedPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int signedPreKeyId,
    SignalConstPointerSignedPreKeyRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<SignedPreKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      // Clone the record for Dart to own
      final clonedPtr = calloc<SignalMutPointerSignedPreKeyRecord>();
      final error = Ffi.instance.signal_signed_pre_key_record_clone(
        clonedPtr,
        recordPtr,
      );
      
      if (error != ffi.nullptr) {
        calloc.free(clonedPtr);
        return _errorCode;
      }
      
      final record = SignedPreKeyRecord.fromFfiPointer(clonedPtr.ref.raw);
      calloc.free(clonedPtr);
      
      store.storeSignedPreKey(record, signedPreKeyId);
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  // ============================================================================
  // KyberPreKeyStore Callbacks
  // ============================================================================

  static int _loadKyberPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerKyberPreKeyRecord> recordPtr,
    int kyberPreKeyId,
  ) {
    try {
      final store = _StoreHolder.get<KyberPreKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      final record = store.loadKyberPreKey(kyberPreKeyId);
      
      // Clone the record for C code to use
      final wrapper = calloc<SignalConstPointerKyberPreKeyRecord>();
      wrapper.ref.raw = record.nativeHandle;
      
      final error = Ffi.instance.signal_kyber_pre_key_record_clone(
        recordPtr,
        wrapper.ref,
      );
      
      calloc.free(wrapper);
      
      if (error != ffi.nullptr) {
        return _errorCode;
      }
      
      return 0;
    } catch (e) {
      return _errorCode;
    }
  }

  static int _storeKyberPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int kyberPreKeyId,
    SignalConstPointerKyberPreKeyRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<KyberPreKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      // Clone the record to store it
      final clonedPtr = calloc<SignalMutPointerKyberPreKeyRecord>();
      try {
        final error = Ffi.instance.signal_kyber_pre_key_record_clone(
          clonedPtr,
          recordPtr,
        );
        checkError(error);
        
        final record = KyberPreKeyRecord.fromPointer(clonedPtr.ref.raw);
        store.storeKyberPreKey(record, kyberPreKeyId);
        
        return 0; // Success
      } finally {
        calloc.free(clonedPtr);
      }
    } catch (e) {
      return _errorCode;
    }
  }

  static int _markKyberPreKeyUsedCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int kyberPreKeyId,
    int signedPreKeyId,
    SignalConstPointerPublicKey baseKeyPtr,
  ) {
    try {
      final store = _StoreHolder.get<KyberPreKeyStore>(storeCtx);
      if (store == null) return _errorCode;

      store.markKyberPreKeyUsed(kyberPreKeyId);
      
      return 0; // Success
    } catch (e) {
      return _errorCode;
    }
  }
}

// ============================================================================
// Store Holder - Manages Dart object lifetimes for C callbacks
// ============================================================================

/// Helper class to keep Dart Store objects alive and accessible from C callbacks.
class _StoreHolder {
  static int _nextId = 1;
  static final Map<int, Object> _stores = {};

  /// Registers a Dart store and returns a stable pointer (as int) to use as ctx.
  static ffi.Pointer<ffi.Void> register(Object store) {
    final id = _nextId++;
    _stores[id] = store;
    return ffi.Pointer<ffi.Void>.fromAddress(id);
  }

  /// Retrieves a store by its context pointer.
  static T? get<T>(ffi.Pointer<ffi.Void> ctx) {
    final id = ctx.address;
    final store = _stores[id];
    return store is T ? store : null;
  }

  /// Unregisters a store, allowing it to be garbage collected.
  static void unregister(ffi.Pointer<ffi.Void> ctx) {
    final id = ctx.address;
    _stores.remove(id);
  }
}
