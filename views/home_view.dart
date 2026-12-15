import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/auth_models.dart';
import '../routes/app_routes.dart';
import '../theme/app_theme.dart';
import '../viewmodels/auth_viewmodel.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key, this.args});

  final HomeRouteArgs? args;

  String _formatTime(DateTime dateTime) {
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _handleLogout(BuildContext context) async {
    final vm = context.read<AuthViewModel>();
    final navigator = Navigator.of(context);
    await vm.logout();
    navigator.pushNamedAndRemoveUntil(
      AppRoutes.code,
      (_) => false,
    );
  }

  Future<void> _openChangeCodeSheet(BuildContext context) async {
    final updated = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => const _ChangeCodeSheet(),
    );

    if (updated == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Código de acceso actualizado.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final SessionSummary? summary =
        args?.sessionSummary ?? context.read<AuthViewModel>().session;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.success.withValues(alpha: 0.14),
                          border: Border.all(
                            color: AppColors.success,
                            width: 1.8,
                          ),
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: AppColors.success,
                          size: 34,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Autenticación completada',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Bienvenido a la aplicación',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            _InfoRow(
                              label: 'Acceso',
                              value: summary?.methodLabel ?? 'Código de acceso',
                            ),
                            const Divider(height: 20),
                            _InfoRow(
                              label: 'Hora de ingreso',
                              value: summary != null
                                  ? _formatTime(summary.authenticatedAt)
                                  : '--:--',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              OutlinedButton(
                key: const Key('home_change_code_button'),
                onPressed: () => _openChangeCodeSheet(context),
                child: const Text('Cambiar código de acceso'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('home_logout_button'),
                onPressed: () => _handleLogout(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  side: BorderSide(
                    color: AppColors.error.withValues(alpha: 0.45),
                  ),
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Cerrar sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ChangeCodeSheet extends StatefulWidget {
  const _ChangeCodeSheet();

  @override
  State<_ChangeCodeSheet> createState() => _ChangeCodeSheetState();
}

class _ChangeCodeSheetState extends State<_ChangeCodeSheet> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  String? _errorText;
  bool _saving = false;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _errorText = null;
    });

    final error = await context.read<AuthViewModel>().updateRegisteredCode(
      currentCode: _currentCtrl.text.trim(),
      newCode: _newCtrl.text.trim(),
      confirmCode: _confirmCtrl.text.trim(),
    );

    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _errorText = error;
      });
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cambiar código de acceso',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          _PinTextField(
            key: const Key('current_code_field'),
            controller: _currentCtrl,
            label: 'Código actual',
          ),
          const SizedBox(height: 12),
          _PinTextField(
            key: const Key('new_code_field'),
            controller: _newCtrl,
            label: 'Nuevo código (6 dígitos)',
          ),
          const SizedBox(height: 12),
          _PinTextField(
            key: const Key('confirm_code_field'),
            controller: _confirmCtrl,
            label: 'Confirmar nuevo código',
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorText!,
              style: const TextStyle(fontSize: 13, color: AppColors.error),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const Key('save_code_button'),
            onPressed: _saving ? null : _save,
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}

class _PinTextField extends StatelessWidget {
  const _PinTextField({
    super.key,
    required this.controller,
    required this.label,
  });

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: label, counterText: ''),
    );
  }
}
