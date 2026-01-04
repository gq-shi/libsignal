import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';

void main() {
  test('Minimal failing case', () async {
    // Alice with manual stores (like decrypt_debug_test)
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

    // Bob with generatePreKeyBundleWithStores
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

    // Alice encrypts
    final aliceCipher = SessionCipher(
      remoteAddress: bobAddress,
      sessionStore: aliceStores.sessionStore,
      identityKeyStore: aliceStores.identityKeyStore,
      preKeyStore: aliceStores.preKeyStore,
      signedPreKeyStore: aliceStores.signedPreKeyStore,
      kyberPreKeyStore: aliceStores.kyberPreKeyStore,
    );
    
    print('Alice encrypts...');
    final message1 = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Bob!')));
    expect(message1, isA<PreKeySignalMessage>());

    // Bob decrypts
    final bobCipher = SessionCipher(
      remoteAddress: aliceAddress,
      sessionStore: bobStores.sessionStore,
      identityKeyStore: bobStores.identityKeyStore,
      preKeyStore: bobStores.preKeyStore,
      signedPreKeyStore: bobStores.signedPreKeyStore,
      kyberPreKeyStore: bobStores.kyberPreKeyStore,
    );
    
    print('Bob decrypts...');
    final decrypted1 = utf8.decode(await bobCipher.decryptPreKey(message1));
    expect(decrypted1, equals('Hello Bob!'));

    // Bob replies
    print('Bob replies...');
    final message2 = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Alice!')));
    expect(message2, isA<SignalMessage>());

    // Alice decrypts Bob's reply
    print('Alice decrypts reply...');
    final decrypted2 = utf8.decode(await aliceCipher.decrypt(message2));
    expect(decrypted2, equals('Hello Alice!'));
    print('✅ SUCCESS!');
  });
}
