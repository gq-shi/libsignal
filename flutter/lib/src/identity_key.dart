import 'dart:typed_data';
import 'error.dart';

/// Represents a public or private identity key
class IdentityKey {
  /// The raw key bytes
  final Uint8List bytes;

  /// Creates an IdentityKey from raw bytes
  IdentityKey(this.bytes) {
    if (bytes.isEmpty) {
      throw InvalidKeyException('Identity key cannot be empty');
    }
  }

  /// Creates an IdentityKey from a list of bytes
  factory IdentityKey.fromList(List<int> bytes) {
    return IdentityKey(Uint8List.fromList(bytes));
  }

  /// Returns the key as a hex string
  String toHexString() {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IdentityKey &&
          runtimeType == other.runtimeType &&
          _bytesEqual(bytes, other.bytes);

  bool _bytesEqual(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => bytes.fold(0, (h, b) => h ^ b);

  @override
  String toString() => 'IdentityKey(${toHexString().substring(0, 16)}...)';
}

/// Represents an identity key pair (public and private keys)
class IdentityKeyPair {
  /// The public identity key
  final IdentityKey publicKey;

  /// The private key bytes
  final Uint8List privateKey;

  /// Creates a new IdentityKeyPair
  IdentityKeyPair(this.publicKey, this.privateKey);
}
