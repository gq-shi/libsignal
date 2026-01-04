// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

/// Helper utilities for testing Signal Protocol implementations.
/// 
/// This file provides convenience functions for generating test data,
/// including pre-key bundles with Kyber keys, identity keys, and sessions.
library test_helpers;

import 'dart:math';
import 'package:libsignal_client/libsignal_client.dart';

/// Generates a complete PreKeyBundle with all required keys for testing.
/// 
/// This creates:
/// - A random identity key pair
/// - A random pre-key pair (optional one-time key)
/// - A random signed pre-key with signature
/// - A random Kyber pre-key with signature
/// 
/// The [identityKeyPair] is used to sign both the EC signed pre-key and
/// the Kyber pre-key. If not provided, a new one is generated.
/// 
/// Returns a [PreKeyBundle] ready for session establishment.
/// 
/// Example:
/// ```dart
/// final bundle = generatePreKeyBundle(registrationId: 12345, deviceId: 1);
/// final sessionBuilder = SessionBuilder(...);
/// await sessionBuilder.processPreKeyBundle(bundle);
/// ```
PreKeyBundle generatePreKeyBundle({
  required int registrationId,
  required int deviceId,
  IdentityKeyPair? identityKeyPair,
  bool includePreKey = true,
}) {
  final random = Random.secure();
  
  // Generate identity key pair if not provided
  final identity = identityKeyPair ?? IdentityKeyPair.generate();
  
  // Generate optional one-time pre-key
  final preKeyId = includePreKey ? random.nextInt(0xFFFFFF) : null;
  final preKeyPair = includePreKey ? IdentityKeyPair.generate() : null;
  final preKeyPublic = preKeyPair?.publicKey.publicKey;
  
  // Generate signed pre-key
  final signedPreKeyId = random.nextInt(0xFFFFFF);
  final signedPreKeyPair = IdentityKeyPair.generate();
  final signedPreKeyPublic = signedPreKeyPair.publicKey.publicKey;
  final signedPreKeySignature = identity.privateKey.sign(
    signedPreKeyPublic.serialize(),
  );
  
  // Generate Kyber pre-key
  final kyberPreKeyId = random.nextInt(0xFFFFFF);
  final kyberKeyPair = KyberKeyPair.generate();
  final kyberPublicKey = kyberKeyPair.getPublicKey();
  final kyberPublicBytes = kyberKeyPair.serializePublicKey();
  final kyberSignature = identity.privateKey.sign(kyberPublicBytes);
  
  return PreKeyBundle.create(
    registrationId: registrationId,
    deviceId: deviceId,
    preKeyId: preKeyId,
    preKey: preKeyPublic,
    signedPreKeyId: signedPreKeyId,
    signedPreKey: signedPreKeyPublic,
    signedPreKeySignature: signedPreKeySignature,
    identityKey: identity.publicKey.publicKey,
    kyberPreKeyId: kyberPreKeyId,
    kyberPreKey: kyberPublicKey,
    kyberPreKeySignature: kyberSignature,
  );
}

