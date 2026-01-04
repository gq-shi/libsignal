import 'dart:ffi' as ffi;
import 'dart:io';

/// Loads the native libsignal library
class LibSignalFfi {
  static ffi.DynamicLibrary? _dylib;

  /// Get the loaded dynamic library
  static ffi.DynamicLibrary get dylib {
    if (_dylib != null) {
      return _dylib!;
    }

    if (Platform.isAndroid) {
      _dylib = ffi.DynamicLibrary.open('libsignal_ffi.so');
    } else if (Platform.isIOS) {
      _dylib = ffi.DynamicLibrary.process();
    } else if (Platform.isMacOS) {
      // Try to load from the bin/macos directory first (for local development/testing)
      final packageRoot = Directory.current.path;
      final localPath = '$packageRoot/bin/macos/libsignal_ffi.dylib';
      if (File(localPath).existsSync()) {
        _dylib = ffi.DynamicLibrary.open(localPath);
      } else {
        // Fall back to system library search
        _dylib = ffi.DynamicLibrary.open('libsignal_ffi.dylib');
      }
    } else if (Platform.isLinux) {
      _dylib = ffi.DynamicLibrary.open('libsignal_ffi.so');
    } else if (Platform.isWindows) {
      _dylib = ffi.DynamicLibrary.open('signal_ffi.dll');
    } else {
      throw UnsupportedError('Unsupported platform: ${Platform.operatingSystem}');
    }

    return _dylib!;
  }
}
