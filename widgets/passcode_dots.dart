import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PasscodeDots extends StatefulWidget {
  const PasscodeDots({
    super.key,
    required this.length,
    required this.filledCount,
    required this.isError,
    required this.shakeTick,
  });

  final int length;
  final int filledCount;
  final bool isError;
  final int shakeTick;

  @override
  State<PasscodeDots> createState() => _PasscodeDotsState();
}

class _PasscodeDotsState extends State<PasscodeDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
  }

  @override
  void didUpdateWidget(covariant PasscodeDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeTick != oldWidget.shakeTick && widget.shakeTick > 0) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final damping = 1.0 - t;
        final offsetX = math.sin(t * math.pi * 4) * 10 * damping;
        return Transform.translate(offset: Offset(offsetX, 0), child: child);
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List<Widget>.generate(widget.length, (index) {
          final isFilled = index < widget.filledCount;
          final borderColor = widget.isError
              ? AppColors.error
              : isFilled
              ? AppColors.accentNeutral
              : AppColors.textMuted;

          return AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            margin: const EdgeInsets.symmetric(horizontal: 9),
            width: 13,
            height: 13,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled ? AppColors.accentNeutral : Colors.transparent,
              border: Border.all(color: borderColor, width: 1.5),
            ),
          );
        }),
      ),
    );
  }
}
