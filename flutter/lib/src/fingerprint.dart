// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';
import 'identity_key.dart';
import 'error.dart';

/// A displayable fingerprint string.
/// 
/// This is a human-readable representation of the fingerprint that can be
/// displayed to users for verification. It consists of 60 digits arranged
/// in 12 groups of 5 digits each.
class DisplayableFingerprint {
  /// The formatted fingerprint string (60 digits).
  final String formatted;

  DisplayableFingerprint._(this.formatted);

  @override
  String toString() => formatted;
}

/// A scannable fingerprint encoding.
/// 
/// This is a binary representation of the fingerprint that can be encoded
/// as a QR code for scanning and verification.
class ScannableFingerprint {
  /// The raw encoding bytes.
  final Uint8List encoding;

  ScannableFingerprint._(this.encoding);

  /// Compares this fingerprint against another fingerprint encoding.
  /// 
  /// Returns `true` if this fingerprint matches `other`, `false` if not.
  /// 
  /// Throws [SignalException] if `other` is not a valid fingerprint encoding,
  /// or if it uses an incompatible encoding version.
  bool compare(Uint8List other) {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Bool>();
      
      // Setup encoding buffer
      final encodingBuffer = arena<SignalBorrowedBuffer>();
      final encodingPtr = arena<ffi.Uint8>(encoding.length);
      encodingPtr.asTypedList(encoding.length).setAll(0, encoding);
      encodingBuffer.ref.base = encodingPtr.cast<ffi.UnsignedChar>();
      encodingBuffer.ref.length = encoding.length;
      
      // Setup other buffer
      final otherBuffer = arena<SignalBorrowedBuffer>();
      final otherPtr = arena<ffi.Uint8>(other.length);
      otherPtr.asTypedList(other.length).setAll(0, other);
      otherBuffer.ref.base = otherPtr.cast<ffi.UnsignedChar>();
      otherBuffer.ref.length = other.length;
      
      final error = Ffi.instance.signal_fingerprint_compare(
        resultPtr,
        encodingBuffer.ref,
        otherBuffer.ref,
      );
      
      checkError(error);
      return resultPtr.value;
    });
  }
}

/// A fingerprint for verifying identity keys.
/// 
/// A fingerprint combines both a displayable string for human verification
/// and a scannable encoding for QR code verification.
class Fingerprint {
  /// The scannable fingerprint encoding.
  final ScannableFingerprint scannable;
  
  /// The displayable fingerprint string.
  final DisplayableFingerprint displayable;

  Fingerprint._({
    required this.displayable,
    required this.scannable,
  });
}

/// Generator for numeric fingerprints.
/// 
/// Creates fingerprints that can be used to verify identity keys between
/// two parties. The fingerprints are stable: the same keys and identifiers
/// will always produce the same fingerprint.
/// 
/// Usage:
/// ```dart
/// final generator = NumericFingerprintGenerator(iterations: 5200);
/// final fingerprint = generator.create(
///   version: 1,
///   localIdentifier: utf8.encode('+14151111111'),
///   localKey: myIdentityKey.publicKey,
///   remoteIdentifier: utf8.encode('+14152222222'),
///   remoteKey: theirIdentityKey.publicKey,
/// );
/// 
/// // Display to user
/// print(fingerprint.displayable.formatted);
/// 
/// // Or compare scannable fingerprints
/// final matches = fingerprint.scannable.compare(scannedData);
/// ```
class NumericFingerprintGenerator {
  /// The number of iterations for fingerprint generation.
  /// 
  /// Higher values provide more security but take longer to compute.
  /// The Signal apps use 5200 iterations.
  final int iterations;

  /// Creates a new fingerprint generator with the specified iteration count.
  NumericFingerprintGenerator({required this.iterations});

