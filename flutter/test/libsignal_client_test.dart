import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';

void main() {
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
  });

  group('ProtocolAddress', () {
    test('creates valid address', () {
      final address = ProtocolAddress('alice', 1);
      expect(address.name, equals('alice'));
      expect(address.deviceId, equals(1));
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
    });

    test('equality works correctly', () {
      final address1 = ProtocolAddress('alice', 1);
      final address2 = ProtocolAddress('alice', 1);
      final address3 = ProtocolAddress('bob', 1);

      expect(address1, equals(address2));
      expect(address1, isNot(equals(address3)));
    });
  });

  group('IdentityKey', () {
    test('creates from bytes', () {
      final bytes = List.generate(32, (i) => i);
      final key = IdentityKey.fromList(bytes);
      expect(key.bytes.length, equals(32));
    });

    test('throws on empty bytes', () {
      expect(
        () => IdentityKey.fromList([]),
        throwsA(isA<InvalidKeyException>()),
      );
    });

    test('toHexString returns valid hex', () {
      final bytes = [0x01, 0x02, 0x0F, 0x10];
      final key = IdentityKey.fromList(bytes);
      expect(key.toHexString(), equals('01020f10'));
    });

    test('equality works correctly', () {
      final key1 = IdentityKey.fromList([1, 2, 3]);
      final key2 = IdentityKey.fromList([1, 2, 3]);
      final key3 = IdentityKey.fromList([1, 2, 4]);

      expect(key1, equals(key2));
      expect(key1, isNot(equals(key3)));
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
