import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  group('Fingerprint', () {
    test('NumericFingerprintGenerator creates displayable fingerprint', () {
      final aliceIdentity = IdentityKeyPair.generate();
      final bobIdentity = IdentityKeyPair.generate();
      
      final generator = NumericFingerprintGenerator(iterations: 1024);
      
      final fingerprint = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14151111111'),
        localKey: aliceIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14152222222'),
        remoteKey: bobIdentity.publicKey.publicKey,
      );
      
      // Displayable fingerprint should be 60 digits
      expect(fingerprint.displayable.formatted.length, equals(60));
      expect(fingerprint.displayable.formatted, matches(RegExp(r'^\d{60}$')));
      
      // Scannable fingerprint should have data
      expect(fingerprint.scannable.encoding.isNotEmpty, isTrue);
      
      print('Displayable fingerprint: ${fingerprint.displayable.formatted}');
      print('Scannable fingerprint length: ${fingerprint.scannable.encoding.length} bytes');
    });

    test('Same keys produce same fingerprint', () {
      final aliceIdentity = IdentityKeyPair.generate();
      final bobIdentity = IdentityKeyPair.generate();
      
      final generator = NumericFingerprintGenerator(iterations: 1024);
      
      final fingerprint1 = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14151111111'),
        localKey: aliceIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14152222222'),
        remoteKey: bobIdentity.publicKey.publicKey,
      );
      
      final fingerprint2 = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14151111111'),
        localKey: aliceIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14152222222'),
        remoteKey: bobIdentity.publicKey.publicKey,
      );
      
      expect(fingerprint1.displayable.formatted, equals(fingerprint2.displayable.formatted));
    });

    test('Fingerprints are symmetric', () {
      final aliceIdentity = IdentityKeyPair.generate();
      final bobIdentity = IdentityKeyPair.generate();
      
      final generator = NumericFingerprintGenerator(iterations: 1024);
      
      // Alice's view
      final aliceFingerprint = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14151111111'),
        localKey: aliceIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14152222222'),
        remoteKey: bobIdentity.publicKey.publicKey,
      );
      
      // Bob's view
      final bobFingerprint = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14152222222'),
        localKey: bobIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14151111111'),
        remoteKey: aliceIdentity.publicKey.publicKey,
      );
      
      // Both should see the same displayable fingerprint
      expect(aliceFingerprint.displayable.formatted, equals(bobFingerprint.displayable.formatted));
      
      print('Alice sees: ${aliceFingerprint.displayable.formatted}');
      print('Bob sees: ${bobFingerprint.displayable.formatted}');
    });

    test('Scannable fingerprints can be compared', () {
      final aliceIdentity = IdentityKeyPair.generate();
      final bobIdentity = IdentityKeyPair.generate();
      
      final generator = NumericFingerprintGenerator(iterations: 1024);
      
      final aliceFingerprint = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14151111111'),
        localKey: aliceIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14152222222'),
        remoteKey: bobIdentity.publicKey.publicKey,
      );
      
      final bobFingerprint = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14152222222'),
        localKey: bobIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14151111111'),
        remoteKey: aliceIdentity.publicKey.publicKey,
      );
      
      // Alice scans Bob's QR code
      final aliceVerifies = aliceFingerprint.scannable.compare(bobFingerprint.scannable.encoding);
      expect(aliceVerifies, isTrue);
      
      // Bob scans Alice's QR code
      final bobVerifies = bobFingerprint.scannable.compare(aliceFingerprint.scannable.encoding);
      expect(bobVerifies, isTrue);
    });

    test('Different keys produce different fingerprints', () {
      final aliceIdentity = IdentityKeyPair.generate();
      final bobIdentity = IdentityKeyPair.generate();
      final eveIdentity = IdentityKeyPair.generate();
      
      final generator = NumericFingerprintGenerator(iterations: 1024);
      
      final fingerprint1 = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14151111111'),
        localKey: aliceIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14152222222'),
        remoteKey: bobIdentity.publicKey.publicKey,
      );
      
      final fingerprint2 = generator.create(
        version: 1,
        localIdentifier: utf8.encode('+14151111111'),
        localKey: aliceIdentity.publicKey.publicKey,
        remoteIdentifier: utf8.encode('+14152222222'),
        remoteKey: eveIdentity.publicKey.publicKey, // Different key!
      );
      
      // Fingerprints should be different
      expect(fingerprint1.displayable.formatted, isNot(equals(fingerprint2.displayable.formatted)));
      
      // Scannable comparison should fail
      final mismatch = fingerprint1.scannable.compare(fingerprint2.scannable.encoding);
      expect(mismatch, isFalse);
    });
  });
}
