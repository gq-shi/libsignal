import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';
import 'test_helpers.dart';
import 'dart:convert';
import 'dart:typed_data';

void main() {
  test('Debug processPreKeyBundle', () async {
    print('=== Starting test ===');
    
    // Setup Alice
    final aliceAddress = ProtocolAddress('+14151111111', 1);
    final aliceIdentity = IdentityKeyPair.generate();
    print('Alice identity generated');
    
    final aliceSessionStore = InMemorySessionStore();
    final aliceIdentityStore = InMemoryIdentityKeyStore(
      identityKeyPair: aliceIdentity,
      localRegistrationId: 1,
    );
    print('Alice stores created');

    // Setup Bob
    final bobAddress = ProtocolAddress('+14152222222', 1);
    print('Bob address: ${bobAddress.name}.${bobAddress.deviceId}');
    
    final (bobBundle, bobStores) = generatePreKeyBundleWithStores(
      registrationId: 2,
      deviceId: 1,
    );
    print('Bob bundle generated');

    // Alice processes Bob's bundle
    final aliceSessionBuilder = SessionBuilder(
      remoteAddress: bobAddress,
      sessionStore: aliceSessionStore,
      identityKeyStore: aliceIdentityStore,
    );
    print('Alice session builder created');
    
    print('Processing Bob bundle...');
    await aliceSessionBuilder.processPreKeyBundle(bobBundle);
    print('Bundle processed!');
    
    // Check if session was saved
    final savedSession = aliceSessionStore.loadSession(bobAddress);
    if (savedSession != null) {
      print('✅ Session was saved! hasUsableSenderChain: ${savedSession.hasUsableSenderChain(DateTime.now().millisecondsSinceEpoch)}');
    } else {
      print('❌ Session was NOT saved!');
    }
    
    // Try to encrypt
    final aliceCipher = SessionCipher(
      remoteAddress: bobAddress,
      sessionStore: aliceSessionStore,
      identityKeyStore: aliceIdentityStore,
      preKeyStore: InMemoryPreKeyStore(),
      signedPreKeyStore: InMemorySignedPreKeyStore(),
      kyberPreKeyStore: InMemoryKyberPreKeyStore(),
    );
    
    print('Attempting to encrypt...');
    try {
      final plaintext = Uint8List.fromList(utf8.encode('Hello Bob!'));
      final ciphertext = await aliceCipher.encrypt(plaintext);
      print('✅ Encryption succeeded! Type: ${ciphertext.messageType()}');
    } catch (e) {
      print('❌ Encryption failed: $e');
    }
  });
}
