// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'protocol_address.dart';
import 'identity_key.dart';
import 'session_record.dart';
import 'pre_key_record.dart';
import 'signed_pre_key_record.dart';
import 'kyber_pre_key_record.dart';

/// Direction for identity key trust checks.
enum Direction {
  /// Sending messages to the remote party.
  sending,
  
  /// Receiving messages from the remote party.
  receiving,
}

/// Indicates whether an identity key was new or replaced an existing one.
enum IdentityChange {
  /// The identity key is new or unchanged from the previous value.
  newOrUnchanged,
  
  /// The identity key replaced a previously stored identity.
  replacedExisting,
}

/// Storage interface for identity keys.
/// 
/// Provides access to the local identity key pair and manages
/// trusted identity keys for remote addresses.
abstract class IdentityKeyStore {
  /// Returns the local client's identity key pair.
  /// 
  /// This is the long-term identity key for this client.
  IdentityKeyPair getIdentityKeyPair();

  /// Returns the local client's registration ID.
  /// 
  /// This should be a random number between 1 and 16380 that's
  /// generated once at install time and persisted.
  int getLocalRegistrationId();

  /// Saves a remote client's identity key.
  /// 
  /// [address] - The address of the remote client.
  /// [identityKey] - The remote client's identity key.
  /// 
  /// Returns [IdentityChange.replacedExisting] if the identity key
  /// replaces a previous identity, [IdentityChange.newOrUnchanged] otherwise.
  IdentityChange saveIdentity(ProtocolAddress address, IdentityKey identityKey);

  /// Checks if an identity is trusted.
  /// 
  /// [identityKey] - The identity key to check.
  /// [address] - The address of the remote client.
  /// [direction] - Whether we're sending or receiving.
  /// 
  /// Returns true if the identity should be trusted, false otherwise.
  bool isTrustedIdentity(
    IdentityKey identityKey,
    ProtocolAddress address,
    Direction direction,
  );

  /// Retrieves the identity key for a remote address.
  /// 
  /// [address] - The address of the remote client.
  /// 
  /// Returns the identity key if one exists, null otherwise.
  IdentityKey? getIdentity(ProtocolAddress address);
}

/// Storage interface for session records.
/// 
/// Manages the session state for encrypted communication with remote clients.
abstract class SessionStore {
  /// Loads the session for a given address.
  /// 
  /// [address] - The address of the remote client.
  /// 
  /// Returns the session record if one exists, null otherwise.
  /// A null return will be treated as a fresh session.
  SessionRecord? loadSession(ProtocolAddress address);

  /// Loads sessions for multiple addresses at once.
  /// 
  /// [addresses] - List of addresses to load sessions for.
  /// 
  /// Returns a list of session records in the same order as addresses.
  /// Throws an exception if any address doesn't have a session.
  List<SessionRecord> loadExistingSessions(List<ProtocolAddress> addresses);

  /// Stores a session for a given address.
  /// 
  /// [record] - The session record to store.
  /// [address] - The address of the remote client.
  void storeSession(SessionRecord record, ProtocolAddress address);

  /// Checks if a session exists for an address.
  /// 
  /// [address] - The address to check.
  /// 
  /// Returns true if a session exists, false otherwise.
  bool containsSession(ProtocolAddress address);

  /// Deletes the session for a given address.
  /// 
  /// [address] - The address whose session should be deleted.
  void deleteSession(ProtocolAddress address);

  /// Deletes all sessions for a given name (all device IDs).
  /// 
  /// [name] - The name whose sessions should be deleted.
  void deleteAllSessions(String name);
}

/// Storage interface for one-time pre-keys.
/// 
/// Pre-keys are used for initial key agreement when establishing a session.
abstract class PreKeyStore {
  /// Loads a pre-key record by ID.
  /// 
  /// [preKeyId] - The ID of the pre-key to load.
  /// 
  /// Returns the pre-key record.
  /// Throws an exception if the pre-key doesn't exist.
  PreKeyRecord loadPreKey(int preKeyId);

  /// Stores a pre-key record.
  /// 
  /// [record] - The pre-key record to store.
  /// [preKeyId] - The ID for this pre-key.
  void storePreKey(PreKeyRecord record, int preKeyId);

  /// Checks if a pre-key exists.
  /// 
  /// [preKeyId] - The ID to check.
  /// 
  /// Returns true if the pre-key exists, false otherwise.
  bool containsPreKey(int preKeyId);

  /// Removes a pre-key from storage.
  /// 
  /// [preKeyId] - The ID of the pre-key to remove.
  void removePreKey(int preKeyId);
}

/// Storage interface for signed pre-keys.
/// 
/// Signed pre-keys are pre-keys that have been signed by the identity key,
/// providing authentication.
abstract class SignedPreKeyStore {
  /// Loads a signed pre-key record by ID.
  /// 
  /// [signedPreKeyId] - The ID of the signed pre-key to load.
  /// 
  /// Returns the signed pre-key record.
  /// Throws an exception if the signed pre-key doesn't exist.
  SignedPreKeyRecord loadSignedPreKey(int signedPreKeyId);

  /// Stores a signed pre-key record.
  /// 
  /// [record] - The signed pre-key record to store.
  /// [signedPreKeyId] - The ID for this signed pre-key.
  void storeSignedPreKey(SignedPreKeyRecord record, int signedPreKeyId);

  /// Checks if a signed pre-key exists.
  /// 
  /// [signedPreKeyId] - The ID to check.
  /// 
  /// Returns true if the signed pre-key exists, false otherwise.
  bool containsSignedPreKey(int signedPreKeyId);

  /// Removes a signed pre-key from storage.
  /// 
  /// [signedPreKeyId] - The ID of the signed pre-key to remove.
  void removeSignedPreKey(int signedPreKeyId);
}

/// Storage interface for Kyber pre-keys (post-quantum secure keys).
///
/// Kyber pre-keys are used in the extended triple Diffie-Hellman (X3DH)
/// protocol for establishing post-quantum secure sessions.
abstract class KyberPreKeyStore {
  /// Loads a Kyber pre-key record by ID.
  ///
  /// [kyberPreKeyId] - The ID of the Kyber pre-key to load.
  ///
  /// Returns the Kyber pre-key record.
  /// Throws an exception if the Kyber pre-key doesn't exist.
  KyberPreKeyRecord loadKyberPreKey(int kyberPreKeyId);

  /// Stores a Kyber pre-key record.
  ///
  /// [record] - The Kyber pre-key record to store.
  /// [kyberPreKeyId] - The ID for this Kyber pre-key.
  void storeKyberPreKey(KyberPreKeyRecord record, int kyberPreKeyId);

  /// Marks a Kyber pre-key as used.
  ///
  /// This is called after successfully using a Kyber pre-key to establish
  /// a session, preventing it from being reused (one-time use property).
  ///
  /// [kyberPreKeyId] - The ID of the Kyber pre-key that was used.
  void markKyberPreKeyUsed(int kyberPreKeyId);
}
