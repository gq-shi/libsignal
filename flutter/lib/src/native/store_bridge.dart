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
    storeStruct.ref.load_session = ffi.Pointer.fromFunction<DartSignalLoadSessionFunction>(
      _loadSessionCallback,
      -1, // Return error code on exception
    );
    storeStruct.ref.store_session = ffi.Pointer.fromFunction<DartSignalStoreSessionFunction>(
      _storeSessionCallback,
      -1,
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
    
    storeStruct.ref.get_identity_key_pair = ffi.Pointer.fromFunction<DartSignalGetIdentityKeyPairFunction>(
      _getIdentityKeyPairCallback,
      -1,
    );
    storeStruct.ref.get_local_registration_id = ffi.Pointer.fromFunction<DartSignalGetLocalRegistrationIdFunction>(
      _getLocalRegistrationIdCallback,
      -1,
    );
    storeStruct.ref.save_identity = ffi.Pointer.fromFunction<DartSignalSaveIdentityKeyFunction>(
      _saveIdentityCallback,
      -1,
    );
    storeStruct.ref.get_identity = ffi.Pointer.fromFunction<DartSignalGetIdentityKeyFunction>(
      _getIdentityCallback,
      -1,
    );
    storeStruct.ref.is_trusted_identity = ffi.Pointer.fromFunction<DartSignalIsTrustedIdentityFunction>(
      _isTrustedIdentityCallback,
      -1,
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
    
    storeStruct.ref.load_pre_key = ffi.Pointer.fromFunction<DartSignalLoadPreKeyFunction>(
      _loadPreKeyCallback,
      -1,
    );
    storeStruct.ref.store_pre_key = ffi.Pointer.fromFunction<DartSignalStorePreKeyFunction>(
      _storePreKeyCallback,
      -1,
    );
    storeStruct.ref.remove_pre_key = ffi.Pointer.fromFunction<DartSignalRemovePreKeyFunction>(
      _removePreKeyCallback,
      -1,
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
    
    storeStruct.ref.load_signed_pre_key = ffi.Pointer.fromFunction<DartSignalLoadSignedPreKeyFunction>(
      _loadSignedPreKeyCallback,
      -1,
    );
    storeStruct.ref.store_signed_pre_key = ffi.Pointer.fromFunction<DartSignalStoreSignedPreKeyFunction>(
      _storeSignedPreKeyCallback,
      -1,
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
      if (store == null) return -1;

      // TODO: Implement conversion from C pointer to ProtocolAddress
      // TODO: Call store.loadSession(address)
      // TODO: Convert SessionRecord to C pointer
      
      // For now, return no session found
      recordPtr.ref.raw = ffi.nullptr;
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _storeSessionCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerSessionRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<SessionStore>(storeCtx);
      if (store == null) return -1;

      // TODO: Implement conversions and call store.storeSession()
      
      return 0;
    } catch (e) {
      return -1;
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
      if (store == null) return -1;

      // TODO: Call store.getIdentityKeyPair()
      // TODO: Convert to C pointer
      
      return 0;
    } catch (e) {
      return -1;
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
      if (store == null) return -1;

      // TODO: Implement conversions and call store.saveIdentity()
      
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _getIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerPublicKey> keyPtr,
    SignalConstPointerProtocolAddress addressPtr,
  ) {
    try {
      final store = _StoreHolder.get<IdentityKeyStore>(storeCtx);
      if (store == null) return -1;

      // TODO: Implement conversions and call store.getIdentity()
      // If no identity found, set keyPtr.ref.raw = ffi.nullptr
      
      keyPtr.ref.raw = ffi.nullptr;
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _isTrustedIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerPublicKey identityKeyPtr,
    ffi.Int direction,
  ) {
    try {
      final store = _StoreHolder.get<IdentityKeyStore>(storeCtx);
      if (store == null) return -1;

      // TODO: Implement conversions and call store.isTrustedIdentity()
      
      return 1; // Return 1 for trusted, 0 for not trusted
    } catch (e) {
      return -1;
    }
  }

  // ============================================================================
  // PreKeyStore Callbacks
  // ============================================================================

  static int _loadPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerPreKeyRecord> recordPtr,
    ffi.Uint32 preKeyId,
  ) {
    try {
      final store = _StoreHolder.get<PreKeyStore>(storeCtx);
      if (store == null) return -1;

      // TODO: Call store.loadPreKey(preKeyId)
      // TODO: Convert to C pointer
      
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _storePreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Uint32 preKeyId,
    SignalConstPointerPreKeyRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<PreKeyStore>(storeCtx);
      if (store == null) return -1;

      // TODO: Implement conversions and call store.storePreKey()
      
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _removePreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Uint32 preKeyId,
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
    ffi.Uint32 signedPreKeyId,
  ) {
    try {
      final store = _StoreHolder.get<SignedPreKeyStore>(storeCtx);
      if (store == null) return -1;

      // TODO: Call store.loadSignedPreKey(signedPreKeyId)
      // TODO: Convert to C pointer
      
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _storeSignedPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Uint32 signedPreKeyId,
    SignalConstPointerSignedPreKeyRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<SignedPreKeyStore>(storeCtx);
      if (store == null) return -1;

      // TODO: Implement conversions and call store.storeSignedPreKey()
      
      return 0;
    } catch (e) {
      return -1;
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
