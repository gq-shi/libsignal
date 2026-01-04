// Copyright 2024 Signal Messenger, LLC.
// SPDX-License-Identifier: AGPL-3.0-only

import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';
import 'protocol_address.dart';
import 'identity_key.dart';
import 'error.dart';

/// A record for sender key group messaging state.
/// 
/// Sender keys enable efficient group messaging by allowing a sender to
/// distribute a symmetric key that all group members can use to decrypt
/// messages from that sender.
class SenderKeyRecord {
  final ffi.Pointer<SignalSenderKeyRecord> _ptr;

  SenderKeyRecord._(this._ptr);

  /// Gets the native handle pointer.
  ffi.Pointer<SignalSenderKeyRecord> get nativeHandle => _ptr;

  /// Creates a SenderKeyRecord from a native pointer.
  static SenderKeyRecord fromPointer(ffi.Pointer<SignalSenderKeyRecord> ptr) {
    return SenderKeyRecord._(ptr);
  }

  /// Deserializes a SenderKeyRecord from bytes.
  factory SenderKeyRecord.deserialize(Uint8List bytes) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerSenderKeyRecord>();
      final buffer = arena<SignalBorrowedBuffer>();
      final bytesPtr = arena<ffi.Uint8>(bytes.length);
      bytesPtr.asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.base = bytesPtr.cast<ffi.UnsignedChar>();
      buffer.ref.length = bytes.length;

      final error = Ffi.instance.signal_sender_key_record_deserialize(
        resultPtr,
        buffer.ref,
      );

      checkError(error);

      final result = SenderKeyRecord._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      return result;
    });
  }

  /// Serializes this record to bytes.
  Uint8List serialize() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      final wrapper = calloc<SignalConstPointerSenderKeyRecord>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_sender_key_record_serialize(
        buffer,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);
      
      try {
        return Uint8List.fromList(
          buffer.ref.base.cast<ffi.Uint8>().asTypedList(buffer.ref.length)
        );
      } finally {
        freeOwnedBuffer(buffer);
      }
    });
  }

  /// Disposes native resources.
  void dispose() {
    final wrapper = calloc<SignalMutPointerSenderKeyRecord>();
    wrapper.ref.raw = _ptr;
    Ffi.instance.signal_sender_key_record_destroy(wrapper.ref);
    calloc.free(wrapper);
  }
}

/// A message used to distribute sender keys for group messaging.
/// 
/// When a user wants to send messages to a group, they first create a
/// SenderKeyDistributionMessage and send it to all group members. This
/// allows members to decrypt subsequent messages from that sender.
class SenderKeyDistributionMessage {
  final ffi.Pointer<SignalSenderKeyDistributionMessage> _ptr;

  SenderKeyDistributionMessage._(this._ptr);

  /// Gets the native handle pointer.
  ffi.Pointer<SignalSenderKeyDistributionMessage> get nativeHandle => _ptr;

  /// Deserializes a SenderKeyDistributionMessage from bytes.
  factory SenderKeyDistributionMessage.deserialize(Uint8List bytes) {
    return using((Arena arena) {
      final resultPtr = calloc<SignalMutPointerSenderKeyDistributionMessage>();
      final buffer = arena<SignalBorrowedBuffer>();
      final bytesPtr = arena<ffi.Uint8>(bytes.length);
      bytesPtr.asTypedList(bytes.length).setAll(0, bytes);
      buffer.ref.base = bytesPtr.cast<ffi.UnsignedChar>();
      buffer.ref.length = bytes.length;

      final error = Ffi.instance.signal_sender_key_distribution_message_deserialize(
        resultPtr,
        buffer.ref,
      );

      checkError(error);

      final result = SenderKeyDistributionMessage._(resultPtr.ref.raw);
      calloc.free(resultPtr);
      return result;
    });
  }

