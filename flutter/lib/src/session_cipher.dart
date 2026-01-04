// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'protocol_address.dart';
import 'messages.dart' as messages;
import 'stores.dart';
import 'error.dart';
import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';
import 'native/store_bridge.dart';

/// High-level interface for encrypting and decrypting messages in a Signal Protocol session.
/// 
/// SessionCipher provides the main API for encrypted communication once a session
/// has been established. It handles both regular messages and initial PreKey messages.
/// 
/// Usage:
/// ```dart
/// final cipher = SessionCipher(
///   remoteAddress: ProtocolAddress('alice', 1),
///   sessionStore: mySessionStore,
///   identityKeyStore: myIdentityStore,
///   preKeyStore: myPreKeyStore,
///   signedPreKeyStore: mySignedPreKeyStore,
/// );
/// 
/// // Encrypt a message
/// final ciphertext = await cipher.encrypt(plaintext);
/// 
/// // Decrypt a message
/// final plaintext = await cipher.decrypt(ciphertextMessage);
/// ```
/// 
/// **Current Status**: This is a placeholder implementation that defines the API.
/// Full implementation requires FFI callback bridges for Store access.
/// See PROTOCOL_IMPLEMENTATION.md for details.
class SessionCipher {
  final ProtocolAddress remoteAddress;
  final SessionStore sessionStore;
  final IdentityKeyStore identityKeyStore;
  final PreKeyStore preKeyStore;
  final SignedPreKeyStore signedPreKeyStore;
  final KyberPreKeyStore? kyberPreKeyStore;

  /// Creates a SessionCipher for a specific remote address.
  /// 
  /// [remoteAddress] - The address of the remote party.
  /// [sessionStore] - Storage for session state.
  /// [identityKeyStore] - Storage for identity keys.
  /// [preKeyStore] - Storage for one-time pre-keys.
  /// [signedPreKeyStore] - Storage for signed pre-keys.
  /// [kyberPreKeyStore] - Storage for Kyber pre-keys (post-quantum secure keys).
  ///   Optional for backward compatibility, but recommended for post-quantum security.
  SessionCipher({
    required this.remoteAddress,
    required this.sessionStore,
    required this.identityKeyStore,
    required this.preKeyStore,
    required this.signedPreKeyStore,
    this.kyberPreKeyStore,
  });

