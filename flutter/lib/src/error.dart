/// Exception thrown when a Signal protocol error occurs
class SignalException implements Exception {
  /// The error message
  final String message;

  /// The error code (if available)
  final int? code;

  /// Creates a new SignalException
  SignalException(this.message, {this.code});

  @override
  String toString() {
    if (code != null) {
      return 'SignalException($code): $message';
    }
    return 'SignalException: $message';
  }
}

/// Exception thrown for protocol errors
class SignalProtocolException extends SignalException {
  SignalProtocolException(super.message, {super.code});
}

/// Exception thrown for invalid keys
class InvalidKeyException extends SignalException {
  InvalidKeyException(super.message, {super.code});
}

/// Exception thrown for untrusted identities
class UntrustedIdentityException extends SignalException {
  UntrustedIdentityException(super.message, {super.code});
}
