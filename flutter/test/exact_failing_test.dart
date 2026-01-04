import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';

void main() {
  test('Exact copy of failing test', () async {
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
    
    print('\n=== Alice encrypts ===');
    final message1 = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Bob!')));
    expect(message1, isA<PreKeySignalMessage>());
    print('Message 1: PreKeySignalMessage');

    // Bob decrypts and establishes session
    final bobCipher = SessionCipher(
      remoteAddress: aliceAddress,
      sessionStore: bobStores.sessionStore,
      identityKeyStore: bobStores.identityKeyStore,
      preKeyStore: bobStores.preKeyStore,
      signedPreKeyStore: bobStores.signedPreKeyStore,
      kyberPreKeyStore: bobStores.kyberPreKeyStore,
    );
    
    print('\n=== Bob decrypts ===');
    final decrypted1 = utf8.decode(await bobCipher.decryptPreKey(message1));
    expect(decrypted1, equals('Hello Bob!'));
    print('Decrypted: $decrypted1');

    // Bob replies with regular SignalMessage
    print('\n=== Bob replies ===');
    final message2 = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Alice!')));
    expect(message2, isA<SignalMessage>());
    print('Message 2: SignalMessage');

    // Alice decrypts Bob's reply
    print('\n=== Alice decrypts Bob reply ===');
    try {
      final decrypted2 = utf8.decode(await aliceCipher.decrypt(message2));
      expect(decrypted2, equals('Hello Alice!'));
      print('✅ Decrypted: $decrypted2');
    } catch (e) {
      print('❌ Failed to decrypt: $e');
      rethrow;
    }
  });
}
