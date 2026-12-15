enum AuthStage {
  enteringCode,
  codeError,
  lockedOut,
  biometricChecking,
  biometricScanning,
  biometricFailed,
  biometricUnavailable,
  biometricVerified,
  authenticated,
}

enum BiometricAvailability {
  faceAvailable,
  deviceBiometricAvailable,
  notEnrolled,
  notSupported,
}

class BiometricCheckResult {
  const BiometricCheckResult({
    required this.authenticated,
    this.errorMessage,
    this.canceled = false,
    this.lockedOut = false,
  });

  final bool authenticated;
  final String? errorMessage;
  final bool canceled;
  final bool lockedOut;
}

class SessionSummary {
  const SessionSummary({
    required this.authenticatedAt,
    required this.verifiedWithBiometrics,
    required this.methodLabel,
  });

  final DateTime authenticatedAt;
  final bool verifiedWithBiometrics;
  final String methodLabel;
}
