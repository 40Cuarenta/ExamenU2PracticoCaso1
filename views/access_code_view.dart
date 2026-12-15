import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/auth_models.dart';
import '../routes/app_routes.dart';
import '../theme/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../widgets/numeric_keypad.dart';
import '../widgets/passcode_dots.dart';

class AccessCodeView extends StatefulWidget {
  const AccessCodeView({super.key});

  @override
  State<AccessCodeView> createState() => _AccessCodeViewState();
}

class _AccessCodeViewState extends State<AccessCodeView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AuthViewModel>().requestNotificationPermission();
      }
    });
  }

  Future<void> _handleDigit(String digit) async {
    final viewModel = context.read<AuthViewModel>();
    final validated = await viewModel.appendDigit(digit);
    if (!mounted) return;

    if (validated) {
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushNamed(
        AppRoutes.biometric,
        arguments: BiometricRouteArgs(
          codeValidatedAt: DateTime.now(),
          stepTitle: 'Verificación facial',
        ),
      );
    } else if (viewModel.stage == AuthStage.codeError ||
        viewModel.stage == AuthStage.lockedOut) {
      HapticFeedback.heavyImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final isError = vm.stage == AuthStage.codeError || vm.isLockedOut;

    final String title;
    final String subtitle;
    if (vm.isLockedOut) {
      title = 'Acceso bloqueado';
      subtitle =
          vm.statusMessage ?? 'Espera antes de intentar nuevamente.';
    } else if (vm.stage == AuthStage.codeError) {
      title = 'Código incorrecto';
      subtitle =
          vm.statusMessage ??
          'Código de acceso inválido. Intenta nuevamente.';
    } else {
      title = 'Ingresa el código';
      subtitle = 'Introduce tu código de acceso de 6 dígitos';
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  vm.isLockedOut
                      ? Icons.lock_clock_outlined
                      : Icons.lock_outline_rounded,
                  size: 28,
                  color: isError ? AppColors.error : AppColors.textSecondary,
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.3,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 300,
                    minHeight: 40,
                  ),
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: isError
                          ? AppColors.error
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                PasscodeDots(
                  length: AuthViewModel.codeLength,
                  filledCount: vm.enteredLength,
                  isError: isError,
                  shakeTick: vm.errorShakeTick,
                ),
                const SizedBox(height: 36),
                NumericKeypad(
                  enabled: !vm.isLockedOut,
                  hasInput: vm.enteredLength > 0,
                  onDigitPressed: _handleDigit,
                  onDeletePressed: vm.removeLastDigit,
                  onClearPressed: vm.clearCode,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
