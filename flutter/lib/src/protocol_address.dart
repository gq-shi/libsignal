import 'dart:typed_data';
import 'error.dart';

/// Represents a Signal Protocol address (recipient identifier)
class ProtocolAddress {
  /// The name/identifier of the recipient
  final String name;

  /// The device ID
  final int deviceId;

  /// Creates a new ProtocolAddress
  ProtocolAddress(this.name, this.deviceId) {
    if (name.isEmpty) {
      throw SignalException('Address name cannot be empty');
    }
    if (deviceId < 0) {
      throw SignalException('Device ID cannot be negative');
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProtocolAddress &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          deviceId == other.deviceId;

  @override
  int get hashCode => name.hashCode ^ deviceId.hashCode;

  @override
  String toString() => '$name:$deviceId';
}
