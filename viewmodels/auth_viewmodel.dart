import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/auth_models.dart';
import '../services/access_code_storage_service.dart';
import '../services/biometric_auth_service.dart';
import '../services/local_notification_service.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({
    required this._storage,
    required this._biometricService,
    required this._notificationService,
    this._lockoutDuration = const Duration(seconds: 30),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const int codeLength = 6;
  static const int maxCodeAttempts = 3;
  static const int maxBiometricAttempts = 3;

  final AccessCodeStorage _storage;
  final BiometricAuthService _biometricService;
  final LocalNotificationService _notificationService;
  final Duration _lockoutDuration;
  final DateTime Function() _clock;

  AuthStage _stage = AuthStage.enteringCode;
  String _enteredCode = '';
  String _registeredCode = SharedPreferencesAccessCodeStorage.defaultAccessCode;
  int _failedCodeAttempts = 0;
  int _failedBiometricAttempts = 0;
  int _lockoutRemainingSeconds = 0;
  int _errorShakeTick = 0;
  String? _statusMessage;
  BiometricAvailability? _biometricAvailability;
  SessionSummary? _session;
  bool _codeVerified = false;
  bool _isInitialized = false;
  bool _permissionRequested = false;
  bool _isBiometricBusy = false;
  Timer? _lockoutTimer;

  AuthStage get stage => _stage;
  int get enteredLength => _enteredCode.length;
  int get failedCodeAttempts => _failedCodeAttempts;
  int get lockoutRemainingSeconds => _lockoutRemainingSeconds;
  int get errorShakeTick => _errorShakeTick;
  String? get statusMessage => _statusMessage;
  SessionSummary? get session => _session;
  bool get isCodeVerified => _codeVerified;
  bool get isLockedOut => _stage == AuthStage.lockedOut;
  bool get hasReachedBiometricLimit =>
      _failedBiometricAttempts >= maxBiometricAttempts;
  bool get prefersFace =>
      _biometricAvailability == BiometricAvailability.faceAvailable;

  Future<void> initialize() async {
    if (_isInitialized) return;
    _registeredCode = await _storage.getRegisteredCode();
    try {
      await _notificationService.initialize();
    } catch (_) {
      // Ignorado en entornos de prueba.
    }
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> requestNotificationPermission() async {
    if (_permissionRequested) return;
    _permissionRequested = true;
    await _notificationService.requestPermission();
  }

  Future<bool> appendDigit(String digit) async {
    if (isLockedOut || _enteredCode.length >= codeLength) {
      return false;
    }
    if (digit.length != 1 || int.tryParse(digit) == null) {
      return false;
    }

    if (_stage == AuthStage.codeError) {
      _stage = AuthStage.enteringCode;
      _statusMessage = null;
    }

    _enteredCode = '$_enteredCode$digit';
    notifyListeners();

    if (_enteredCode.length == codeLength) {
      return _validateEnteredCode();
    }
    return false;
  }

  void removeLastDigit() {
    if (isLockedOut || _enteredCode.isEmpty) return;
    _enteredCode = _enteredCode.substring(0, _enteredCode.length - 1);
    notifyListeners();
  }

  void clearCode() {
    if (isLockedOut) return;
    _enteredCode = '';
    if (_stage == AuthStage.codeError) {
      _stage = AuthStage.enteringCode;
      _statusMessage = null;
    }
    notifyListeners();
  }

  Future<bool> _validateEnteredCode() async {
    if (!_isInitialized) {
      await initialize();
    }

    if (_enteredCode == _registeredCode) {
      _codeVerified = true;
      _failedCodeAttempts = 0;
      _failedBiometricAttempts = 0;
      _stage = AuthStage.biometricChecking;
      _statusMessage = 'Código validado. Verificando biometría...';
      notifyListeners();
      return true;
    }

    _failedCodeAttempts += 1;
    _errorShakeTick += 1;
    _enteredCode = '';

    if (_failedCodeAttempts >= maxCodeAttempts) {
      _startLockout();
    } else {
      _stage = AuthStage.codeError;
      _statusMessage =
          'Código de acceso inválido. Intenta nuevamente '
          '(Intento $_failedCodeAttempts de $maxCodeAttempts)';
      notifyListeners();
    }
    return false;
  }

  void _startLockout() {
    _lockoutTimer?.cancel();
    _lockoutRemainingSeconds = _lockoutDuration.inSeconds.clamp(1, 3600);
    _stage = AuthStage.lockedOut;
    _statusMessage =
        'Demasiados intentos fallidos. Espera $_lockoutRemainingSeconds s.';
    notifyListeners();

    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _lockoutRemainingSeconds -= 1;
      if (_lockoutRemainingSeconds <= 0) {
        timer.cancel();
        _failedCodeAttempts = 0;
        _lockoutRemainingSeconds = 0;
        _stage = AuthStage.enteringCode;
        _statusMessage = null;
      } else {
        _statusMessage =
            'Demasiados intentos fallidos. Espera $_lockoutRemainingSeconds s.';
      }
      notifyListeners();
    });
  }

  Future<bool> startBiometricVerification() async {
    if (!_codeVerified || _isBiometricBusy) {
      return false;
    }
    _isBiometricBusy = true;
    _stage = AuthStage.biometricChecking;
    _statusMessage = 'Comprobando reconocimiento facial...';
    notifyListeners();

    final availability = await _biometricService.checkAvailability();
    _biometricAvailability = availability;

    if (availability == BiometricAvailability.notEnrolled ||
        availability == BiometricAvailability.notSupported) {
      _isBiometricBusy = false;
      _stage = AuthStage.biometricUnavailable;
      _statusMessage = availability == BiometricAvailability.notEnrolled
          ? 'No hay reconocimiento facial ni biometría configurada en el dispositivo.'
          : 'Este dispositivo no admite reconocimiento facial.';
      notifyListeners();
      return false;
    }

    _isBiometricBusy = false;
    return retryBiometricVerification();
  }

  Future<bool> retryBiometricVerification() async {
    if (!_codeVerified || _isBiometricBusy || hasReachedBiometricLimit) {
      return false;
    }

    _isBiometricBusy = true;
    _stage = AuthStage.biometricScanning;
    _statusMessage = prefersFace
        ? 'Mira a la cámara para completar el reconocimiento facial.'
        : 'Completa la verificación biométrica del dispositivo.';
    notifyListeners();

    final result = await _biometricService.authenticate(
      prefersFace: prefersFace,
    );
    _isBiometricBusy = false;

    if (!_codeVerified) {
      return false;
    }

    if (result.authenticated) {
      _stage = AuthStage.biometricVerified;
      _statusMessage = 'Verificación biométrica exitosa.';
      notifyListeners();

      await _completeAuthentication(
        verifiedWithBiometrics: true,
        methodLabel: prefersFace
            ? 'Código y reconocimiento facial'
            : 'Código y biometría',
      );
      return true;
    }

    _failedBiometricAttempts += 1;
    _stage = AuthStage.biometricFailed;
    final error =
        result.errorMessage ?? 'No se pudo completar la verificación.';
    if (result.lockedOut || hasReachedBiometricLimit) {
      _failedBiometricAttempts = maxBiometricAttempts;
      _statusMessage = '$error Vuelve a ingresar tu código.';
    } else {
      _statusMessage =
          '$error (Intento $_failedBiometricAttempts de $maxBiometricAttempts)';
    }
    notifyListeners();
    return false;
  }

  Future<bool> continueWithoutBiometrics() async {
    if (!_codeVerified || _stage != AuthStage.biometricUnavailable) {
      return false;
    }

    await _completeAuthentication(
      verifiedWithBiometrics: false,
      methodLabel: 'Código de acceso',
    );
    return true;
  }

  Future<void> _completeAuthentication({
    required bool verifiedWithBiometrics,
    required String methodLabel,
  }) async {
    await _notificationService.showLoginSuccessNotification();

    _session = SessionSummary(
      authenticatedAt: _clock(),
      verifiedWithBiometrics: verifiedWithBiometrics,
      methodLabel: methodLabel,
    );
    _stage = AuthStage.authenticated;
    _statusMessage = LocalNotificationService.loginSuccessBody;
    notifyListeners();
  }

  Future<void> cancelBiometricAndReturnToCode() async {
    await _biometricService.cancelAuthentication();
    _isBiometricBusy = false;
    _codeVerified = false;
    _enteredCode = '';
    _failedBiometricAttempts = 0;
    _biometricAvailability = null;
    _stage = AuthStage.enteringCode;
    _statusMessage = null;
    notifyListeners();
  }

  Future<void> logout() async {
    await _biometricService.cancelAuthentication();
    _lockoutTimer?.cancel();
    _isBiometricBusy = false;
    _session = null;
    _codeVerified = false;
    _enteredCode = '';
    _failedCodeAttempts = 0;
    _failedBiometricAttempts = 0;
    _lockoutRemainingSeconds = 0;
    _biometricAvailability = null;
    _stage = AuthStage.enteringCode;
    _statusMessage = null;
    notifyListeners();
  }

  Future<String?> updateRegisteredCode({
    required String currentCode,
    required String newCode,
    required String confirmCode,
  }) async {
    if (currentCode != _registeredCode) {
      return 'El código actual es incorrecto.';
    }
    if (!RegExp(r'^\d{6}$').hasMatch(newCode)) {
      return 'El nuevo código debe tener exactamente 6 dígitos.';
    }
    if (newCode != confirmCode) {
      return 'Los códigos nuevos no coinciden.';
    }
    if (newCode == currentCode) {
      return 'El nuevo código debe ser distinto al actual.';
    }

    await _storage.saveRegisteredCode(newCode);
    _registeredCode = newCode;
    notifyListeners();
    return null;
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    super.dispose();
  }
}
