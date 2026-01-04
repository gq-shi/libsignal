// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:async';
import 'dart:ffi' as ffi;
import 'dart:typed_data';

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
    final storeStruct = ffi.calloc<SignalSessionStore>();
    
    // Store the Dart object in a stable pointer
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    // Set callback function pointers
    storeStruct.ref.load_session = ffi.Pointer.fromFunction(
      _loadSessionCallback,
      0, // Return 0 on error (will be caught by Rust)
    );
    storeStruct.ref.store_session = ffi.Pointer.fromFunction(
      _storeSessionCallback,
      0,
    );
    
    return storeStruct;
  }

  /// Frees a SignalSessionStore struct created by [createSessionStore].
  static void freeSessionStore(ffi.Pointer<SignalSessionStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      ffi.calloc.free(store);
    }
  }

  /// Creates a SignalIdentityKeyStore struct from a Dart IdentityKeyStore.
  /// 
  /// The returned pointer must be freed after use by calling [freeIdentityKeyStore].
  static ffi.Pointer<SignalIdentityKeyStore> createIdentityKeyStore(
    IdentityKeyStore store,
  ) {
    final storeStruct = ffi.calloc<SignalIdentityKeyStore>();
    
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    storeStruct.ref.get_identity_key_pair = ffi.Pointer.fromFunction(
      _getIdentityKeyPairCallback,
      0,
    );
    storeStruct.ref.get_local_registration_id = ffi.Pointer.fromFunction(
      _getLocalRegistrationIdCallback,
      0,
    );
    storeStruct.ref.save_identity = ffi.Pointer.fromFunction(
      _saveIdentityCallback,
      0,
    );
    storeStruct.ref.get_identity = ffi.Pointer.fromFunction(
      _getIdentityCallback,
      0,
    );
    storeStruct.ref.is_trusted_identity = ffi.Pointer.fromFunction(
      _isTrustedIdentityCallback,
      0,
    );
    
    return storeStruct;
  }

  /// Frees a SignalIdentityKeyStore struct.
  static void freeIdentityKeyStore(ffi.Pointer<SignalIdentityKeyStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      ffi.calloc.free(store);
    }
  }

  /// Creates a SignalPreKeyStore struct from a Dart PreKeyStore.
  static ffi.Pointer<SignalPreKeyStore> createPreKeyStore(PreKeyStore store) {
    final storeStruct = ffi.calloc<SignalPreKeyStore>();
    
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    storeStruct.ref.load_pre_key = ffi.Pointer.fromFunction(
      _loadPreKeyCallback,
      0,
    );
    storeStruct.ref.store_pre_key = ffi.Pointer.fromFunction(
      _storePreKeyCallback,
      0,
    );
    storeStruct.ref.remove_pre_key = ffi.Pointer.fromFunction(
      _removePreKeyCallback,
      0,
    );
    
    return storeStruct;
  }

  /// Frees a SignalPreKeyStore struct.
  static void freePreKeyStore(ffi.Pointer<SignalPreKeyStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      ffi.calloc.free(store);
    }
  }

  /// Creates a SignalSignedPreKeyStore struct from a Dart SignedPreKeyStore.
  static ffi.Pointer<SignalSignedPreKeyStore> createSignedPreKeyStore(
    SignedPreKeyStore store,
  ) {
    final storeStruct = ffi.calloc<SignalSignedPreKeyStore>();
    
    final stablePtr = _StoreHolder.register(store);
    storeStruct.ref.ctx = stablePtr;
    
    storeStruct.ref.load_signed_pre_key = ffi.Pointer.fromFunction(
      _loadSignedPreKeyCallback,
      0,
    );
    storeStruct.ref.store_signed_pre_key = ffi.Pointer.fromFunction(
      _storeSignedPreKeyCallback,
      0,
    );
    
    return storeStruct;
  }

  /// Frees a SignalSignedPreKeyStore struct.
  static void freeSignedPreKeyStore(ffi.Pointer<SignalSignedPreKeyStore> store) {
    if (store != ffi.nullptr) {
      _StoreHolder.unregister(store.ref.ctx);
      ffi.calloc.free(store);
    }
  }

  // ============================================================================
  // SessionStore Callbacks
  // ============================================================================

  /// C callback for loading a session.
  static int _loadSessionCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerSessionRecord> recordPtr,
    SignalConstPointerProtocolAddress addressPtr,
  ) {
    try {
      final store = _StoreHolder.get<SessionStore>(storeCtx);
      if (store == null) return -1;

      // Convert C address to Dart
      final address = _addressFromPointer(addressPtr);
      
      // Call Dart async method synchronously (this is a limitation)
      // We need to use Zone to run async code synchronously
      SessionRecord? record;
      var completed = false;
      var error;
      
      runZonedGuarded(() async {
        try {
          record = await store.loadSession(address);
          completed = true;
        } catch (e) {
          error = e;
          completed = true;
        }
      }, (e, st) {
        error = e;
        completed = true;
      });
      
      // Spin wait for completion (not ideal but necessary for C callbacks)
      while (!completed) {
        // In practice, for in-memory stores this will complete immediately
      }
      
      if (error != null) {
        return -1;
      }
      
      if (record == null) {
        // No session found - return null pointer
        recordPtr.ref.raw = ffi.nullptr;
        return 0;
      }
      
      // Allocate and return session record pointer
      final nativeRecord = ffi.calloc<SignalSessionRecord>();
      // Copy the session record data
      // TODO: This needs proper implementation based on SessionRecord internals
      recordPtr.ref.raw = nativeRecord;
      
      return 0; // Success
    } catch (e) {
      return -1; // Error
    }
  }

  /// C callback for storing a session.
  static int _storeSessionCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerSessionRecord recordPtr,
  ) {
    try {
      final store = _StoreHolder.get<SessionStore>(storeCtx);
      if (store == null) return -1;

      final address = _addressFromPointer(addressPtr);
      // TODO: Convert recordPtr to SessionRecord
      // final record = _sessionRecordFromPointer(recordPtr);
      
      // Call async method
      var completed = false;
      var error;
      
      runZonedGuarded(() async {
        try {
          // await store.storeSession(address, record);
          completed = true;
        } catch (e) {
          error = e;
          completed = true;
        }
      }, (e, st) {
        error = e;
        completed = true;
      });
      
      while (!completed) {}
      
      return error != null ? -1 : 0;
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

      IdentityKeyPair? keyPair;
      var completed = false;
      var error;
      
      runZonedGuarded(() async {
        try {
          keyPair = await store.getIdentityKeyPair();
          completed = true;
        } catch (e) {
          error = e;
          completed = true;
        }
      }, (e, st) {
        error = e;
        completed = true;
      });
      
      while (!completed) {}
      
      if (error != null || keyPair == null) return -1;
      
      // TODO: Allocate and set private key pointer
      // keyPtr.ref.raw = keyPair!.privateKey.pointer;
      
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

      int? regId;
      var completed = false;
      var error;
      
      runZonedGuarded(() async {
        try {
          regId = await store.getLocalRegistrationId();
          completed = true;
        } catch (e) {
          error = e;
          completed = true;
        }
      }, (e, st) {
        error = e;
        completed = true;
      });
      
      while (!completed) {}
      
      if (error != null || regId == null) return -1;
      
      idPtr.value = regId!;
      return 0;
    } catch (e) {
      return -1;
    }
  }

  static int _saveIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerPublicKey publicKeyPtr,
  ) {
    // TODO: Implement
    return 0;
  }

  static int _getIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerPublicKey> publicKeyPtr,
    SignalConstPointerProtocolAddress addressPtr,
  ) {
    // TODO: Implement
    return 0;
  }

  static int _isTrustedIdentityCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    SignalConstPointerProtocolAddress addressPtr,
    SignalConstPointerPublicKey publicKeyPtr,
    int direction,
  ) {
    // TODO: Implement
    return 1; // Return true for now
  }

  // ============================================================================
  // PreKeyStore Callbacks
  // ============================================================================

  static int _loadPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerPreKeyRecord> recordPtr,
    int id,
  ) {
    // TODO: Implement
    return 0;
  }

  static int _storePreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int id,
    SignalConstPointerPreKeyRecord recordPtr,
  ) {
    // TODO: Implement
    return 0;
  }

  static int _removePreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int id,
  ) {
    // TODO: Implement
    return 0;
  }

  // ============================================================================
  // SignedPreKeyStore Callbacks
  // ============================================================================

  static int _loadSignedPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    ffi.Pointer<SignalMutPointerSignedPreKeyRecord> recordPtr,
    int id,
  ) {
    // TODO: Implement
    return 0;
  }

  static int _storeSignedPreKeyCallback(
    ffi.Pointer<ffi.Void> storeCtx,
    int id,
    SignalConstPointerSignedPreKeyRecord recordPtr,
  ) {
    // TODO: Implement
    return 0;
  }

  // ============================================================================
  // Helper Methods
  // ============================================================================

  static ProtocolAddress _addressFromPointer(
    SignalConstPointerProtocolAddress ptr,
  ) {
    // TODO: Implement proper conversion from C pointer to Dart object
    // For now, this is a placeholder
    return ProtocolAddress('placeholder', 1);
  }
}

/// Manages stable pointers to Dart Store objects.
/// 
/// This ensures that Dart objects passed to C callbacks remain alive
/// and can be retrieved from the context pointer.
class _StoreHolder {
  static final _stores = <int, Object>{};
  static int _nextId = 1;

  /// Registers a Store object and returns a stable pointer to it.
  static ffi.Pointer<ffi.Void> register(Object store) {
    final id = _nextId++;
    _stores[id] = store;
    return ffi.Pointer.fromAddress(id);
  }

  /// Retrieves a Store object from a context pointer.
  static T? get<T>(ffi.Pointer<ffi.Void> ctx) {
    final id = ctx.address;
    final store = _stores[id];
    return store is T ? store : null;
  }

  /// Unregisters a Store object, allowing it to be garbage collected.
  static void unregister(ffi.Pointer<ffi.Void> ctx) {
    final id = ctx.address;
    _stores.remove(id);
  }
}
