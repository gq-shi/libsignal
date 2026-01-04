import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';

void main() {
  test('Debug bidirectional', () async {
    print('\n=== Setting up Alice ===');
    final aliceAddress = ProtocolAddress('+14151111111', 1);
    final (aliceBundle, aliceStores) = generatePreKeyBundleWithStores(
      registrationId: 1,
      deviceId: 1,
    );
    print('Alice identity: ${aliceBundle.getIdentityKey()}');

    print('\n=== Setting up Bob ===');
    final bobAddress = ProtocolAddress('+14152222222', 1);
    final (bobBundle, bobStores) = generatePreKeyBundleWithStores(
      registrationId: 2,
      deviceId: 1,
    );
    print('Bob identity: ${bobBundle.getIdentityKey()}');

    print('\n=== Alice processes Bob bundle ===');
    final aliceSessionBuilder = SessionBuilder(
      remoteAddress: bobAddress,
      sessionStore: aliceStores.sessionStore,
      identityKeyStore: aliceStores.identityKeyStore,
    );
    await aliceSessionBuilder.processPreKeyBundle(bobBundle);

    print('\n=== Alice encrypts to Bob ===');
    final aliceCipher = SessionCipher(
      remoteAddress: bobAddress,
      sessionStore: aliceStores.sessionStore,
      identityKeyStore: aliceStores.identityKeyStore,
      preKeyStore: aliceStores.preKeyStore,
      signedPreKeyStore: aliceStores.signedPreKeyStore,
      kyberPreKeyStore: aliceStores.kyberPreKeyStore,
    );
    
    final message1 = await aliceCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Bob!')));
    print('Message type: ${message1.runtimeType}');

    print('\n=== Bob decrypts from Alice ===');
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
    final bobSession = await bobStores.sessionStore.loadSession(aliceAddress);
    print('Bob has session with Alice: ${bobSession != null}');

    // Check what identity Bob has for Alice
    final aliceIdentityAtBob = await bobStores.identityKeyStore.getIdentity(aliceAddress);
    print('Bob knows Alice identity: ${aliceIdentityAtBob != null}');
    if (aliceIdentityAtBob != null) {
      print('Alice identity at Bob: $aliceIdentityAtBob');
      print('Matches Alice bundle: ${aliceIdentityAtBob.publicKey == aliceBundle.getIdentityKey()}');
    }

    print('\n=== Bob encrypts reply ===');
    try {
      final message2 = await bobCipher.encrypt(Uint8List.fromList(utf8.encode('Hello Alice!')));
      print('Bob message type: ${message2.runtimeType}');

      print('\n=== Alice decrypts Bob reply ===');
      // Check Alice's session with Bob
      final aliceSession = await aliceStores.sessionStore.loadSession(bobAddress);
      print('Alice has session with Bob: ${aliceSession != null}');
      
      // Check what identity Alice has for Bob
      final bobIdentityAtAlice = await aliceStores.identityKeyStore.getIdentity(bobAddress);
      print('Alice knows Bob identity: ${bobIdentityAtAlice != null}');
      
      if (message2 is SignalMessage) {
        final decrypted2 = await aliceCipher.decrypt(message2);
        print('✅ Alice decrypted: ${utf8.decode(decrypted2)}');
      } else {
        print('❌ Unexpected message type');
      }
    } catch (e) {
      print('❌ Error: $e');
    }
  });
}