  /// Encrypts a message for the remote address.
  /// 
  /// [message] - The plaintext message to encrypt.
  /// [timestamp] - Optional timestamp (defaults to current time).
  /// 
  /// Returns a message (SignalMessage or PreKeySignalMessage)
  /// depending on session state.
  /// 
  /// Throws [NoSessionException] if no session exists.
  /// Throws [UntrustedIdentityException] if the identity key has changed.
  Future<dynamic> encrypt(
    Uint8List message, {
    DateTime? timestamp,
  }) async {
    final sessionStorePtr = StoreBridge.createSessionStore(sessionStore);
    final identityStorePtr = StoreBridge.createIdentityKeyStore(identityKeyStore);
    
    try {
      final ciphertextWrapper = calloc<SignalMutPointerCiphertextMessage>();
      try {
        // Wrap address for FFI call
        final addressWrapper = calloc<SignalConstPointerProtocolAddress>();
        addressWrapper.ref.raw = remoteAddress.nativeHandle;
        
        // Create borrowed buffer from message
        final buffer = calloc<SignalBorrowedBuffer>();
        final messagePtr = calloc<ffi.Uint8>(message.length);
        messagePtr.asTypedList(message.length).setAll(0, message);
        buffer.ref.base = messagePtr.cast<ffi.UnsignedChar>();
        buffer.ref.length = message.length;
        
        try {
          // Wrap store pointers  
          final sessionWrapper = calloc<SignalConstPointerFfiSessionStoreStruct>();
          sessionWrapper.ref.raw = sessionStorePtr.cast<SignalSessionStore>();
          
          final identityWrapper = calloc<SignalConstPointerFfiIdentityKeyStoreStruct>();
          identityWrapper.ref.raw = identityStorePtr.cast<SignalIdentityKeyStore>();
          
          try {
            final now = (timestamp ?? DateTime.now()).millisecondsSinceEpoch;
            
            // Call encrypt FFI function
            final error = Ffi.instance.signal_encrypt_message(
              ciphertextWrapper,
              buffer.ref,
              addressWrapper.ref,
              sessionWrapper.ref,
              identityWrapper.ref,
              now,
            );
            
            if (error != ffi.nullptr) {
              checkError(error);
            }
            
            // Get the ciphertext message pointer
            final ciphertextPtr = ciphertextWrapper.ref.raw;
            
            // Determine message type
            final typePtr = calloc<ffi.Uint8>();
            try {
              final wrapper2 = calloc<SignalConstPointerCiphertextMessage>();
              wrapper2.ref.raw = ciphertextPtr;
              
              final typeError = Ffi.instance.signal_ciphertext_message_type(
                typePtr,
                wrapper2.ref,
              );
              
              calloc.free(wrapper2);
              
              if (typeError != ffi.nullptr) {
                checkError(typeError);
              }
              
              final type = messages.CiphertextMessageType.fromValue(typePtr.value);
              
              // Return appropriate message type based on ciphertext type
              switch (type) {
                case messages.CiphertextMessageType.whisper:
                  // Convert to SignalMessage
                  return messages.SignalMessage.fromCiphertext(ciphertextPtr);
                case messages.CiphertextMessageType.preKey:
                  // Convert to PreKeySignalMessage
                  return messages.PreKeySignalMessage.fromCiphertext(ciphertextPtr);
                default:
                  throw SignalException('Unexpected ciphertext message type: ${type.value}');
              }
            } finally {
              calloc.free(typePtr);
            }
          } finally {
            calloc.free(sessionWrapper);
            calloc.free(identityWrapper);
          }
        } finally {
          calloc.free(messagePtr);
          calloc.free(buffer);
          calloc.free(addressWrapper);
        }
      } finally {
        calloc.free(ciphertextWrapper);
      }
    } finally {
      StoreBridge.freeSessionStore(sessionStorePtr);
      StoreBridge.freeIdentityKeyStore(identityStorePtr);
    }
  }

