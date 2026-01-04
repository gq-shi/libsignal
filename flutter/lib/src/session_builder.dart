// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'package:ffi/ffi.dart';

import 'protocol_address.dart';
import 'pre_key_bundle.dart';
import 'stores.dart';
import 'error.dart';
import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';
import 'native/store_bridge.dart';

/// Builds sessions with remote parties.
/// 
/// SessionBuilder is used to establish encrypted sessions with remote parties
/// by processing their PreKeyBundle. Once a session is established, you can
/// use SessionCipher to encrypt and decrypt messages.
/// 
/// Usage:
/// ```dart
/// final builder = SessionBuilder(
///   remoteAddress: ProtocolAddress('alice', 1),
///   sessionStore: mySessionStore,
///   identityKeyStore: myIdentityStore,
/// );
/// 
/// // Process Alice's PreKey bundle to establish a session
/// await builder.processPreKeyBundle(alicePreKeyBundle);
/// 
/// // Now you can use SessionCipher to encrypt messages to Alice
/// final cipher = SessionCipher(
///   remoteAddress: builder.remoteAddress,
///   sessionStore: mySessionStore,
///   identityKeyStore: myIdentityStore,
///   preKeyStore: myPreKeyStore,
///   signedPreKeyStore: mySignedPreKeyStore,
/// );
/// ```
class SessionBuilder {
  final ProtocolAddress remoteAddress;
  final SessionStore sessionStore;
  final IdentityKeyStore identityKeyStore;

  /// Creates a SessionBuilder for establishing sessions with a remote address.
  /// 
  /// [remoteAddress] - The address of the remote party.
  /// [sessionStore] - Storage for session state.
  /// [identityKeyStore] - Storage for identity keys.
  SessionBuilder({
    required this.remoteAddress,
    required this.sessionStore,
    required this.identityKeyStore,
  });

  /// Processes a PreKey bundle to establish a session.
  /// 
  /// [bundle] - The PreKey bundle from the remote party.
  /// [timestamp] - Optional timestamp (defaults to current time).
  /// 
  /// This method:
  /// - Validates the PreKey bundle signature
  /// - Establishes a new session with the remote party
  /// - Saves the session to the session store
  /// - Verifies the identity key
  /// 
  /// After this method completes, you can use SessionCipher to encrypt
  /// messages to the remote party.
  /// 
  /// Throws [UntrustedIdentityException] if the identity key is untrusted.
  /// Throws [InvalidKeyException] if any keys in the bundle are invalid.
  Future<void> processPreKeyBundle(
    PreKeyBundle bundle, {
    DateTime? timestamp,
  }) async {
    final sessionStorePtr = StoreBridge.createSessionStore(sessionStore);
    final identityStorePtr = StoreBridge.createIdentityKeyStore(identityKeyStore);
    
    try {
      // Wrap bundle pointer
      final bundleWrapper = calloc<SignalConstPointerPreKeyBundle>();
      bundleWrapper.ref.raw = bundle.nativeHandle;
      
      // Wrap address pointer
      final addressWrapper = calloc<SignalConstPointerProtocolAddress>();
      addressWrapper.ref.raw = remoteAddress.nativeHandle;
      
      // Wrap store pointers
      final sessionWrapper = calloc<SignalConstPointerFfiSessionStoreStruct>();
      sessionWrapper.ref.raw = sessionStorePtr.cast<SignalSessionStore>();
      
      final identityWrapper = calloc<SignalConstPointerFfiIdentityKeyStoreStruct>();
      identityWrapper.ref.raw = identityStorePtr.cast<SignalIdentityKeyStore>();
      
      try {
        final now = (timestamp ?? DateTime.now()).millisecondsSinceEpoch;
        
        // Call process prekey bundle FFI function
        final error = Ffi.instance.signal_process_prekey_bundle(
          bundleWrapper.ref,
          addressWrapper.ref,
          sessionWrapper.ref,
          identityWrapper.ref,
          now,
        );
        
        if (error != ffi.nullptr) {
          checkError(error);
        }
      } finally {
        calloc.free(bundleWrapper);
        calloc.free(addressWrapper);
        calloc.free(sessionWrapper);
        calloc.free(identityWrapper);
      }
    } finally {
      StoreBridge.freeSessionStore(sessionStorePtr);
      StoreBridge.freeIdentityKeyStore(identityStorePtr);
    }
  }
}
