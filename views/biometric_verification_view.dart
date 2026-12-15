import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/auth_models.dart';
import '../routes/app_routes.dart';
import '../theme/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/face_scanner_visualizer.dart';

class BiometricVerificationView extends StatefulWidget {
  const BiometricVerificationView({super.key, required this.args});

  final BiometricRouteArgs args;

  @override
  State<BiometricVerificationView> createState() =>
      _BiometricVerificationViewState();
}

class _BiometricVerificationViewState extends State<BiometricVerificationView> {
  bool _navigatedToHome = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _runInitialBiometricCheck();
    });
  }

  Future<void> _runInitialBiometricCheck() async {
    if (!mounted) return;
    final vm = context.read<AuthViewModel>();
    if (!vm.isCodeVerified) {
      Navigator.of(context).pop();
      return;
    }
    final authenticated = await vm.startBiometricVerification();
    if (authenticated && mounted) {
      await _goToHome();
    }
  }

  Future<void> _retryBiometrics() async {
    final vm = context.read<AuthViewModel>();
    final authenticated = await vm.retryBiometricVerification();
    if (authenticated && mounted) {
      await _goToHome();
    }
  }

  Future<void> _continueWithoutBiometrics() async {
    final vm = context.read<AuthViewModel>();
    final authenticated = await vm.continueWithoutBiometrics();
    if (authenticated && mounted) {
      await _goToHome();
    }
  }

  Future<void> _goToHome() async {
    if (_navigatedToHome || !mounted) return;
    _navigatedToHome = true;
    HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 420));
    if (!mounted) return;

    final session = context.read<AuthViewModel>().session;
    if (session == null) return;

    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.home,
      (_) => false,
      arguments: HomeRouteArgs(sessionSummary: session),
    );
  }

  Future<void> _cancelAndReturn() async {
    final vm = context.read<AuthViewModel>();
    await vm.cancelBiometricAndReturnToCode();
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  FaceScannerState _mapScannerState(AuthStage stage) {
    switch (stage) {
      case AuthStage.biometricVerified:
      case AuthStage.authenticated:
        return FaceScannerState.verified;
      case AuthStage.biometricFailed:
        return FaceScannerState.failed;
      case AuthStage.biometricUnavailable:
        return FaceScannerState.unavailable;
      default:
        return FaceScannerState.scanning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final scannerState = _mapScannerState(vm.stage);

    final String heading;
    switch (vm.stage) {
      case AuthStage.biometricVerified:
      case AuthStage.authenticated:
        heading = 'Identidad confirmada';
        break;
      case AuthStage.biometricFailed:
        heading = 'Verificación fallida';
        break;
      case AuthStage.biometricUnavailable:
        heading = 'Biometría no disponible';
        break;
      default:
        heading = widget.args.stepTitle;
    }

    final bool isScanning =
        vm.stage == AuthStage.biometricChecking ||
        vm.stage == AuthStage.biometricScanning;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _cancelAndReturn();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FaceScannerVisualizer(state: scannerState, size: 236),
                          const SizedBox(height: 32),
                          Text(
                            heading,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w500,
                              letterSpacing: -0.3,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 300),
                            child: Text(
                              vm.statusMessage ??
                                  'Mira a la cámara para completar el reconocimiento facial.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                height: 1.45,
                                color: vm.stage == AuthStage.biometricFailed
                                    ? AppColors.error
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          if (isScanning) ...[
                            const SizedBox(height: 22),
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.6,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                SizedBox(width: 10),
                                Text(
                                  'Escaneando rostro...',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (vm.stage == AuthStage.biometricFailed) ...[
                  if (!vm.hasReachedBiometricLimit) ...[
                    FilledButton(
                      key: const Key('biometric_retry_button'),
                      onPressed: _retryBiometrics,
                      child: const Text('Reintentar'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  OutlinedButton(
                    key: const Key('biometric_return_code_button'),
                    onPressed: _cancelAndReturn,
                    child: const Text('Volver al código'),
                  ),
                ] else if (vm.stage == AuthStage.biometricUnavailable) ...[
                  FilledButton(
                    key: const Key('biometric_continue_fallback_button'),
                    onPressed: _continueWithoutBiometrics,
                    child: const Text('Continuar'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    key: const Key('biometric_return_code_button'),
                    onPressed: _cancelAndReturn,
                    child: const Text('Volver al código'),
                  ),
                ] else if (isScanning) ...[
                  OutlinedButton(
                    key: const Key('biometric_cancel_button'),
                    onPressed: _cancelAndReturn,
                    child: const Text('Cancelar'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
