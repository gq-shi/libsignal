// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';

void main() {
  group('SessionCipher Integration Tests', () {
    test('Alice can establish session and send message to Bob', () async {
      // Setup Alice
      final aliceAddress = ProtocolAddress('+14151111111', 1);
      final aliceIdentity = IdentityKeyPair.generate();
      final aliceStores = TestStores(
        sessionStore: InMemorySessionStore(),
        identityKeyStore: InMemoryIdentityKeyStore(
          identityKeyPair: aliceIdentity,
          localRegistrationId: 1,
        ),
        preKeyStore: InMemoryPreKeyStore(),
        signedPreKeyStore: InMemorySignedPreKeyStore(),
        kyberPreKeyStore: InMemoryKyberPreKeyStore(),
      );

      // Setup Bob - generate bundle with stores
      final bobAddress = ProtocolAddress('+14152222222', 1);
      final (bobBundle, bobStores) = generatePreKeyBundleWithStores(
        registrationId: 2,
        deviceId: 1,
      );

      // Alice processes Bob's bundle and establishes session
      final aliceSessionBuilder = SessionBuilder(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
      );
      await aliceSessionBuilder.processPreKeyBundle(bobBundle);

      // Alice encrypts message to Bob
      final aliceCipher = SessionCipher(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
        preKeyStore: aliceStores.preKeyStore,
        signedPreKeyStore: aliceStores.signedPreKeyStore,
        kyberPreKeyStore: aliceStores.kyberPreKeyStore,
      );
      
      final plaintext = 'Hello Bob!';
      final plaintextBytes = Uint8List.fromList(utf8.encode(plaintext));
      final ciphertext = await aliceCipher.encrypt(plaintextBytes);
      
      // Verify it's a PreKeySignalMessage (first message)
      expect(ciphertext, isA<PreKeySignalMessage>());

      // Bob decrypts message from Alice
      final bobCipher = SessionCipher(
        remoteAddress: aliceAddress,
        sessionStore: bobStores.sessionStore,
        identityKeyStore: bobStores.identityKeyStore,
        preKeyStore: bobStores.preKeyStore,
        signedPreKeyStore: bobStores.signedPreKeyStore,
        kyberPreKeyStore: bobStores.kyberPreKeyStore,
      );
      
      final decryptedBytes = await bobCipher.decryptPreKey(ciphertext);
      final decrypted = utf8.decode(decryptedBytes);
      expect(decrypted, equals(plaintext));
    });

    test('Bidirectional messaging works after session establishment', () async {
      // Setup Alice
      final aliceAddress = ProtocolAddress('+14151111111', 1);
      final (aliceBundle, aliceStores) = generatePreKeyBundleWithStores(
        registrationId: 1,
        deviceId: 1,
      );

      // Setup Bob
      final bobAddress = ProtocolAddress('+14152222222', 1);
      final (bobBundle, bobStores) = generatePreKeyBundleWithStores(
        registrationId: 2,
        deviceId: 1,
      );

      // Alice processes Bob's bundle
      final aliceSessionBuilder = SessionBuilder(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
      );
      await aliceSessionBuilder.processPreKeyBundle(bobBundle);

      // Alice sends PreKeySignalMessage to Bob
      final aliceCipher = SessionCipher(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
        preKeyStore: aliceStores.preKeyStore,
        signedPreKeyStore: aliceStores.signedPreKeyStore,
        kyberPreKeyStore: aliceStores.kyberPreKeyStore,
      );
      
      final message1 = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Bob!')));
      expect(message1, isA<PreKeySignalMessage>());

      // Bob decrypts and establishes session
      final bobCipher = SessionCipher(
        remoteAddress: aliceAddress,
        sessionStore: bobStores.sessionStore,
        identityKeyStore: bobStores.identityKeyStore,
        preKeyStore: bobStores.preKeyStore,
        signedPreKeyStore: bobStores.signedPreKeyStore,
        kyberPreKeyStore: bobStores.kyberPreKeyStore,
      );
      
      final decrypted1 = utf8.decode(await bobCipher.decryptPreKey(message1));
      expect(decrypted1, equals('Hello Bob!'));

      // Bob replies with regular SignalMessage
      final message2 = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Alice!')));
      expect(message2, isA<SignalMessage>());

      // Alice decrypts Bob's reply
      final decrypted2 = utf8.decode(await aliceCipher.decrypt(message2));
      expect(decrypted2, equals('Hello Alice!'));

      // Alice sends another message (should be regular, not PreKey)
      final message3 = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode('How are you?')));
      expect(message3, isA<SignalMessage>());

      final decrypted3 = utf8.decode(await bobCipher.decrypt(message3));
      expect(decrypted3, equals('How are you?'));
    });

    test('Multiple messages in sequence maintain security', () async {
      // Setup
      final aliceAddress = ProtocolAddress('+14151111111', 1);
      final bobAddress = ProtocolAddress('+14152222222', 1);
      
      final (bobBundle, bobStores) = generatePreKeyBundleWithStores(
        registrationId: 2,
        deviceId: 1,
      );

      final aliceIdentity = IdentityKeyPair.generate();
      final aliceStores = TestStores(
        sessionStore: InMemorySessionStore(),
        identityKeyStore: InMemoryIdentityKeyStore(
          identityKeyPair: aliceIdentity,
          localRegistrationId: 1,
        ),
        preKeyStore: InMemoryPreKeyStore(),
        signedPreKeyStore: InMemorySignedPreKeyStore(),
        kyberPreKeyStore: InMemoryKyberPreKeyStore(),
      );

      // Establish session
      final aliceSessionBuilder = SessionBuilder(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
      );
      await aliceSessionBuilder.processPreKeyBundle(bobBundle);

      final aliceCipher = SessionCipher(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
        preKeyStore: aliceStores.preKeyStore,
        signedPreKeyStore: aliceStores.signedPreKeyStore,
        kyberPreKeyStore: aliceStores.kyberPreKeyStore,
      );

      final bobCipher = SessionCipher(
        remoteAddress: aliceAddress,
        sessionStore: bobStores.sessionStore,
        identityKeyStore: bobStores.identityKeyStore,
        preKeyStore: bobStores.preKeyStore,
        signedPreKeyStore: bobStores.signedPreKeyStore,
        kyberPreKeyStore: bobStores.kyberPreKeyStore,
      );

      // Send first message - PreKey
      final plaintext0 = 'Message 0';
      final ciphertext0 = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode(plaintext0)));
      expect(ciphertext0, isA<PreKeySignalMessage>());
      final decrypted0 = await bobCipher.decryptPreKey(ciphertext0);
      expect(utf8.decode(decrypted0), equals(plaintext0));

      // Bob replies to establish bidirectional session
      final bobReply = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Ack')));
      expect(bobReply, isA<SignalMessage>());
      await aliceCipher.decrypt(bobReply);

      // Now send 9 more messages - all should be regular SignalMessage
      for (int i = 1; i < 10; i++) {
        final plaintext = 'Message $i';
        final ciphertext = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode(plaintext)));
        
        expect(ciphertext, isA<SignalMessage>());
        final decryptedBytes = await bobCipher.decrypt(ciphertext);
        
        final decrypted = utf8.decode(decryptedBytes);
        expect(decrypted, equals(plaintext));
      }

      // Verify Bob can still reply
      final reply = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Got all messages!')));
      final decryptedReply = utf8.decode(await aliceCipher.decrypt(reply));
      expect(decryptedReply, equals('Got all messages!'));
    });

    test('Session persists across cipher instances', () async {
      // Setup
      final aliceAddress = ProtocolAddress('+14151111111', 1);
      final bobAddress = ProtocolAddress('+14152222222', 1);
      
      final (bobBundle, bobStores) = generatePreKeyBundleWithStores(
        registrationId: 2,
        deviceId: 1,
      );

      final aliceIdentity = IdentityKeyPair.generate();
      final aliceSessionStore = InMemorySessionStore();
      final aliceIdentityStore = InMemoryIdentityKeyStore(
        identityKeyPair: aliceIdentity,
        localRegistrationId: 1,
      );
      final alicePreKeyStore = InMemoryPreKeyStore();
      final aliceSignedPreKeyStore = InMemorySignedPreKeyStore();
      final aliceKyberPreKeyStore = InMemoryKyberPreKeyStore();

      // Establish session and send first message
      final aliceSessionBuilder = SessionBuilder(
        remoteAddress: bobAddress,
        sessionStore: aliceSessionStore,
        identityKeyStore: aliceIdentityStore,
      );
      await aliceSessionBuilder.processPreKeyBundle(bobBundle);

      final aliceCipher1 = SessionCipher(
        remoteAddress: bobAddress,
        sessionStore: aliceSessionStore,
        identityKeyStore: aliceIdentityStore,
        preKeyStore: alicePreKeyStore,
        signedPreKeyStore: aliceSignedPreKeyStore,
        kyberPreKeyStore: aliceKyberPreKeyStore,
      );

      final ciphertext1 = await aliceCipher1.encrypt(Uint8List.fromList(utf8.encode('First message')));
      expect(ciphertext1, isA<PreKeySignalMessage>());

      // Bob decrypts and replies
      final bobCipher = SessionCipher(
        remoteAddress: aliceAddress,
        sessionStore: bobStores.sessionStore,
        identityKeyStore: bobStores.identityKeyStore,
        preKeyStore: bobStores.preKeyStore,
        signedPreKeyStore: bobStores.signedPreKeyStore,
        kyberPreKeyStore: bobStores.kyberPreKeyStore,
      );
      await bobCipher.decryptPreKey(ciphertext1);

      // Bob replies to establish bidirectional session
      final bobReply = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Reply')));
      
      // Alice decrypts Bob's reply (this clears her unacknowledged pre-key items)
      await aliceCipher1.decrypt(bobReply);

      // Create new cipher instance - should reuse session from store
      final aliceCipher2 = SessionCipher(
        remoteAddress: bobAddress,
        sessionStore: aliceSessionStore,
        identityKeyStore: aliceIdentityStore,
        preKeyStore: alicePreKeyStore,
        signedPreKeyStore: aliceSignedPreKeyStore,
        kyberPreKeyStore: aliceKyberPreKeyStore,
      );

      final ciphertext2 = await aliceCipher2.encrypt(Uint8List.fromList(utf8.encode('Second message')));
      // Should be regular message, not PreKey
      expect(ciphertext2, isA<SignalMessage>());

      final decrypted2 = utf8.decode(await bobCipher.decrypt(ciphertext2));
      expect(decrypted2, equals('Second message'));
    });
  });
}

