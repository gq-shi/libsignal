import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';
import 'dart:convert';
import 'dart:typed_data';

void main() {
  test('Debug two messages', () async {
    print('=== Test: Send two messages from Alice to Bob ===');
    
    // Setup Alice
    final aliceAddress = ProtocolAddress('+14151111111', 1);
    final aliceIdentity = IdentityKeyPair.generate();
    final aliceSessionStore = InMemorySessionStore();
    final aliceIdentityStore = InMemoryIdentityKeyStore(
      identityKeyPair: aliceIdentity,
      localRegistrationId: 1,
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
      sessionStore: aliceSessionStore,
      identityKeyStore: aliceIdentityStore,
    );
    await aliceSessionBuilder.processPreKeyBundle(bobBundle);
    print('✅ Alice processed Bob bundle');

    final aliceCipher = SessionCipher(
      remoteAddress: bobAddress,
      sessionStore: aliceSessionStore,
      identityKeyStore: aliceIdentityStore,
      preKeyStore: InMemoryPreKeyStore(),
      signedPreKeyStore: InMemorySignedPreKeyStore(),
      kyberPreKeyStore: InMemoryKyberPreKeyStore(),
    );

    // First message
    print('\n--- Message 1 ---');
    final msg1 = Uint8List.fromList(utf8.encode('Message 1'));
    final cipher1 = await aliceCipher.encrypt(msg1);
    print('Encrypted: ${cipher1.runtimeType}');
    expect(cipher1, isA<PreKeySignalMessage>());
    
    // Check session state after first encrypt
    final session1 = aliceSessionStore.loadSession(bobAddress);
    print('Alice session after msg1: ${session1?.hasUsableSenderChain(DateTime.now().millisecondsSinceEpoch)}');

    // Bob decrypts
    final bobCipher = SessionCipher(
      remoteAddress: aliceAddress,
      sessionStore: bobStores.sessionStore,
      identityKeyStore: bobStores.identityKeyStore,
      preKeyStore: bobStores.preKeyStore,
      signedPreKeyStore: bobStores.signedPreKeyStore,
      kyberPreKeyStore: bobStores.kyberPreKeyStore,
    );
    final decrypted1 = await bobCipher.decryptPreKey(cipher1 as PreKeySignalMessage);
    print('Bob decrypted: ${utf8.decode(decrypted1)}');
    
    // Check Bob's session state
    final bobSession = bobStores.sessionStore.loadSession(aliceAddress);
    print('Bob session after decrypt: ${bobSession?.hasUsableSenderChain(DateTime.now().millisecondsSinceEpoch)}');

    // Second message (before receiving Bob's reply)
    // NOTE: This is EXPECTED to be PreKey because Alice hasn't received Bob's acknowledgment yet.
    // In Signal Protocol, Alice will continue sending PreKey messages until she receives
    // and decrypts a reply from Bob, which clears the unacknowledged_pre_key_message.
    print('\n--- Message 2 (before Bob reply) ---');
    final msg2 = Uint8List.fromList(utf8.encode('Message 2'));
    final cipher2 = await aliceCipher.encrypt(msg2);
    print('Encrypted: ${cipher2.runtimeType}');
    
    // This is correct behavior - still PreKey because no Bob reply yet
    expect(cipher2, isA<PreKeySignalMessage>());
    print('✅ Correctly still PreKey (Alice has not received Bob reply yet)');
    
    // Now Bob replies
    print('\n--- Bob replies ---');
    final bobReply = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Bob reply')));
    print('Bob reply type: ${bobReply.runtimeType}');
    expect(bobReply, isA<SignalMessage>());
    
    // Alice decrypts Bob's reply
    print('\n--- Alice decrypts Bob reply ---');
    final aliceDecrypted = await aliceCipher.decrypt(bobReply as SignalMessage);
    print('Alice got: ${utf8.decode(aliceDecrypted)}');
    
    // Now Message 3 should be SignalMessage
    print('\n--- Message 3 (after Bob reply) ---');
    final msg3 = Uint8List.fromList(utf8.encode('Message 3'));
    final cipher3 = await aliceCipher.encrypt(msg3);
    print('Encrypted: ${cipher3.runtimeType}');
    
    // NOW it should be SignalMessage because Alice received Bob's acknowledgment
    expect(cipher3, isA<SignalMessage>());
    print('✅ SignalMessage - session fully established');
  });
}
