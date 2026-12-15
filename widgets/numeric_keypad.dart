import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

class NumericKeypad extends StatelessWidget {
  const NumericKeypad({
    super.key,
    required this.onDigitPressed,
    required this.onDeletePressed,
    required this.onClearPressed,
    required this.enabled,
    required this.hasInput,
  });

  final ValueChanged<String> onDigitPressed;
  final VoidCallback onDeletePressed;
  final VoidCallback onClearPressed;
  final bool enabled;
  final bool hasInput;

  static const List<List<(String, String)>> _rows = [
    [('1', ''), ('2', 'ABC'), ('3', 'DEF')],
    [('4', 'GHI'), ('5', 'JKL'), ('6', 'MNO')],
    [('7', 'PQRS'), ('8', 'TUV'), ('9', 'WXYZ')],
  ];

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 296),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in _rows) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final keyData in row)
                  _DigitKey(
                    digit: keyData.$1,
                    letters: keyData.$2,
                    enabled: enabled,
                    onTap: () => onDigitPressed(keyData.$1),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _ActionKey(
                key: const Key('keypad_clear'),
                enabled: enabled && hasInput,
                onTap: onClearPressed,
                child: Text(
                  'Limpiar',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: enabled && hasInput
                        ? AppColors.textSecondary
                        : AppColors.textMuted.withValues(alpha: 0.4),
                  ),
                ),
              ),
              _DigitKey(
                digit: '0',
                letters: '',
                enabled: enabled,
                onTap: () => onDigitPressed('0'),
              ),
              _ActionKey(
                key: const Key('keypad_backspace'),
                enabled: enabled && hasInput,
                onTap: onDeletePressed,
                child: Icon(
                  Icons.backspace_outlined,
                  size: 22,
                  color: enabled && hasInput
                      ? AppColors.textPrimary
                      : AppColors.textMuted.withValues(alpha: 0.4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DigitKey extends StatelessWidget {
  const _DigitKey({
    required this.digit,
    required this.letters,
    required this.enabled,
    required this.onTap,
  });

  final String digit;
  final String letters;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 76,
      child: Material(
        color: AppColors.surfaceElevated.withValues(
          alpha: enabled ? 0.85 : 0.35,
        ),
        shape: CircleBorder(
          side: BorderSide(
            color: AppColors.border.withValues(alpha: enabled ? 0.9 : 0.4),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('keypad_digit_$digit'),
          onTap: enabled
              ? () {
                  HapticFeedback.lightImpact();
                  onTap();
                }
              : null,
          splashColor: AppColors.accentNeutral.withValues(alpha: 0.14),
          highlightColor: AppColors.accentNeutral.withValues(alpha: 0.08),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                digit,
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w400,
                  height: 1.05,
                  color: enabled
                      ? AppColors.textPrimary
                      : AppColors.textMuted.withValues(alpha: 0.5),
                ),
              ),
              if (letters.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  letters,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.2,
                    color: enabled
                        ? AppColors.textSecondary
                        : AppColors.textMuted.withValues(alpha: 0.35),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionKey extends StatelessWidget {
  const _ActionKey({
    super.key,
    required this.enabled,
    required this.onTap,
    required this.child,
  });

  final bool enabled;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 76,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled
              ? () {
                  HapticFeedback.selectionClick();
                  onTap();
                }
              : null,
          splashColor: AppColors.accentNeutral.withValues(alpha: 0.10),
          child: Center(child: child),
        ),
      ),
    );
  }
}
