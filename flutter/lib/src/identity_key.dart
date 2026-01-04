import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'error.dart';
import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';

/// Represents a public key
class PublicKey {
  ffi.Pointer<SignalPublicKey>? _nativeHandle;
  Uint8List? _cachedBytes;

  /// Creates a PublicKey from an existing native handle (internal use)
  PublicKey._fromNativeHandle(this._nativeHandle) {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw InvalidKeyException('Invalid native handle');
    }
  }

  /// Creates a PublicKey from a native pointer (public factory)
  static PublicKey fromPointer(ffi.Pointer<SignalPublicKey> ptr) {
    return PublicKey._fromNativeHandle(ptr);
  }

  /// Deserializes a PublicKey from bytes
  factory PublicKey.deserialize(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw InvalidKeyException('Public key bytes cannot be empty');
    }

    final outputPtr = malloc<SignalMutPointerPublicKey>();
    final buffer = malloc<SignalBorrowedBuffer>();
    final bytesPtr = malloc<ffi.Uint8>(bytes.length);

    try {
      bytesPtr.asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.base = bytesPtr.cast<ffi.UnsignedChar>();
      buffer.ref.length = bytes.length;
      final error =
          Ffi.instance.signal_publickey_deserialize(outputPtr, buffer.ref);
      checkError(error);
      return PublicKey._fromNativeHandle(outputPtr.ref.raw);
    } finally {
      malloc.free(bytesPtr);
      malloc.free(buffer);
      malloc.free(outputPtr);
    }
  }

  /// Serializes the public key to bytes
  Uint8List serialize() {
    if (_cachedBytes != null) {
      return _cachedBytes!;
    }

    final bufferPtr = malloc<SignalOwnedBuffer>();
    final wrapper = malloc<SignalConstPointerPublicKey>();
    wrapper.ref.raw = nativeHandle;
    try {
      final error = Ffi.instance.signal_publickey_serialize(bufferPtr, wrapper.ref);
      checkError(error);

      final buffer = bufferPtr.ref;
      final bytes = buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length);
      _cachedBytes = Uint8List.fromList(bytes);

      return _cachedBytes!;
    } finally {
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
      malloc.free(wrapper);
    }
  }

  /// Verifies a signature over a message
  bool verify(Uint8List message, Uint8List signature) {
    final resultPtr = malloc<ffi.Bool>();
    final messageBufferPtr = malloc<SignalBorrowedBuffer>();
    final signatureBufferPtr = malloc<SignalBorrowedBuffer>();
    
    final messagePtr = malloc<ffi.Uint8>(message.length);
    final sigPtr = malloc<ffi.Uint8>(signature.length);

    try {
      // Copy data to native memory
      messagePtr.asTypedList(message.length).setAll(0, message);
      sigPtr.asTypedList(signature.length).setAll(0, signature);

      // Setup borrowed buffers
      messageBufferPtr.ref.base = messagePtr.cast<ffi.UnsignedChar>();
      messageBufferPtr.ref.length = message.length;
      signatureBufferPtr.ref.base = sigPtr.cast<ffi.UnsignedChar>();
      signatureBufferPtr.ref.length = signature.length;

      // Call verify with correct signature
      final wrapper = malloc<SignalConstPointerPublicKey>();
      wrapper.ref.raw = nativeHandle;
      final error = Ffi.instance.signal_publickey_verify(
        resultPtr,
        wrapper.ref,
        messageBufferPtr.ref,
        signatureBufferPtr.ref,
      );
      checkError(error);
      malloc.free(wrapper);

      return resultPtr.value;
    } finally {
      malloc.free(resultPtr);
      malloc.free(messageBufferPtr);
      malloc.free(signatureBufferPtr);
      malloc.free(messagePtr);
      malloc.free(sigPtr);
    }
  }

  /// Gets the native handle (internal use)
  ffi.Pointer<SignalPublicKey> get nativeHandle {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('PublicKey has been disposed');
    }
    return _nativeHandle!;
  }

  /// Gets the internal pointer (alias for nativeHandle)
  ffi.Pointer<SignalPublicKey> get pointer => nativeHandle;

  /// Disposes the native resources
  void dispose() {
    if (_nativeHandle != null && _nativeHandle != ffi.nullptr) {
      final wrapper = calloc<SignalMutPointerPublicKey>();
      wrapper.ref.raw = _nativeHandle!;
      Ffi.instance.signal_publickey_destroy(wrapper.ref);
      calloc.free(wrapper);
      _nativeHandle = null;
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PublicKey &&
          runtimeType == other.runtimeType &&
          _bytesEqual(serialize(), other.serialize());

  bool _bytesEqual(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => serialize().fold(0, (h, b) => h ^ b);
}

/// Represents a private key
class PrivateKey {
  ffi.Pointer<SignalPrivateKey>? _nativeHandle;

  /// Creates a PrivateKey from an existing native handle (internal use)
  PrivateKey._fromNativeHandle(this._nativeHandle) {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw InvalidKeyException('Invalid native handle');
    }
  }

  /// Creates a PrivateKey from a native pointer (public factory)
  static PrivateKey fromPointer(ffi.Pointer<SignalPrivateKey> ptr) {
    return PrivateKey._fromNativeHandle(ptr);
  }

  /// Generates a new random private key
  factory PrivateKey.generate() {
    final outputPtr = malloc<SignalMutPointerPrivateKey>();

    try {
      final error = Ffi.instance.signal_privatekey_generate(outputPtr);
      checkError(error);
      return PrivateKey._fromNativeHandle(outputPtr.ref.raw);
    } finally {
      malloc.free(outputPtr);
    }
  }

  /// Deserializes a PrivateKey from bytes
  factory PrivateKey.deserialize(Uint8List bytes) {
    if (bytes.isEmpty) {
      throw InvalidKeyException('Private key bytes cannot be empty');
    }

    final outputPtr = malloc<SignalMutPointerPrivateKey>();
    final buffer = malloc<SignalBorrowedBuffer>();
    final bytesPtr = malloc<ffi.Uint8>(bytes.length);

    try {
      bytesPtr.asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.base = bytesPtr.cast<ffi.UnsignedChar>();
      buffer.ref.length = bytes.length;
      final error =
          Ffi.instance.signal_privatekey_deserialize(outputPtr, buffer.ref);
      checkError(error);
      return PrivateKey._fromNativeHandle(outputPtr.ref.raw);
    } finally {
      malloc.free(bytesPtr);
      malloc.free(buffer);
      malloc.free(outputPtr);
    }
  }

  /// Serializes the private key to bytes
  Uint8List serialize() {
    final bufferPtr = malloc<SignalOwnedBuffer>();
    final wrapper = malloc<SignalConstPointerPrivateKey>();
    wrapper.ref.raw = nativeHandle;
    try {
      final error = Ffi.instance.signal_privatekey_serialize(bufferPtr, wrapper.ref);
      checkError(error);

      final buffer = bufferPtr.ref;
      final bytes = buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length);
      return Uint8List.fromList(bytes);
    } finally {
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
      malloc.free(wrapper);
    }
  }

  /// Gets the corresponding public key
  PublicKey getPublicKey() {
    final outputPtr = malloc<SignalMutPointerPublicKey>();
    final wrapper = malloc<SignalConstPointerPrivateKey>();
    wrapper.ref.raw = nativeHandle;

    try {
      final error =
          Ffi.instance.signal_privatekey_get_public_key(outputPtr, wrapper.ref);
      checkError(error);
      return PublicKey._fromNativeHandle(outputPtr.ref.raw);
    } finally {
      malloc.free(outputPtr);
      malloc.free(wrapper);
    }
  }
  /// Gets the public key (convenience getter)
  PublicKey get publicKey => getPublicKey();
  /// Signs a message
  Uint8List sign(Uint8List message) {
    final bufferPtr = malloc<SignalOwnedBuffer>();
    final messageBuffer = malloc<SignalBorrowedBuffer>();
    final messagePtr = malloc<ffi.Uint8>(message.length);
    final keyWrapper = malloc<SignalConstPointerPrivateKey>();

    try {
      messagePtr.asTypedList(message.length).setAll(0, message);
      messageBuffer.ref.base = messagePtr.cast<ffi.UnsignedChar>();
      messageBuffer.ref.length = message.length;
      keyWrapper.ref.raw = nativeHandle;
      
      final error = Ffi.instance.signal_privatekey_sign(
        bufferPtr,
        keyWrapper.ref,
        messageBuffer.ref,
      );
      checkError(error);

      final buffer = bufferPtr.ref;
      final signature = buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length);
      return Uint8List.fromList(signature);
    } finally {
      malloc.free(messagePtr);
      malloc.free(messageBuffer);
      malloc.free(keyWrapper);
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
    }
  }

  /// Computes a shared secret with another public key (ECDH)
  Uint8List agree(PublicKey publicKey) {
    final bufferPtr = malloc<SignalOwnedBuffer>();
    final privateKeyWrapper = malloc<SignalConstPointerPrivateKey>();
    final publicKeyWrapper = malloc<SignalConstPointerPublicKey>();

    try {
      privateKeyWrapper.ref.raw = nativeHandle;
      publicKeyWrapper.ref.raw = publicKey.nativeHandle;
      
      final error = Ffi.instance.signal_privatekey_agree(
        bufferPtr,
        privateKeyWrapper.ref,
        publicKeyWrapper.ref,
      );
      checkError(error);

      final buffer = bufferPtr.ref;
      final secret = buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length);
      return Uint8List.fromList(secret);
    } finally {
      malloc.free(privateKeyWrapper);
      malloc.free(publicKeyWrapper);
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
    }
  }

  /// Gets the native handle (internal use)
  ffi.Pointer<SignalPrivateKey> get nativeHandle {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('PrivateKey has been disposed');
    }
    return _nativeHandle!;
  }

  /// Gets the internal pointer (alias for nativeHandle)
  ffi.Pointer<SignalPrivateKey> get pointer => nativeHandle;

  /// Disposes the native resources
  void dispose() {
    if (_nativeHandle != null && _nativeHandle != ffi.nullptr) {
      final wrapper = calloc<SignalMutPointerPrivateKey>();
      wrapper.ref.raw = _nativeHandle!;
      Ffi.instance.signal_privatekey_destroy(wrapper.ref);
      calloc.free(wrapper);
      _nativeHandle = null;
    }
  }
}

