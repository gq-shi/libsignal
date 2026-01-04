// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'package:libsignal_client/libsignal_client.dart';

/// In-memory implementation of SessionStore for testing.
/// 
/// NOT suitable for production use - all data is lost when the app closes.
class InMemorySessionStore implements SessionStore {
  final Map<String, SessionRecord> _sessions = {};

  String _getKey(ProtocolAddress address) {
    return '${address.name}.${address.deviceId}';
  }

  @override
  SessionRecord? loadSession(ProtocolAddress address) {
    return _sessions[_getKey(address)];
  }

  @override
  List<SessionRecord> loadExistingSessions(List<ProtocolAddress> addresses) {
    final records = <SessionRecord>[];
    for (final address in addresses) {
      final record = loadSession(address);
      if (record == null) {
        throw NoSessionException('No session for ${address.name}.${address.deviceId}');
      }
      records.add(record);
    }
    return records;
  }

  @override
  void storeSession(SessionRecord record, ProtocolAddress address) {
    _sessions[_getKey(address)] = record;
  }

  @override
  bool containsSession(ProtocolAddress address) {
    return _sessions.containsKey(_getKey(address));
  }

  @override
  void deleteSession(ProtocolAddress address) {
    _sessions.remove(_getKey(address));
  }

  @override
  void deleteAllSessions(String name) {
    _sessions.removeWhere((key, _) => key.startsWith('$name.'));
  }
}

/// In-memory implementation of IdentityKeyStore for testing.
class InMemoryIdentityKeyStore implements IdentityKeyStore {
  final IdentityKeyPair _identityKeyPair;
  final int _localRegistrationId;
  final Map<String, IdentityKey> _trustedKeys = {};

  InMemoryIdentityKeyStore({
    required IdentityKeyPair identityKeyPair,
    required int localRegistrationId,
  })  : _identityKeyPair = identityKeyPair,
        _localRegistrationId = localRegistrationId;

  String _getKey(ProtocolAddress address) {
    return '${address.name}.${address.deviceId}';
  }

  @override
  IdentityKeyPair getIdentityKeyPair() {
    return _identityKeyPair;
  }

  @override
  int getLocalRegistrationId() {
    return _localRegistrationId;
  }

  @override
  IdentityChange saveIdentity(ProtocolAddress address, IdentityKey identityKey) {
    final key = _getKey(address);
    final existing = _trustedKeys[key];
    _trustedKeys[key] = identityKey;
    
    if (existing != null && existing != identityKey) {
      return IdentityChange.replacedExisting;
    }
    return IdentityChange.newOrUnchanged;
  }

  @override
  bool isTrustedIdentity(
    IdentityKey identityKey,
    ProtocolAddress address,
    Direction direction,
  ) {
    final key = _getKey(address);
    final trusted = _trustedKeys[key];
    
    // If we don't have a stored identity, trust on first use
    if (trusted == null) {
      return true;
    }
    
    // Otherwise, check if it matches
    return trusted == identityKey;
  }

  @override
  IdentityKey? getIdentity(ProtocolAddress address) {
    return _trustedKeys[_getKey(address)];
  }
}

/// In-memory implementation of PreKeyStore for testing.
class InMemoryPreKeyStore implements PreKeyStore {
  final Map<int, PreKeyRecord> _preKeys = {};

  @override
  PreKeyRecord loadPreKey(int preKeyId) {
    final record = _preKeys[preKeyId];
    if (record == null) {
      throw InvalidKeyIdException('No pre-key with ID $preKeyId');
    }
    return record;
  }

  @override
  void storePreKey(PreKeyRecord record, int preKeyId) {
    _preKeys[preKeyId] = record;
  }

  @override
  bool containsPreKey(int preKeyId) {
    return _preKeys.containsKey(preKeyId);
  }

  @override
  void removePreKey(int preKeyId) {
    _preKeys.remove(preKeyId);
  }
}

/// In-memory implementation of SignedPreKeyStore for testing.
class InMemorySignedPreKeyStore implements SignedPreKeyStore {
  final Map<int, SignedPreKeyRecord> _signedPreKeys = {};

  @override
  SignedPreKeyRecord loadSignedPreKey(int signedPreKeyId) {
    final record = _signedPreKeys[signedPreKeyId];
    if (record == null) {
      throw InvalidKeyIdException('No signed pre-key with ID $signedPreKeyId');
    }
    return record;
  }

  @override
  void storeSignedPreKey(SignedPreKeyRecord record, int signedPreKeyId) {
    _signedPreKeys[signedPreKeyId] = record;
  }

  @override
  bool containsSignedPreKey(int signedPreKeyId) {
    return _signedPreKeys.containsKey(signedPreKeyId);
  }

  @override
  void removeSignedPreKey(int signedPreKeyId) {
    _signedPreKeys.remove(signedPreKeyId);
  }
}

/// In-memory implementation of KyberPreKeyStore for testing.
///
/// NOT suitable for production use - all data is lost when the app closes.
class InMemoryKyberPreKeyStore implements KyberPreKeyStore {
  final Map<int, KyberPreKeyRecord> _kyberPreKeys = {};
  final Set<int> _usedKyberPreKeys = {};

  @override
  KyberPreKeyRecord loadKyberPreKey(int kyberPreKeyId) {
    final record = _kyberPreKeys[kyberPreKeyId];
    if (record == null) {
      throw InvalidKeyIdException('No Kyber pre-key with ID $kyberPreKeyId');
    }
    return record;
  }

  @override
  void storeKyberPreKey(KyberPreKeyRecord record, int kyberPreKeyId) {
    _kyberPreKeys[kyberPreKeyId] = record;
  }

  @override
  void markKyberPreKeyUsed(int kyberPreKeyId) {
    _usedKyberPreKeys.add(kyberPreKeyId);
  }

  /// Checks if a Kyber pre-key has been marked as used.
  bool isKyberPreKeyUsed(int kyberPreKeyId) {
    return _usedKyberPreKeys.contains(kyberPreKeyId);
  }

  /// Gets all Kyber pre-key IDs.
  List<int> getAllKyberPreKeyIds() {
    return _kyberPreKeys.keys.toList();
  }

  /// Removes a Kyber pre-key from storage.
  void removeKyberPreKey(int kyberPreKeyId) {
    _kyberPreKeys.remove(kyberPreKeyId);
    _usedKyberPreKeys.remove(kyberPreKeyId);
  }
}
