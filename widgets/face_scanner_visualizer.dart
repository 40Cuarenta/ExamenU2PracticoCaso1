import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

enum FaceScannerState { scanning, verified, failed, unavailable }

class FaceScannerVisualizer extends StatefulWidget {
  const FaceScannerVisualizer({
    super.key,
    required this.state,
    this.size = 240,
  });

  final FaceScannerState state;
  final double size;

  @override
  State<FaceScannerVisualizer> createState() => _FaceScannerVisualizerState();
}

class _FaceScannerVisualizerState extends State<FaceScannerVisualizer>
    with TickerProviderStateMixin {
  late final AnimationController _scanController;
  late final AnimationController _orbitController;
  late final AnimationController _resultController;

  @override
  void initState() {
    super.initState();
    _scanController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 9000),
    )..repeat();

    _resultController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    if (widget.state == FaceScannerState.verified) {
      _resultController.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant FaceScannerVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state != oldWidget.state) {
      if (widget.state == FaceScannerState.verified) {
        _resultController.forward(from: 0);
      } else if (widget.state == FaceScannerState.failed) {
        _resultController.forward(from: 0);
      } else {
        _resultController.reset();
      }
    }
  }

  @override
  void dispose() {
    _scanController.dispose();
    _orbitController.dispose();
    _resultController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _scanController,
          _orbitController,
          _resultController,
        ]),
        builder: (context, _) {
          return CustomPaint(
            painter: _FaceMeshPainter(
              state: widget.state,
              scanProgress: Curves.easeInOutSine.transform(
                _scanController.value,
              ),
              orbitAngle: _orbitController.value * math.pi * 2,
              resultProgress: Curves.easeOutCubic.transform(
                _resultController.value,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FaceMeshPainter extends CustomPainter {
  const _FaceMeshPainter({
    required this.state,
    required this.scanProgress,
    required this.orbitAngle,
    required this.resultProgress,
  });

  final FaceScannerState state;
  final double scanProgress;
  final double orbitAngle;
  final double resultProgress;

  // Coordenadas normalizadas (x, y, z) de puntos anatómicos faciales.
  static const List<(double, double, double)> _landmarks = [
    (0.00, -0.58, 0.08), // 0: frente centro
    (-0.27, -0.49, 0.02), // 1: sien izquierda
    (0.27, -0.49, 0.02), // 2: sien derecha
    (-0.22, -0.26, 0.14), // 3: ceja izquierda
    (0.22, -0.26, 0.14), // 4: ceja derecha
    (0.00, -0.22, 0.22), // 5: puente nasal
    (-0.19, -0.11, 0.16), // 6: ojo izquierdo
    (0.19, -0.11, 0.16), // 7: ojo derecho
    (-0.37, -0.04, -0.06), // 8: pómulo izquierdo
    (0.37, -0.04, -0.06), // 9: pómulo derecho
    (0.00, 0.07, 0.30), // 10: punta nasal
    (-0.22, 0.18, 0.12), // 11: mejilla izquierda
    (0.22, 0.18, 0.12), // 12: mejilla derecha
    (-0.30, 0.32, -0.04), // 13: mandíbula izquierda
    (0.30, 0.32, -0.04), // 14: mandíbula derecha
    (0.00, 0.34, 0.18), // 15: boca centro
    (0.00, 0.58, 0.08), // 16: mentón
  ];

  static const List<(int, int)> _edges = [
    // Contorno facial
    (0, 1), (0, 2), (1, 8), (2, 9), (8, 13), (9, 14), (13, 16), (14, 16),
    // Frente y cejas
    (0, 3), (0, 4), (1, 3), (2, 4), (3, 5), (4, 5),
    // Ojos y puente
    (3, 6), (4, 7), (5, 6), (5, 7), (6, 8), (7, 9),
    // Nariz y pómulos
    (5, 10), (6, 10), (7, 10), (8, 11), (9, 12), (6, 11), (7, 12),
    (10, 11), (10, 12),
    // Boca, mandíbula y mentón
    (10, 15), (11, 15), (12, 15), (11, 13), (12, 14),
    (13, 15), (14, 15), (15, 16), (11, 16), (12, 16),
  ];

  Color get _primaryTone {
    switch (state) {
      case FaceScannerState.scanning:
        return AppColors.accentNeutral;
      case FaceScannerState.verified:
        return AppColors.success;
      case FaceScannerState.failed:
        return AppColors.error;
      case FaceScannerState.unavailable:
        return AppColors.textMuted;
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.45;
    final shakeX = state == FaceScannerState.failed
        ? math.sin(resultProgress * math.pi * 4) * 7 * (1 - resultProgress)
        : 0.0;

    canvas.save();
    canvas.translate(shakeX, 0);

    _drawTelemetryRings(canvas, center, radius);
    _drawReticleBrackets(canvas, center, radius * 0.78);

    if (state == FaceScannerState.verified) {
      _drawVerifiedCheck(canvas, center, radius * 0.42);
    } else {
      _drawFaceMesh(canvas, center, radius * 0.62);
      if (state == FaceScannerState.scanning) {
        _drawScanSweep(canvas, center, radius * 0.56);
      } else if (state == FaceScannerState.unavailable) {
        _drawUnavailableSlash(canvas, center, radius * 0.46);
      }
    }

    canvas.restore();
  }

  void _drawTelemetryRings(Canvas canvas, Offset center, double radius) {
    final basePaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    canvas.drawCircle(center, radius, basePaint);
    canvas.drawCircle(
      center,
      radius * 0.88,
      basePaint..color = AppColors.border.withValues(alpha: 0.4),
    );

    if (state == FaceScannerState.unavailable) return;

    final arcPaint = Paint()
      ..color = _primaryTone.withValues(
        alpha: state == FaceScannerState.verified ? 0.55 : 0.28,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    final outerRect = Rect.fromCircle(center: center, radius: radius);
    final innerRect = Rect.fromCircle(center: center, radius: radius * 0.88);
    final angle = state == FaceScannerState.scanning ? orbitAngle : 0.0;

    canvas.drawArc(outerRect, angle, math.pi * 0.38, false, arcPaint);
    canvas.drawArc(
      outerRect,
      angle + math.pi,
      math.pi * 0.38,
      false,
      arcPaint,
    );
    canvas.drawArc(
      innerRect,
      -angle * 1.4 + 0.6,
      math.pi * 0.26,
      false,
      arcPaint..strokeWidth = 1.1,
    );
  }

  void _drawReticleBrackets(Canvas canvas, Offset center, double halfSize) {
    final inset = state == FaceScannerState.verified
        ? halfSize * (1 - 0.14 * resultProgress)
        : state == FaceScannerState.scanning
        ? halfSize * (0.98 + 0.02 * math.sin(orbitAngle * 2))
        : halfSize;

    final cornerLen = inset * 0.32;
    final paint = Paint()
      ..color = _primaryTone.withValues(
        alpha: state == FaceScannerState.unavailable ? 0.45 : 0.9,
      )
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final left = center.dx - inset;
    final right = center.dx + inset;
    final top = center.dy - inset;
    final bottom = center.dy + inset;
    const r = 14.0;

    void drawCorner(Offset start, Offset corner, Offset end) {
      final path = Path()
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(corner.dx, corner.dy, end.dx, end.dy);
      canvas.drawPath(path, paint);
    }

    // Esquina superior izquierda
    canvas.drawLine(Offset(left, top + r), Offset(left, top + cornerLen), paint);
    canvas.drawLine(Offset(left + r, top), Offset(left + cornerLen, top), paint);
    drawCorner(Offset(left, top + r), Offset(left, top), Offset(left + r, top));

    // Esquina superior derecha
    canvas.drawLine(
      Offset(right, top + r),
      Offset(right, top + cornerLen),
      paint,
    );
    canvas.drawLine(
      Offset(right - r, top),
      Offset(right - cornerLen, top),
      paint,
    );
    drawCorner(
      Offset(right - r, top),
      Offset(right, top),
      Offset(right, top + r),
    );

    // Esquina inferior izquierda
    canvas.drawLine(
      Offset(left, bottom - r),
      Offset(left, bottom - cornerLen),
      paint,
    );
    canvas.drawLine(
      Offset(left + r, bottom),
      Offset(left + cornerLen, bottom),
      paint,
    );
    drawCorner(
      Offset(left, bottom - r),
      Offset(left, bottom),
      Offset(left + r, bottom),
    );

    // Esquina inferior derecha
    canvas.drawLine(
      Offset(right, bottom - r),
      Offset(right, bottom - cornerLen),
      paint,
    );
    canvas.drawLine(
      Offset(right - r, bottom),
      Offset(right - cornerLen, bottom),
      paint,
    );
    drawCorner(
      Offset(right - r, bottom),
      Offset(right, bottom),
      Offset(right, bottom - r),
    );
  }

  void _drawFaceMesh(Canvas canvas, Offset center, double scale) {
    final yaw = state == FaceScannerState.scanning
        ? math.sin(orbitAngle * 2) * 0.24
        : 0.0;
    final cosY = math.cos(yaw);
    final sinY = math.sin(yaw);

    final projected = <Offset>[];
    for (final (nx, ny, nz) in _landmarks) {
      final rx = nx * cosY + nz * sinY;
      final rz = -nx * sinY + nz * cosY;
      final perspective = 1.0 + rz * 0.16;
      projected.add(
        Offset(
          center.dx + rx * scale * perspective,
          center.dy + ny * scale * perspective,
        ),
      );
    }

    final scanY = center.dy + (scanProgress * 2 - 1) * (scale * 0.64);
    final baseAlpha = state == FaceScannerState.unavailable ? 0.24 : 0.34;

    final edgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final (a, b) in _edges) {
      final p1 = projected[a];
      final p2 = projected[b];
      final midY = (p1.dy + p2.dy) / 2;
      final proximity = state == FaceScannerState.scanning
          ? (1.0 - ((midY - scanY).abs() / (scale * 0.42))).clamp(0.0, 1.0)
          : 0.0;

      edgePaint.color = _primaryTone.withValues(
        alpha: baseAlpha + proximity * 0.46,
      );
      canvas.drawLine(p1, p2, edgePaint);
    }

    final nodePaint = Paint()..style = PaintingStyle.fill;
    final pulsePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (final point in projected) {
      final proximity = state == FaceScannerState.scanning
          ? (1.0 - ((point.dy - scanY).abs() / (scale * 0.28))).clamp(0.0, 1.0)
          : 0.0;

      nodePaint.color = _primaryTone.withValues(
        alpha: (state == FaceScannerState.unavailable ? 0.35 : 0.55) +
            proximity * 0.45,
      );
      canvas.drawCircle(point, 2.0 + proximity * 1.4, nodePaint);

      if (proximity > 0.35) {
        pulsePaint.color = _primaryTone.withValues(alpha: proximity * 0.45);
        canvas.drawCircle(point, 5.5 * proximity, pulsePaint);
      }
    }
  }

  void _drawScanSweep(Canvas canvas, Offset center, double halfWidth) {
    final y = center.dy + (scanProgress * 2 - 1) * (halfWidth * 1.15);

    final beamRect = Rect.fromLTRB(
      center.dx - halfWidth,
      y - 18,
      center.dx + halfWidth,
      y + 18,
    );
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.accentNeutral.withValues(alpha: 0.0),
          AppColors.accentNeutral.withValues(alpha: 0.14),
          AppColors.accentNeutral.withValues(alpha: 0.0),
        ],
      ).createShader(beamRect);

    canvas.drawRect(beamRect, beamPaint);

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          AppColors.accentNeutral.withValues(alpha: 0.0),
          AppColors.accentNeutral.withValues(alpha: 0.85),
          AppColors.accentNeutral.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromLTWH(center.dx - halfWidth, y, halfWidth * 2, 1),
      )
      ..strokeWidth = 1.6;

    canvas.drawLine(
      Offset(center.dx - halfWidth, y),
      Offset(center.dx + halfWidth, y),
      linePaint,
    );
  }

  void _drawUnavailableSlash(Canvas canvas, Offset center, double radius) {
    final slashPaint = Paint()
      ..color = AppColors.textMuted.withValues(alpha: 0.65)
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(center.dx - radius * 0.72, center.dy - radius * 0.72),
      Offset(center.dx + radius * 0.72, center.dy + radius * 0.72),
      slashPaint,
    );
  }

  void _drawVerifiedCheck(Canvas canvas, Offset center, double radius) {
    final circlePaint = Paint()
      ..color = AppColors.success.withValues(alpha: 0.14 * resultProgress)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, radius, circlePaint);

    final strokePaint = Paint()
      ..color = AppColors.success
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * resultProgress,
      false,
      strokePaint,
    );

    final p1 = Offset(center.dx - radius * 0.36, center.dy + radius * 0.02);
    final p2 = Offset(center.dx - radius * 0.08, center.dy + radius * 0.30);
    final p3 = Offset(center.dx + radius * 0.38, center.dy - radius * 0.24);

    final checkPath = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..lineTo(p3.dx, p3.dy);

    for (final metric in checkPath.computeMetrics()) {
      final extracted = metric.extractPath(0, metric.length * resultProgress);
      canvas.drawPath(extracted, strokePaint..strokeWidth = 3.0);
    }
  }

  @override
  bool shouldRepaint(covariant _FaceMeshPainter oldDelegate) {
    return oldDelegate.state != state ||
        oldDelegate.scanProgress != scanProgress ||
        oldDelegate.orbitAngle != orbitAngle ||
        oldDelegate.resultProgress != resultProgress;
  }
}
