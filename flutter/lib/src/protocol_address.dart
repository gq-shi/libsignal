import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';

import 'error.dart';
import 'native/ffi_bridge.dart';
import 'native/libsignal_ffi_bindings.dart';

/// Represents a Signal Protocol address (recipient identifier)
class ProtocolAddress {
  ffi.Pointer<SignalProtocolAddress>? _nativeHandle;

  /// The name/identifier of the recipient
  late final String name;

  /// The device ID
  late final int deviceId;

  /// Creates a new ProtocolAddress
  ProtocolAddress(String name, int deviceId) {
    if (name.isEmpty) {
      throw SignalException('Address name cannot be empty');
    }
    if (deviceId < 0) {
      throw SignalException('Device ID cannot be negative');
    }

    this.name = name;
    this.deviceId = deviceId;

    // Create native handle
    final namePtr = name.toNativeUtf8().cast<ffi.Char>();
    final outputPtr = malloc<ffi.Pointer<SignalProtocolAddress>>();

    try {
      final error = Ffi.instance.signal_address_new(outputPtr, namePtr, deviceId);
      checkError(error);
      _nativeHandle = outputPtr.value;
    } finally {
      malloc.free(namePtr);
      malloc.free(outputPtr);
    }
  }

  /// Creates a ProtocolAddress from an existing native handle (internal use)
  ProtocolAddress._fromNativeHandle(this._nativeHandle) {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('Invalid native handle');
    }

    // Get name
    final nameOutPtr = malloc<ffi.Pointer<ffi.Char>>();
    try {
      final error = Ffi.instance.signal_address_get_name(nameOutPtr, _nativeHandle!);
      checkError(error);
      name = nameOutPtr.value.cast<Utf8>().toDartString();
    } finally {
      malloc.free(nameOutPtr);
    }

    // Get device ID
    final deviceIdOutPtr = malloc<ffi.Uint32>();
    try {
      final error =
          Ffi.instance.signal_address_get_device_id(deviceIdOutPtr, _nativeHandle!);
      checkError(error);
      deviceId = deviceIdOutPtr.value;
    } finally {
      malloc.free(deviceIdOutPtr);
    }
  }

  /// Gets the native handle (internal use)
  ffi.Pointer<SignalProtocolAddress> get nativeHandle {
    if (_nativeHandle == null || _nativeHandle == ffi.nullptr) {
      throw SignalException('ProtocolAddress has been disposed');
    }
    return _nativeHandle!;
  }

  /// Disposes the native resources
  void dispose() {
    if (_nativeHandle != null && _nativeHandle != ffi.nullptr) {
      Ffi.instance.signal_address_destroy(_nativeHandle!);
      _nativeHandle = null;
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
