// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'native/libsignal_ffi_bindings.dart';
import 'native/ffi_bridge.dart';
import 'error.dart';
import 'identity_key.dart';

/// Represents a Signal Protocol session record.
/// 
/// A session record contains the state necessary for encrypting and decrypting
/// messages with a particular contact device. It includes the current session
/// state as well as archived states from previous sessions.
class SessionRecord {
  final ffi.Pointer<SignalSessionRecord> _ptr;

  SessionRecord._(this._ptr);

  /// Gets the internal native handle.
  /// 
  /// This is used internally for FFI interop with the native library.
  ffi.Pointer<SignalSessionRecord> get nativeHandle => _ptr;

  /// Creates a SessionRecord from a native pointer (internal/FFI use only).
  /// 
  /// This is used by the FFI bridge to wrap native pointers.
  static SessionRecord fromFfiPointer(ffi.Pointer<SignalSessionRecord> ptr) {
    return SessionRecord._(ptr);
  }

  /// Deserializes a session record from bytes.
  /// 
  /// Throws [SignalException] if deserialization fails.
  factory SessionRecord.deserialize(Uint8List bytes) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerSessionRecord>();
      final buffer = arena<SignalBorrowedBuffer>();
      buffer.ref.base = arena<ffi.Uint8>(bytes.length).cast<ffi.UnsignedChar>();
      buffer.ref.base.cast<ffi.Uint8>().asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.length = bytes.length;

      final error = Ffi.instance.signal_session_record_deserialize(
        resultPtr,
        buffer.ref,
      );

      checkError(error);

      final result = SessionRecord._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      return result;
    });
  }

  /// Serializes this session record to bytes.
  /// 
  /// Throws [SignalException] if serialization fails.
  Uint8List serialize() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      final wrapper = calloc<SignalConstPointerSessionRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_session_record_serialize(
        buffer,
        wrapper.ref,
      );

      checkError(error);      calloc.free(wrapper);
      try {
        final result = Uint8List.fromList(
          buffer.ref.base.cast<ffi.Uint8>().asTypedList(buffer.ref.length)
        );
        return result;
      } finally {
        // Free the buffer allocated by Rust
        freeOwnedBuffer(buffer);
      }
    });
  }

  /// Checks if this session has a usable sender chain.
  /// 
  /// [now] - Current timestamp in milliseconds.
  /// 
  /// Returns true if the session has a usable sender chain.
  /// Throws [SignalException] on error.
  bool hasUsableSenderChain(int now) {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Bool>();
      final wrapper = calloc<SignalConstPointerSessionRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_session_record_has_usable_sender_chain(
        resultPtr,
        wrapper.ref,
        now,
      );

      checkError(error);
      calloc.free(wrapper);

      return resultPtr.value;
    });
  }

  /// Archives the current session state.
  /// 
  /// This moves the current session state to archived sessions and
  /// prepares for a new session to be established.
  /// 
  /// Throws [SignalException] on error.
  void archiveCurrentState() {
    final wrapper = calloc<SignalMutPointerSessionRecord>();
    wrapper.ref.raw = _ptr;
    final error = Ffi.instance.signal_session_record_archive_current_state(wrapper.ref);
    checkError(error);
    calloc.free(wrapper);
  }

  /// Gets the remote registration ID from this session.
  /// 
  /// Returns the remote registration ID.
  /// Throws [SignalException] on error.
  int getRemoteRegistrationId() {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerSessionRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_session_record_get_remote_registration_id(
        resultPtr,
        wrapper.ref,
      );

      checkError(error);

      return resultPtr.value;
    });
  }

  /// Checks if the current ratchet key matches the given public key.
  /// 
  /// [key] - The public key to check against.
  /// 
  /// Returns true if the ratchet key matches.
  /// Throws [SignalException] on error.
  bool currentRatchetKeyMatches(PublicKey key) {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Bool>();
      final wrapper = calloc<SignalConstPointerSessionRecord>();
      wrapper.ref.raw = _ptr;
      final keyWrapper = calloc<SignalConstPointerPublicKey>();
      keyWrapper.ref.raw = key.pointer;
      
      final error = Ffi.instance.signal_session_record_current_ratchet_key_matches(
        resultPtr,
        wrapper.ref,
        keyWrapper.ref,
      );

      checkError(error);

      return resultPtr.value;
    });
  }

  /// Gets the internal pointer to the session record.
  /// 
  /// This is used internally for FFI calls.
  ffi.Pointer<SignalSessionRecord> get pointer => _ptr;

  /// Frees the native resources associated with this session record.
  void dispose() {
    final wrapper = calloc<SignalMutPointerSessionRecord>();
    wrapper.ref.raw = _ptr;
    Ffi.instance.signal_session_record_destroy(wrapper.ref);
    calloc.free(wrapper);
  }
}
