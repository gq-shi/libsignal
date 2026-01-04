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

    // Second message
    print('\n--- Message 2 ---');
    final msg2 = Uint8List.fromList(utf8.encode('Message 2'));
    final cipher2 = await aliceCipher.encrypt(msg2);
    print('Encrypted: ${cipher2.runtimeType}');
    
    if (cipher2 is PreKeySignalMessage) {
      print('❌ ERROR: Second message is PreKey (should be SignalMessage)');
    } else if (cipher2 is SignalMessage) {
      print('✅ Second message is SignalMessage (correct)');
    }
  });
}