/// Generates a pair of (PreKeyBundle, Stores) for testing.
/// 
/// This creates a complete setup for one participant in a session:
/// - Generates all necessary keys
/// - Stores the pre-keys, signed pre-key, and Kyber pre-key in stores
/// - Returns both the bundle (to send to peer) and stores (to keep locally)
/// 
/// The returned stores contain:
/// - The generated pre-key (if [includePreKey] is true)
/// - The generated signed pre-key
/// - The generated Kyber pre-key
/// - The identity key pair
/// 
/// Example:
/// ```dart
/// final (bobBundle, bobStores) = generatePreKeyBundleWithStores(
///   registrationId: 12345,
///   deviceId: 1,
/// );
/// 
/// // Alice uses bobBundle to establish session
/// await aliceSessionBuilder.processPreKeyBundle(bobBundle);
/// 
/// // Bob uses bobStores to decrypt messages from Alice
/// final bobCipher = SessionCipher(
///   remoteAddress: aliceAddress,
///   sessionStore: bobStores.sessionStore,
///   identityKeyStore: bobStores.identityKeyStore,
///   preKeyStore: bobStores.preKeyStore,
///   signedPreKeyStore: bobStores.signedPreKeyStore,
///   kyberPreKeyStore: bobStores.kyberPreKeyStore,
/// );
/// ```
(PreKeyBundle, TestStores) generatePreKeyBundleWithStores({
  required int registrationId,
  required int deviceId,
  bool includePreKey = true,
}) {
  final random = Random.secure();
  
  // Generate identity key pair
  final identityKeyPair = IdentityKeyPair.generate();
  
  // Create stores
  final sessionStore = InMemorySessionStore();
  final identityKeyStore = InMemoryIdentityKeyStore(
    identityKeyPair: identityKeyPair,
    localRegistrationId: registrationId,
  );
  final preKeyStore = InMemoryPreKeyStore();
  final signedPreKeyStore = InMemorySignedPreKeyStore();
  final kyberPreKeyStore = InMemoryKyberPreKeyStore();
  
  // Generate optional one-time pre-key
  final preKeyId = includePreKey ? random.nextInt(0xFFFFFF) : null;
  PublicKey? preKeyPublic;
  if (includePreKey && preKeyId != null) {
    final preKeyPair = IdentityKeyPair.generate();
    preKeyPublic = preKeyPair.publicKey.publicKey;
    final preKeyRecord = PreKeyRecord.create(
      preKeyId,
      preKeyPublic,
      preKeyPair.privateKey,
    );
    preKeyStore.storePreKey(preKeyRecord, preKeyId);
  }
  
  // Generate signed pre-key
  final signedPreKeyId = random.nextInt(0xFFFFFF);
  final signedPreKeyPair = IdentityKeyPair.generate();
  final signedPreKeyPublic = signedPreKeyPair.publicKey.publicKey;
  final signedPreKeyPublicBytes = signedPreKeyPublic.serialize();
  final signedPreKeySignature = identityKeyPair.privateKey.sign(
    signedPreKeyPublicBytes,
  );
  final signedPreKeyRecord = SignedPreKeyRecord.create(
    signedPreKeyId,
    DateTime.now().millisecondsSinceEpoch,
    signedPreKeyPublic,
    signedPreKeyPair.privateKey,
    signedPreKeySignature,
  );
  signedPreKeyStore.storeSignedPreKey(signedPreKeyRecord, signedPreKeyId);
  
  // Generate Kyber pre-key
  final kyberPreKeyId = random.nextInt(0xFFFFFF);
  final kyberKeyPair = KyberKeyPair.generate();
  final kyberPublicKey = kyberKeyPair.getPublicKey();
  final kyberPublicBytes = kyberKeyPair.serializePublicKey();
  final kyberSignature = identityKeyPair.privateKey.sign(kyberPublicBytes);
  
  // Create Kyber pre-key record
  // Note: We need to create a KyberKeyPair-like structure for the record
  // For now, we'll use the create method which takes id, timestamp, keyPair, signature
  final kyberPreKeyRecord = KyberPreKeyRecord.create(
    kyberPreKeyId,
    DateTime.now().millisecondsSinceEpoch,
    kyberKeyPair.nativeHandle,
    kyberSignature,
  );
  kyberPreKeyStore.storeKyberPreKey(kyberPreKeyRecord, kyberPreKeyId);
  
  // Create bundle
  final bundle = PreKeyBundle.create(
    registrationId: registrationId,
    deviceId: deviceId,
    preKeyId: preKeyId,
    preKey: preKeyPublic,
    signedPreKeyId: signedPreKeyId,
    signedPreKey: signedPreKeyPublic,
    signedPreKeySignature: signedPreKeySignature,
    identityKey: identityKeyPair.publicKey.publicKey,
    kyberPreKeyId: kyberPreKeyId,
    kyberPreKey: kyberPublicKey,
    kyberPreKeySignature: kyberSignature,
  );
  
  final stores = TestStores(
    sessionStore: sessionStore,
    identityKeyStore: identityKeyStore,
    preKeyStore: preKeyStore,
    signedPreKeyStore: signedPreKeyStore,
    kyberPreKeyStore: kyberPreKeyStore,
  );
  
  return (bundle, stores);
}

/// Container for all store implementations needed for testing.
/// 
/// This bundles together all the stores required for session operations,
/// making it easier to pass around in tests.
class TestStores {
  final SessionStore sessionStore;
  final IdentityKeyStore identityKeyStore;
  final PreKeyStore preKeyStore;
  final SignedPreKeyStore signedPreKeyStore;
  final KyberPreKeyStore kyberPreKeyStore;

  TestStores({
    required this.sessionStore,
    required this.identityKeyStore,
    required this.preKeyStore,
    required this.signedPreKeyStore,
    required this.kyberPreKeyStore,
  });
}
