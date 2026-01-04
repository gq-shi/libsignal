import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  setUpAll(() {
    // Initialize the library before running tests
    SignalClient.initialize();
  });

  group('SignalClient', () {
    test('initialize should not throw', () {
      expect(() => SignalClient.initialize(), returnsNormally);
    });

    test('getVersion returns version string', () {
      final version = SignalClient.getVersion();
      expect(version, isNotEmpty);
      expect(version, contains('.'));
    });

    test('generateRandomBytes generates bytes of correct length', () {
      final bytes = SignalClient.generateRandomBytes(32);
      expect(bytes.length, equals(32));
    });

    test('generateRandomBytes generates different values', () {
      final bytes1 = SignalClient.generateRandomBytes(32);
      final bytes2 = SignalClient.generateRandomBytes(32);
      expect(bytes1, isNot(equals(bytes2)));
    });
  });

  group('ProtocolAddress', () {
    test('creates valid address', () {
      final address = ProtocolAddress('alice', 1);
      expect(address.name, equals('alice'));
      expect(address.deviceId, equals(1));
      address.dispose();
    });

    test('throws on empty name', () {
      expect(
        () => ProtocolAddress('', 1),
        throwsA(isA<SignalException>()),
      );
    });

    test('throws on negative device ID', () {
      expect(
        () => ProtocolAddress('alice', -1),
        throwsA(isA<SignalException>()),
      );
    });

    test('toString returns formatted string', () {
      final address = ProtocolAddress('alice', 1);
      expect(address.toString(), equals('alice:1'));
      address.dispose();
    });

    test('equality works correctly', () {
      final address1 = ProtocolAddress('alice', 1);
      final address2 = ProtocolAddress('alice', 1);
      final address3 = ProtocolAddress('bob', 1);

      expect(address1, equals(address2));
      expect(address1, isNot(equals(address3)));

      address1.dispose();
      address2.dispose();
      address3.dispose();
    });
  });

  group('PrivateKey and PublicKey', () {
    test('generates new private key', () {
      final privateKey = PrivateKey.generate();
      expect(privateKey, isNotNull);
      privateKey.dispose();
    });

    test('gets public key from private key', () {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();
      expect(publicKey, isNotNull);
      privateKey.dispose();
      publicKey.dispose();
    });

    test('serializes and deserializes private key', () {
      final privateKey1 = PrivateKey.generate();
      final serialized = privateKey1.serialize();
      expect(serialized.length, greaterThan(0));

      final privateKey2 = PrivateKey.deserialize(serialized);
      expect(privateKey2, isNotNull);

      privateKey1.dispose();
      privateKey2.dispose();
    });

    test('serializes and deserializes public key', () {
      final privateKey = PrivateKey.generate();
      final publicKey1 = privateKey.getPublicKey();
      final serialized = publicKey1.serialize();
      expect(serialized.length, greaterThan(0));

      final publicKey2 = PublicKey.deserialize(serialized);
      expect(publicKey2, isNotNull);

      privateKey.dispose();
      publicKey1.dispose();
      publicKey2.dispose();
    });

    test('signs and verifies message', () {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);

      final signature = privateKey.sign(message);
      expect(signature.length, greaterThan(0));

      final isValid = publicKey.verify(message, signature);
      expect(isValid, isTrue);

      privateKey.dispose();
      publicKey.dispose();
    });

    test('detects invalid signature', () {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);
      final badSignature = Uint8List(64);

      final isValid = publicKey.verify(message, badSignature);
      expect(isValid, isFalse);

      privateKey.dispose();
      publicKey.dispose();
    });

    test('computes ECDH agreement', () {
      final privateKey1 = PrivateKey.generate();
      final privateKey2 = PrivateKey.generate();
      final publicKey1 = privateKey1.getPublicKey();
      final publicKey2 = privateKey2.getPublicKey();

      final secret1 = privateKey1.agree(publicKey2);
      final secret2 = privateKey2.agree(publicKey1);

      expect(secret1, equals(secret2));

      privateKey1.dispose();
      privateKey2.dispose();
      publicKey1.dispose();
      publicKey2.dispose();
    });

    test('public key equality works', () {
      final privateKey = PrivateKey.generate();
      final publicKey1 = privateKey.getPublicKey();
      final bytes = publicKey1.serialize();
      final publicKey2 = PublicKey.deserialize(bytes);

      expect(publicKey1, equals(publicKey2));

      privateKey.dispose();
      publicKey1.dispose();
      publicKey2.dispose();
    });
  });

  group('IdentityKey', () {
    test('creates from public key', () {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();
      final identityKey = IdentityKey(publicKey);

      expect(identityKey, isNotNull);
      expect(identityKey.bytes.length, greaterThan(0));

      identityKey.dispose();
      privateKey.dispose();
    });

    test('creates from bytes', () {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();
      final bytes = publicKey.serialize();

      final identityKey = IdentityKey.fromBytes(bytes);
      expect(identityKey, isNotNull);

      identityKey.dispose();
      privateKey.dispose();
      publicKey.dispose();
    });

    test('toHexString returns valid hex', () {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();
      final identityKey = IdentityKey(publicKey);

      final hex = identityKey.toHexString();
      expect(hex, matches(RegExp(r'^[0-9a-f]+$')));

      identityKey.dispose();
      privateKey.dispose();
    });

    test('verifies signature', () {
      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();
      final identityKey = IdentityKey(publicKey);
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);

      final signature = privateKey.sign(message);
      final isValid = identityKey.verify(message, signature);
      expect(isValid, isTrue);

      identityKey.dispose();
      privateKey.dispose();
    });
  });

  group('IdentityKeyPair', () {
    test('generates new key pair', () {
      final keyPair = IdentityKeyPair.generate();
      expect(keyPair, isNotNull);
      expect(keyPair.publicKey, isNotNull);
      expect(keyPair.privateKey, isNotNull);
      keyPair.dispose();
    });

    test('serializes and deserializes key pair', () {
      final keyPair1 = IdentityKeyPair.generate();
      final serialized = keyPair1.serialize();
      expect(serialized.length, greaterThan(0));

      final keyPair2 = IdentityKeyPair.deserialize(serialized);
      expect(keyPair2, isNotNull);

      // Verify the keys are the same
      final publicKey1Bytes = keyPair1.publicKey.bytes;
      final publicKey2Bytes = keyPair2.publicKey.bytes;
      expect(publicKey1Bytes, equals(publicKey2Bytes));

      keyPair1.dispose();
      keyPair2.dispose();
    });

    test('can sign and verify with key pair', () {
      final keyPair = IdentityKeyPair.generate();
      final message = Uint8List.fromList([1, 2, 3, 4, 5]);

      final signature = keyPair.privateKey.sign(message);
      final isValid = keyPair.publicKey.verify(message, signature);
      expect(isValid, isTrue);

      keyPair.dispose();
    });
  });

  group('SignalException', () {
    test('formats message correctly', () {
      final ex = SignalException('test error');
      expect(ex.toString(), contains('test error'));
    });

    test('includes code when provided', () {
      final ex = SignalException('test error', code: 42);
      expect(ex.toString(), contains('42'));
    });
  });
}
