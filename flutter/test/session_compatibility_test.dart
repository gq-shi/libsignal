import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';

void main() {
  test('Debug session compatibility', () async {
    print('\n=== Setup ===');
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

    // Check Alice's session BEFORE encrypt
    print('\n=== Alice session BEFORE encrypt ===');
    var aliceSessionBefore = await aliceStores.sessionStore.loadSession(bobAddress);
    print('Session exists: ${aliceSessionBefore != null}');
    if (aliceSessionBefore != null) {
      final serializedBefore = aliceSessionBefore.serialize();
      print('Session bytes: ${serializedBefore.length}');
    }

    print('\n=== Alice encrypts ===');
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

    // Check Alice's session AFTER encrypt
    print('\n=== Alice session AFTER encrypt ===');
    var aliceSessionAfter = await aliceStores.sessionStore.loadSession(bobAddress);
    print('Session exists: ${aliceSessionAfter != null}');
    if (aliceSessionAfter != null) {
      final serializedAfter = aliceSessionAfter.serialize();
      print('Session bytes: ${serializedAfter.length}');
    }

    print('\n=== Bob decrypts ===');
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

    // Check Bob's session
    print('\n=== Bob session AFTER decrypt ===');
    final bobSession = await bobStores.sessionStore.loadSession(aliceAddress);
    print('Session exists: ${bobSession != null}');
    if (bobSession != null) {
      final serialized = bobSession.serialize();
      print('Session bytes: ${serialized.length}');
    }

    print('\n=== Bob encrypts reply ===');
    final message2 = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Hi')));
    print('Message type: ${message2.runtimeType}');

    // Load Alice's session BEFORE decrypt
    print('\n=== Alice session BEFORE decrypt Bob reply ===');
    final aliceSessionBeforeDecrypt = await aliceStores.sessionStore.loadSession(bobAddress);
    print('Session exists: ${aliceSessionBeforeDecrypt != null}');
    if (aliceSessionBeforeDecrypt != null) {
      final serialized = aliceSessionBeforeDecrypt.serialize();
      print('Session bytes: ${serialized.length}');
      // Try to see if it's the same as after encrypt
      if (aliceSessionAfter != null) {
        final afterBytes = aliceSessionAfter.serialize();
        print('Same as after encrypt: ${serialized.length == afterBytes.length}');
      }
    }

    print('\n=== Alice decrypts Bob reply ===');
    try {
      final decrypted2 = await aliceCipher.decrypt(message2 as SignalMessage);
      print('✅ Decrypted: ${utf8.decode(decrypted2)}');
    } catch (e) {
      print('❌ Error: $e');
      
      // Try to decrypt again with fresh cipher
      print('\n=== Try with fresh AliceCipher ===');
      final freshCipher = SessionCipher(
        remoteAddress: bobAddress,
        sessionStore: aliceStores.sessionStore,
        identityKeyStore: aliceStores.identityKeyStore,
        preKeyStore: aliceStores.preKeyStore,
        signedPreKeyStore: aliceStores.signedPreKeyStore,
        kyberPreKeyStore: aliceStores.kyberPreKeyStore,
      );
      try {
        final decrypted2 = await freshCipher.decrypt(message2 as SignalMessage);
        print('✅ Fresh cipher worked: ${utf8.decode(decrypted2)}');
      } catch (e2) {
        print('❌ Fresh cipher also failed: $e2');
      }
    }
  });
}