  /// Decrypts a regular Signal message.
  /// 
  /// [message] - The ciphertext message to decrypt.
  /// 
  /// Returns the decrypted plaintext.
  /// 
  /// Throws [InvalidMessageException] if the message is invalid.
  /// Throws [DuplicateMessageException] if the message has been seen before.
  /// Throws [LegacyMessageException] if the message uses an old protocol version.
  /// Throws [InvalidKeyIdException] if the message uses an unknown key.
  /// Throws [InvalidKeyException] if the message signature is invalid.
  /// Throws [UntrustedIdentityException] if the identity key has changed.
  Future<Uint8List> decrypt(messages.SignalMessage message) async {
    final sessionStorePtr = StoreBridge.createSessionStore(sessionStore);
    final identityStorePtr = StoreBridge.createIdentityKeyStore(identityKeyStore);
    
    try {
      final outputBuffer = calloc<SignalOwnedBuffer>();
      try {
        // Wrap message pointer - now message.pointer is SignalSignalMessage type
        final messageWrapper = calloc<SignalConstPointerSignalMessage>();
        messageWrapper.ref.raw = message.pointer;
        
        // Wrap address pointer
        final addressWrapper = calloc<SignalConstPointerProtocolAddress>();
        addressWrapper.ref.raw = remoteAddress.nativeHandle;
        
        // Wrap store pointers
        final sessionWrapper = calloc<SignalConstPointerFfiSessionStoreStruct>();
        sessionWrapper.ref.raw = sessionStorePtr.cast<SignalSessionStore>();
        
        final identityWrapper = calloc<SignalConstPointerFfiIdentityKeyStoreStruct>();
        identityWrapper.ref.raw = identityStorePtr.cast<SignalIdentityKeyStore>();
        
        try {
          // Call decrypt FFI function
          final error = Ffi.instance.signal_decrypt_message(
            outputBuffer,
            messageWrapper.ref,
            addressWrapper.ref,
            sessionWrapper.ref,
            identityWrapper.ref,
          );
          
          if (error != ffi.nullptr) {
            checkError(error);
          }
          
          // Extract decrypted data from owned buffer
          final buffer = outputBuffer.ref;
          final data = Uint8List.fromList(
            buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length),
          );
          
          return data;
        } finally {
          calloc.free(messageWrapper);
          calloc.free(addressWrapper);
          calloc.free(sessionWrapper);
          calloc.free(identityWrapper);
        }
      } finally {
        // Free the owned buffer
        if (outputBuffer.ref.base != ffi.nullptr) {
          Ffi.instance.signal_free_buffer(outputBuffer.ref.base, outputBuffer.ref.length);
        }
        calloc.free(outputBuffer);
      }
    } finally {
      StoreBridge.freeSessionStore(sessionStorePtr);
      StoreBridge.freeIdentityKeyStore(identityStorePtr);
    }
  }

  /// Decrypts a PreKey Signal message and establishes a session.
  /// 
  /// [message] - The PreKey ciphertext message to decrypt.
  /// 
  /// Returns the decrypted plaintext.
  /// 
  /// This method automatically:
  /// - Establishes a new session if needed
  /// - Removes the used one-time pre-key
  /// - Updates the session store
  /// 
  /// Throws exceptions similar to [decrypt].
  Future<Uint8List> decryptPreKey(messages.PreKeySignalMessage message) async {
    final sessionStorePtr = StoreBridge.createSessionStore(sessionStore);
    final identityStorePtr = StoreBridge.createIdentityKeyStore(identityKeyStore);
    final preKeyStorePtr = StoreBridge.createPreKeyStore(preKeyStore);
    final signedPreKeyStorePtr = StoreBridge.createSignedPreKeyStore(signedPreKeyStore);
    final kyberStorePtr = kyberPreKeyStore != null
        ? StoreBridge.createKyberPreKeyStore(kyberPreKeyStore!)
        : null;
    
    try {
      final outputBuffer = calloc<SignalOwnedBuffer>();
      try {
        // Wrap message pointer
        final messageWrapper = calloc<SignalConstPointerPreKeySignalMessage>();
        messageWrapper.ref.raw = message.pointer;
        
        // Wrap address pointer
        final addressWrapper = calloc<SignalConstPointerProtocolAddress>();
        addressWrapper.ref.raw = remoteAddress.nativeHandle;
        
        // Wrap store pointers
        final sessionWrapper = calloc<SignalConstPointerFfiSessionStoreStruct>();
        sessionWrapper.ref.raw = sessionStorePtr.cast<SignalSessionStore>();
        
        final identityWrapper = calloc<SignalConstPointerFfiIdentityKeyStoreStruct>();
        identityWrapper.ref.raw = identityStorePtr.cast<SignalIdentityKeyStore>();
        
        final preKeyWrapper = calloc<SignalConstPointerFfiPreKeyStoreStruct>();
        preKeyWrapper.ref.raw = preKeyStorePtr.cast<SignalPreKeyStore>();
        
        final signedPreKeyWrapper = calloc<SignalConstPointerFfiSignedPreKeyStoreStruct>();
        signedPreKeyWrapper.ref.raw = signedPreKeyStorePtr.cast<SignalSignedPreKeyStore>();
        
        // Kyber pre-key store (post-quantum cryptography)
        // Pass nullptr if not provided for backward compatibility
        final kyberWrapper = calloc<SignalConstPointerFfiKyberPreKeyStoreStruct>();
        if (kyberStorePtr != null) {
          kyberWrapper.ref.raw = kyberStorePtr.cast<SignalKyberPreKeyStore>();
        } else {
          kyberWrapper.ref.raw = ffi.nullptr.cast();
        }
        
        try {
          // Call decrypt prekey FFI function
          final error = Ffi.instance.signal_decrypt_pre_key_message(
            outputBuffer,
            messageWrapper.ref,
            addressWrapper.ref,
            sessionWrapper.ref,
            identityWrapper.ref,
            preKeyWrapper.ref,
            signedPreKeyWrapper.ref,
            kyberWrapper.ref,
          );
          
          if (error != ffi.nullptr) {
            checkError(error);
          }
          
          // Extract decrypted data from owned buffer
          final buffer = outputBuffer.ref;
          final data = Uint8List.fromList(
            buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length),
          );
          
          return data;
        } finally {
          calloc.free(messageWrapper);
          calloc.free(addressWrapper);
          calloc.free(sessionWrapper);
          calloc.free(identityWrapper);
          calloc.free(preKeyWrapper);
          calloc.free(signedPreKeyWrapper);
          calloc.free(kyberWrapper);
        }
      } finally {
        // Free the owned buffer
        if (outputBuffer.ref.base != ffi.nullptr) {
          Ffi.instance.signal_free_buffer(outputBuffer.ref.base, outputBuffer.ref.length);
        }
        calloc.free(outputBuffer);
      }
    } finally {
      StoreBridge.freeSessionStore(sessionStorePtr);
      StoreBridge.freeIdentityKeyStore(identityStorePtr);
      StoreBridge.freePreKeyStore(preKeyStorePtr);
      StoreBridge.freeSignedPreKeyStore(signedPreKeyStorePtr);
      if (kyberStorePtr != null) {
        StoreBridge.freeKyberPreKeyStore(kyberStorePtr);
      }
    }
  }

  /// Gets the remote registration ID from the current session.
  /// 
  /// Returns the registration ID if a session exists, null otherwise.
  int? getRemoteRegistrationId() {
    final session = sessionStore.loadSession(remoteAddress);
    if (session == null) {
      return null;
    }
    return session.getRemoteRegistrationId();
  }

  /// Gets the session version for the current session.
  /// 
  /// Returns the protocol version (typically 3) if a session exists, null otherwise.
  /// 
  /// Note: The Signal Protocol always uses version 3 for established sessions.
  int? getSessionVersion() {
    final session = sessionStore.loadSession(remoteAddress);
    if (session == null) {
      return null;
    }
    // Signal Protocol version is always 3 for established sessions
    return session.hasUsableSenderChain(DateTime.now().millisecondsSinceEpoch) ? 3 : null;
  }
}

/// Exception thrown when no session exists for a remote address.
class NoSessionException implements Exception {
  final String message;
  NoSessionException(this.message);
  
  @override
  String toString() => 'NoSessionException: $message';
}

/// Exception thrown when a duplicate message is received.
class DuplicateMessageException implements Exception {
  final String message;
  DuplicateMessageException(this.message);
  
  @override
  String toString() => 'DuplicateMessageException: $message';
}

/// Exception thrown when a message uses an old protocol version.
class LegacyMessageException implements Exception {
  final String message;
  LegacyMessageException(this.message);
  
  @override
  String toString() => 'LegacyMessageException: $message';
}

/// Exception thrown when a message uses an unknown key ID.
class InvalidKeyIdException implements Exception {
  final String message;
  InvalidKeyIdException(this.message);
  
  @override
  String toString() => 'InvalidKeyIdException: $message';
}

/// Exception thrown when a message format is invalid.
class InvalidMessageException implements Exception {
  final String message;
  InvalidMessageException(this.message);
  
  @override
  String toString() => 'InvalidMessageException: $message';
}
