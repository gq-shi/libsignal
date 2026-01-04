import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';
import 'dart:convert';
import 'dart:typed_data';

void main() {
  test('Session state after first message', () async {
    // Setup
    final aliceAddress = ProtocolAddress('+14151111111', 1);
    final bobAddress = ProtocolAddress('+14152222222', 1);
    
    final aliceIdentity = IdentityKeyPair.generate();
    final aliceSessionStore = InMemorySessionStore();
    final aliceIdentityStore = InMemoryIdentityKeyStore(
      identityKeyPair: aliceIdentity,
      localRegistrationId: 1,
    );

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

    // Check session BEFORE first encrypt
    final sessionBefore = aliceSessionStore.loadSession(bobAddress);
    print('\n=== Session BEFORE first encrypt ===');
    print('Session exists: ${sessionBefore != null}');
    if (sessionBefore != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      print('hasUsableSenderChain: ${sessionBefore.hasUsableSenderChain(now)}');
      
      // Serialize to check state
      final serialized = sessionBefore.serialize();
      print('Session size: ${serialized.length} bytes');
    }

    final aliceCipher = SessionCipher(
      remoteAddress: bobAddress,
      sessionStore: aliceSessionStore,
      identityKeyStore: aliceIdentityStore,
      preKeyStore: InMemoryPreKeyStore(),
      signedPreKeyStore: InMemorySignedPreKeyStore(),
      kyberPreKeyStore: InMemoryKyberPreKeyStore(),
    );

    // First message
    final msg1 = Uint8List.fromList(utf8.encode('Message 1'));
    final cipher1 = await aliceCipher.encrypt(msg1);
    print('\n=== First encrypt result ===');
    print('Type: ${cipher1.runtimeType}');
    expect(cipher1, isA<PreKeySignalMessage>());

    // Check session AFTER first encrypt
    final sessionAfter = aliceSessionStore.loadSession(bobAddress);
    print('\n=== Session AFTER first encrypt ===');
    print('Session exists: ${sessionAfter != null}');
    if (sessionAfter != null) {
      final now = DateTime.now().millisecondsSinceEpoch;
      print('hasUsableSenderChain: ${sessionAfter.hasUsableSenderChain(now)}');
      
      // Check if session changed
      final serializedAfter = sessionAfter.serialize();
      print('Session size: ${serializedAfter.length} bytes');
      
      // Compare with before
      if (sessionBefore != null) {
        final serializedBefore = sessionBefore.serialize();
        final changed = serializedBefore.length != serializedAfter.length ||
            !_bytesEqual(serializedBefore, serializedAfter);
        print('Session changed: $changed');
      }
    }

    // Now let Bob decrypt
    final bobCipher = SessionCipher(
      remoteAddress: aliceAddress,
      sessionStore: bobStores.sessionStore,
      identityKeyStore: bobStores.identityKeyStore,
      preKeyStore: bobStores.preKeyStore,
      signedPreKeyStore: bobStores.signedPreKeyStore,
      kyberPreKeyStore: bobStores.kyberPreKeyStore,
    );
    
    final decrypted = await bobCipher.decryptPreKey(cipher1 as PreKeySignalMessage);
    print('\n=== Bob decrypted ===');
    print('Message: ${utf8.decode(decrypted)}');

    // Bob replies
    print('\n=== Bob replies ===');
    final bobReply = Uint8List.fromList(utf8.encode('Bob reply'));
    final bobCiphertext = await bobCipher.encrypt(bobReply);
    print('Bob message type: ${bobCiphertext.runtimeType}');
    
    // Alice decrypts Bob's reply
    print('\n=== Alice decrypts Bob reply ===');
    if (bobCiphertext is SignalMessage) {
      final aliceGotReply = await aliceCipher.decrypt(bobCiphertext);
      print('Alice got: ${utf8.decode(aliceGotReply)}');
    }

    // NOW second message from Alice (after receiving Bob's reply)
    print('\n=== Second encrypt (after Bob reply) ===');
    final msg2 = Uint8List.fromList(utf8.encode('Message 2'));
    final cipher2 = await aliceCipher.encrypt(msg2);
    print('Type: ${cipher2.runtimeType}');
    
    if (cipher2 is PreKeySignalMessage) {
      print('❌ Still PreKey - session not properly established');
    } else if (cipher2 is SignalMessage) {
      print('✅ Regular message - session properly established');
    }
  });
}

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