  /// Serializes this message to bytes.
  Uint8List serialize() {
    return using((Arena arena) {
      final buffer = arena<SignalOwnedBuffer>();
      final wrapper = calloc<SignalConstPointerSenderKeyDistributionMessage>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_sender_key_distribution_message_serialize(
        buffer,
        wrapper.ref,
      );

      checkError(error);
      calloc.free(wrapper);
      
      try {
        return Uint8List.fromList(
          buffer.ref.base.cast<ffi.Uint8>().asTypedList(buffer.ref.length)
        );
      } finally {
        freeOwnedBuffer(buffer);
      }
    });
  }

  /// Gets the signature key from this message.
  PublicKey get signatureKey {
    final resultPtr = calloc<SignalMutPointerPublicKey>();
    final wrapper = calloc<SignalConstPointerSenderKeyDistributionMessage>();
    wrapper.ref.raw = _ptr;
    
    try {
      final error = Ffi.instance.signal_sender_key_distribution_message_get_signature_key(
        resultPtr,
        wrapper.ref,
      );
      checkError(error);
      return PublicKey.fromPointer(resultPtr.ref.raw);
    } finally {
      calloc.free(resultPtr);
      calloc.free(wrapper);
    }
  }

  /// Gets the chain ID.
  int get chainId {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerSenderKeyDistributionMessage>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_sender_key_distribution_message_get_chain_id(
        resultPtr,
        wrapper.ref,
      );
      
      checkError(error);
      calloc.free(wrapper);
      return resultPtr.value;
    });
  }

  /// Gets the iteration number.
  int get iteration {
    return using((Arena arena) {
      final resultPtr = arena<ffi.Uint32>();
      final wrapper = calloc<SignalConstPointerSenderKeyDistributionMessage>();
      wrapper.ref.raw = _ptr;
      
      final error = Ffi.instance.signal_sender_key_distribution_message_get_iteration(
        resultPtr,
        wrapper.ref,
      );
      
      checkError(error);
      calloc.free(wrapper);
      return resultPtr.value;
    });
  }

  /// Disposes native resources.
  void dispose() {
    final wrapper = calloc<SignalMutPointerSenderKeyDistributionMessage>();
    wrapper.ref.raw = _ptr;
    Ffi.instance.signal_sender_key_distribution_message_destroy(wrapper.ref);
    calloc.free(wrapper);
  }
}

/// Storage interface for sender keys used in group messaging.
/// 
/// Implementations must store sender key records indexed by
/// (sender address, distribution ID) pairs.
abstract class SenderKeyStore {
  /// Stores a sender key record.
  /// 
  /// [sender] - The address of the sender.
  /// [distributionId] - The UUID identifying the distribution.
  /// [record] - The sender key record to store.
  void storeSenderKey(
    ProtocolAddress sender,
    String distributionId,
    SenderKeyRecord record,
  );

  /// Loads a sender key record.
  /// 
  /// [sender] - The address of the sender.
  /// [distributionId] - The UUID identifying the distribution.
  /// 
  /// Returns the sender key record, or null if not found.
  SenderKeyRecord? loadSenderKey(
    ProtocolAddress sender,
    String distributionId,
  );
}

/// In-memory implementation of SenderKeyStore for testing.
class InMemorySenderKeyStore implements SenderKeyStore {
  final Map<String, Uint8List> _keys = {};

  String _key(ProtocolAddress sender, String distributionId) {
    return '${sender.name}:${sender.deviceId}:$distributionId';
  }

  @override
  void storeSenderKey(
    ProtocolAddress sender,
    String distributionId,
    SenderKeyRecord record,
  ) {
    _keys[_key(sender, distributionId)] = record.serialize();
  }

  @override
  SenderKeyRecord? loadSenderKey(
    ProtocolAddress sender,
    String distributionId,
  ) {
    final bytes = _keys[_key(sender, distributionId)];
    if (bytes == null) return null;
    return SenderKeyRecord.deserialize(bytes);
  }
}
