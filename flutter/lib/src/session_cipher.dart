// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:typed_data';

import 'protocol_address.dart';
import 'messages.dart';
import 'stores.dart';
import 'error.dart';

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
  // TODO: Add KyberPreKeyStore when Kyber support is implemented

  /// Creates a SessionCipher for a specific remote address.
  /// 
  /// [remoteAddress] - The address of the remote party.
  /// [sessionStore] - Storage for session state.
  /// [identityKeyStore] - Storage for identity keys.
  /// [preKeyStore] - Storage for one-time pre-keys.
  /// [signedPreKeyStore] - Storage for signed pre-keys.
  SessionCipher({
    required this.remoteAddress,
    required this.sessionStore,
    required this.identityKeyStore,
    required this.preKeyStore,
    required this.signedPreKeyStore,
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
    throw UnimplementedError(
      'SessionCipher.encrypt requires FFI callback bridge implementation. '
      'See PROTOCOL_IMPLEMENTATION.md for implementation options.',
    );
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
  Future<Uint8List> decrypt(SignalMessage message) async {
    throw UnimplementedError(
      'SessionCipher.decrypt requires FFI callback bridge implementation. '
      'See PROTOCOL_IMPLEMENTATION.md for implementation options.',
    );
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
  Future<Uint8List> decryptPreKey(PreKeySignalMessage message) async {
    throw UnimplementedError(
      'SessionCipher.decryptPreKey requires FFI callback bridge implementation. '
      'See PROTOCOL_IMPLEMENTATION.md for implementation options.',
    );
  }

  /// Gets the remote registration ID from the current session.
  /// 
  /// Returns the registration ID if a session exists, null otherwise.
  int? getRemoteRegistrationId() {
    throw UnimplementedError(
      'SessionCipher.getRemoteRegistrationId requires session access. '
      'See PROTOCOL_IMPLEMENTATION.md for implementation options.',
    );
  }

  /// Gets the session version for the current session.
  /// 
  /// Returns the protocol version (typically 3) if a session exists, null otherwise.
  int? getSessionVersion() {
    throw UnimplementedError(
      'SessionCipher.getSessionVersion requires session access. '
      'See PROTOCOL_IMPLEMENTATION.md for implementation options.',
    );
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