  /// Creates a fingerprint from local and remote identity information.
  /// 
  /// [version] - The fingerprint version (typically 1).
  /// [localIdentifier] - The local user's stable identifier (e.g., phone number).
  /// [localKey] - The local user's identity public key.
  /// [remoteIdentifier] - The remote user's stable identifier.
  /// [remoteKey] - The remote user's identity public key.
  /// 
  /// Returns a [Fingerprint] containing both displayable and scannable formats.
  /// 
  /// Throws [SignalException] on error.
  Fingerprint create({
    required int version,
    required Uint8List localIdentifier,
    required PublicKey localKey,
    required Uint8List remoteIdentifier,
    required PublicKey remoteKey,
  }) {
    return using((Arena arena) {
      final fingerprintPtr = arena<SignalMutPointerFingerprint>();
      
      // Setup local identifier buffer
      final localIdBuffer = arena<SignalBorrowedBuffer>();
      final localIdPtr = arena<ffi.Uint8>(localIdentifier.length);
      localIdPtr.asTypedList(localIdentifier.length).setAll(0, localIdentifier);
      localIdBuffer.ref.base = localIdPtr.cast<ffi.UnsignedChar>();
      localIdBuffer.ref.length = localIdentifier.length;
      
      // Setup remote identifier buffer
      final remoteIdBuffer = arena<SignalBorrowedBuffer>();
      final remoteIdPtr = arena<ffi.Uint8>(remoteIdentifier.length);
      remoteIdPtr.asTypedList(remoteIdentifier.length).setAll(0, remoteIdentifier);
      remoteIdBuffer.ref.base = remoteIdPtr.cast<ffi.UnsignedChar>();
      remoteIdBuffer.ref.length = remoteIdentifier.length;
      
      // Setup key wrappers
      final localKeyWrapper = calloc<SignalConstPointerPublicKey>();
      localKeyWrapper.ref.raw = localKey.nativeHandle;
      
      final remoteKeyWrapper = calloc<SignalConstPointerPublicKey>();
      remoteKeyWrapper.ref.raw = remoteKey.nativeHandle;
      
      try {
        // Create fingerprint
        final error = Ffi.instance.signal_fingerprint_new(
          fingerprintPtr,
          iterations,
          version,
          localIdBuffer.ref,
          localKeyWrapper.ref,
          remoteIdBuffer.ref,
          remoteKeyWrapper.ref,
        );
        
        checkError(error);
        
        final fingerprintHandle = fingerprintPtr.ref.raw;
        
        // Get display string
        final displayStringPtr = calloc<ffi.Pointer<ffi.Char>>();
        final displayWrapper = calloc<SignalConstPointerFingerprint>();
        displayWrapper.ref.raw = fingerprintHandle;
        
        final displayError = Ffi.instance.signal_fingerprint_display_string(
          displayStringPtr,
          displayWrapper.ref,
        );
        
        checkError(displayError);
        
        final displayString = displayStringPtr.value.cast<Utf8>().toDartString();
        calloc.free(displayStringPtr.value);
        calloc.free(displayStringPtr);
        calloc.free(displayWrapper);
        
        // Get scannable encoding
        final scannableBuffer = calloc<SignalOwnedBuffer>();
        final scannableWrapper = calloc<SignalConstPointerFingerprint>();
        scannableWrapper.ref.raw = fingerprintHandle;
        
        final scannableError = Ffi.instance.signal_fingerprint_scannable_encoding(
          scannableBuffer,
          scannableWrapper.ref,
        );
        
        checkError(scannableError);
        
        final scannableData = Uint8List.fromList(
          scannableBuffer.ref.base.cast<ffi.Uint8>().asTypedList(scannableBuffer.ref.length)
        );
        
        // Free scannable buffer
        if (scannableBuffer.ref.base != ffi.nullptr) {
          Ffi.instance.signal_free_buffer(
            scannableBuffer.ref.base,
            scannableBuffer.ref.length,
          );
        }
        calloc.free(scannableBuffer);
        calloc.free(scannableWrapper);
        
        // Destroy fingerprint handle
        final destroyWrapper = calloc<SignalMutPointerFingerprint>();
        destroyWrapper.ref.raw = fingerprintHandle;
        Ffi.instance.signal_fingerprint_destroy(destroyWrapper.ref);
        calloc.free(destroyWrapper);
        
        return Fingerprint._(
          displayable: DisplayableFingerprint._(displayString),
          scannable: ScannableFingerprint._(scannableData),
        );
      } finally {
        calloc.free(localKeyWrapper);
        calloc.free(remoteKeyWrapper);
      }
    });
  }
}
