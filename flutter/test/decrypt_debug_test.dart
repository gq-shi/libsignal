import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';

void main() {
  test('Debug decrypt with detailed logging', () async {
    print('\n=== Setup Alice and Bob ===');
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

    print('\n=== Alice processes Bob bundle ===');
    final aliceSessionBuilder = SessionBuilder(
      remoteAddress: bobAddress,
      sessionStore: aliceStores.sessionStore,
      identityKeyStore: aliceStores.identityKeyStore,
    );
    await aliceSessionBuilder.processPreKeyBundle(bobBundle);

    print('\n=== Check Alice initial session ===');
    var aliceSession = await aliceStores.sessionStore.loadSession(bobAddress);
    if (aliceSession != null) {
      print('Alice has session: ${aliceSession.serialize().length} bytes');
    }

    print('\n=== Alice encrypts PreKey message ===');
    final aliceCipher = SessionCipher(
      remoteAddress: bobAddress,
      sessionStore: aliceStores.sessionStore,
      identityKeyStore: aliceStores.identityKeyStore,
      preKeyStore: aliceStores.preKeyStore,
      signedPreKeyStore: aliceStores.signedPreKeyStore,
      kyberPreKeyStore: aliceStores.kyberPreKeyStore,
    );
    
    final message1 = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode('Hello')));
    print('Message type: ${message1.runtimeType}');

    print('\n=== Check Alice session after encrypt ===');
    aliceSession = await aliceStores.sessionStore.loadSession(bobAddress);
    if (aliceSession != null) {
      print('Alice session: ${aliceSession.serialize().length} bytes');
    }

    print('\n=== Check Bob stores before decrypt ===');
    print('Bob has PreKey store');
    print('Bob has SignedPreKey store');
    print('Bob has KyberPreKey store');

    print('\n=== Bob decrypts PreKey message ===');
    final bobCipher = SessionCipher(
      remoteAddress: aliceAddress,
      sessionStore: bobStores.sessionStore,
      identityKeyStore: bobStores.identityKeyStore,
      preKeyStore: bobStores.preKeyStore,
      signedPreKeyStore: bobStores.signedPreKeyStore,
      kyberPreKeyStore: bobStores.kyberPreKeyStore,
    );
    
    final decrypted1 = await bobCipher.decryptPreKey(message1 as PreKeySignalMessage);
    print('Decrypted: ${utf8.decode(decrypted1)}');

    print('\n=== Check Bob stores after decrypt ===');
    final bobSession = await bobStores.sessionStore.loadSession(aliceAddress);
    if (bobSession != null) {
      print('Bob session: ${bobSession.serialize().length} bytes');
    }

    print('\n=== Bob encrypts reply ===');
    final message2 = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Hi')));
    print('Bob reply type: ${message2.runtimeType}');

    print('\n=== Check Alice stores before decrypt ===');
    aliceSession = await aliceStores.sessionStore.loadSession(bobAddress);
    if (aliceSession != null) {
      print('Alice session: ${aliceSession.serialize().length} bytes');
    }
    final aliceBobIdentity = await aliceStores.identityKeyStore.getIdentity(bobAddress);
    print('Alice has Bob identity: ${aliceBobIdentity != null}');

    print('\n=== Alice tries to decrypt Bob reply ===');
    try {
      final decrypted2 = await aliceCipher.decrypt(message2);
      print('✅ Success: ${utf8.decode(decrypted2)}');
    } catch (e) {
      print('❌ Failed: $e');
      
      // Try to understand why
      print('\n=== Diagnostics ===');
      
      // Try decrypt with fresh cipher
      print('\n=== Try with brand new cipher instance ===');
      final freshCipher = SessionCipher(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
        preKeyStore: aliceStores.preKeyStore,
        signedPreKeyStore: aliceStores.signedPreKeyStore,
        kyberPreKeyStore: aliceStores.kyberPreKeyStore,
      );
      try {
        final decrypted2 = await freshCipher.decrypt(message2);
        print('✅ Fresh cipher worked: ${utf8.decode(decrypted2)}');
      } catch (e2) {
        print('❌ Fresh cipher also failed: $e2');
      }
    }
  });
}