/// Represents a public identity key
class IdentityKey {
  final PublicKey publicKey;

  /// Creates an IdentityKey from a PublicKey
  IdentityKey(this.publicKey);

  /// Creates an IdentityKey from raw bytes
  factory IdentityKey.fromBytes(Uint8List bytes) {
    return IdentityKey(PublicKey.deserialize(bytes));
  }

  /// The raw key bytes
  Uint8List get bytes => publicKey.serialize();

  /// Returns the key as a hex string
  String toHexString() {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Verifies a signature
  bool verify(Uint8List message, Uint8List signature) {
    return publicKey.verify(message, signature);
  }

  /// Disposes the native resources
  void dispose() {
    publicKey.dispose();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IdentityKey &&
          runtimeType == other.runtimeType &&
          publicKey == other.publicKey;

  @override
  int get hashCode => publicKey.hashCode;

  @override
  String toString() {
    final hex = toHexString();
    return 'IdentityKey(${hex.length > 16 ? hex.substring(0, 16) : hex}...)';
  }
}

/// Represents an identity key pair (public and private keys)
class IdentityKeyPair {
  /// The public identity key
  final IdentityKey publicKey;

  /// The private key
  final PrivateKey privateKey;

  /// Creates a new IdentityKeyPair
  IdentityKeyPair(this.publicKey, this.privateKey);

  /// Generates a new random identity key pair
  factory IdentityKeyPair.generate() {
    final privateKey = PrivateKey.generate();
    final publicKey = privateKey.getPublicKey();
    return IdentityKeyPair(IdentityKey(publicKey), privateKey);
  }

  /// Serializes the identity key pair
  Uint8List serialize() {
    final bufferPtr = malloc<SignalOwnedBuffer>();
    final publicKeyWrapper = malloc<SignalConstPointerPublicKey>();
    final privateKeyWrapper = malloc<SignalConstPointerPrivateKey>();

    try {
      publicKeyWrapper.ref.raw = publicKey.publicKey.nativeHandle;
      privateKeyWrapper.ref.raw = privateKey.nativeHandle;
      
      final error = Ffi.instance.signal_identitykeypair_serialize(
        bufferPtr,
        publicKeyWrapper.ref,
        privateKeyWrapper.ref,
      );
      checkError(error);

      final buffer = bufferPtr.ref;
      final bytes = buffer.base.cast<ffi.Uint8>().asTypedList(buffer.length);
      return Uint8List.fromList(bytes);
    } finally {
      malloc.free(publicKeyWrapper);
      malloc.free(privateKeyWrapper);
      freeOwnedBuffer(bufferPtr);
      malloc.free(bufferPtr);
    }
  }

  /// Deserializes an identity key pair from bytes
  factory IdentityKeyPair.deserialize(Uint8List bytes) {
    final outputPtr = malloc<SignalPairOfMutPointerPublicKeyMutPointerPrivateKey>();
    final borrowedBuffer = malloc<SignalBorrowedBuffer>();

    try {
      // Setup borrowed buffer
      final bytesPtr = malloc<ffi.Uint8>(bytes.length);
      bytesPtr.asTypedList(bytes.length).setAll(0, bytes);
      
      borrowedBuffer.ref.base = bytesPtr.cast<ffi.UnsignedChar>();
      borrowedBuffer.ref.length = bytes.length;

      final error = Ffi.instance.signal_identitykeypair_deserialize(
        outputPtr,
        borrowedBuffer.ref,
      );
      checkError(error);

      // Extract the pointers from the pair
      final pair = outputPtr.ref;
      final publicKey =
          IdentityKey(PublicKey._fromNativeHandle(pair.first.raw));
      final privateKey = PrivateKey._fromNativeHandle(pair.second.raw);

      return IdentityKeyPair(publicKey, privateKey);
    } finally {
      if (borrowedBuffer.ref.base != ffi.nullptr) {
        malloc.free(borrowedBuffer.ref.base);
      }
      malloc.free(borrowedBuffer);
      malloc.free(outputPtr);
    }
  }

  /// Disposes the native resources
  void dispose() {
    publicKey.dispose();
    privateKey.dispose();
  }
}
