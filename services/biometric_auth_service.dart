import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';

import '../models/auth_models.dart';

abstract class BiometricAuthService {
  Future<BiometricAvailability> checkAvailability();
  Future<BiometricCheckResult> authenticate({required bool prefersFace});
  Future<void> cancelAuthentication();
}

class LocalBiometricAuthService implements BiometricAuthService {
  LocalBiometricAuthService({LocalAuthentication? localAuth})
    : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;
  static const MethodChannel _hardwareChannel = MethodChannel(
    'examenp2_caso1/biometric_hardware',
  );

  Future<bool> _deviceHasFaceHardware() async {
    try {
      final result = await _hardwareChannel.invokeMethod<bool>(
        'hasFaceHardware',
      );
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<BiometricAvailability> checkAvailability() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      if (!canCheck && !isSupported) {
        return BiometricAvailability.notSupported;
      }

      final enrolled = await _localAuth.getAvailableBiometrics();
      if (enrolled.isEmpty) {
        return canCheck
            ? BiometricAvailability.notEnrolled
            : BiometricAvailability.notSupported;
      }

      final hasFaceFeature = await _deviceHasFaceHardware();
      if (enrolled.contains(BiometricType.face) || hasFaceFeature) {
        return BiometricAvailability.faceAvailable;
      }
      return BiometricAvailability.deviceBiometricAvailable;
    } on LocalAuthException catch (e) {
      if (e.code == LocalAuthExceptionCode.noBiometricsEnrolled) {
        return BiometricAvailability.notEnrolled;
      }
      return BiometricAvailability.notSupported;
    } on PlatformException {
      return BiometricAvailability.notSupported;
    }
  }

  @override
  Future<BiometricCheckResult> authenticate({required bool prefersFace}) async {
    try {
      final reason = prefersFace
          ? 'Mira a la cámara para confirmar tu identidad mediante reconocimiento facial.'
          : 'Completa la verificación biométrica configurada en tu dispositivo.';

      final ok = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
        authMessages: <AuthMessages>[
          AndroidAuthMessages(
            signInTitle: prefersFace
                ? 'Reconocimiento facial'
                : 'Verificación biométrica',
            signInHint: prefersFace
                ? 'Mira a la cámara para continuar'
                : 'Confirma tu identidad biométrica',
            cancelButton: 'Cancelar',
          ),
        ],
      );

      if (ok) {
        return const BiometricCheckResult(authenticated: true);
      }
      return const BiometricCheckResult(
        authenticated: false,
        errorMessage: 'No se pudo reconocer tu identidad. Intenta nuevamente.',
      );
    } on LocalAuthException catch (e) {
      return _mapException(e);
    } on PlatformException catch (e) {
      return BiometricCheckResult(
        authenticated: false,
        errorMessage:
            e.message ?? 'Error del sistema durante la verificación biométrica.',
      );
    }
  }

  @override
  Future<void> cancelAuthentication() async {
    try {
      await _localAuth.stopAuthentication();
    } catch (_) {
      // Ignoramos si no hay una solicitud activa.
    }
  }

  BiometricCheckResult _mapException(LocalAuthException exception) {
    switch (exception.code) {
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
        return const BiometricCheckResult(
          authenticated: false,
          canceled: true,
          errorMessage: 'Verificación biométrica cancelada.',
        );
      case LocalAuthExceptionCode.timeout:
        return const BiometricCheckResult(
          authenticated: false,
          errorMessage: 'Tiempo agotado al esperar el reconocimiento facial.',
        );
      case LocalAuthExceptionCode.temporaryLockout:
        return const BiometricCheckResult(
          authenticated: false,
          lockedOut: true,
          errorMessage:
              'Biometría bloqueada temporalmente por demasiados intentos fallidos.',
        );
      case LocalAuthExceptionCode.biometricLockout:
        return const BiometricCheckResult(
          authenticated: false,
          lockedOut: true,
          errorMessage:
              'La biometría fue bloqueada por el sistema. Desbloquea el dispositivo primero.',
        );
      case LocalAuthExceptionCode.noBiometricsEnrolled:
        return const BiometricCheckResult(
          authenticated: false,
          errorMessage:
              'No hay datos biométricos registrados en la configuración del dispositivo.',
        );
      case LocalAuthExceptionCode.noBiometricHardware:
      case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
        return const BiometricCheckResult(
          authenticated: false,
          errorMessage:
              'El sensor biométrico no está disponible en este momento.',
        );
      default:
        return BiometricCheckResult(
          authenticated: false,
          errorMessage:
              exception.description ??
              'No se pudo completar la autenticación biométrica.',
        );
    }
  }
}
