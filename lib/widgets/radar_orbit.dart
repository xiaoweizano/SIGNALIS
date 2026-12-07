// ignore_for_file: deprecated_member_use
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Orbital/radar supporting graphic. It never contains or overlays the logo.
class RadarOrbit extends StatelessWidget {
  const RadarOrbit({
    super.key,
    this.progress = 0,
    this.signalCount = 0,
  });

  final double progress;
  final int signalCount;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RadarPainter(
            progress: progress.clamp(0, 1),
            signalCount: signalCount,
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  const _RadarPainter({required this.progress, required this.signalCount});

  final double progress;
  final int signalCount;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double radius = math.min(size.width, size.height) / 2 - 12;
    if (radius <= 0) {
      return;
    }
    final Rect rect = Rect.fromCircle(center: center, radius: radius);

    final Paint glow = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.signalBlue.withValues(alpha: 0.14),
          Colors.transparent,
        ],
        stops: const <double>[0, 0.8],
      ).createShader(rect);
    canvas.drawCircle(center, radius, glow);

    final Paint ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.mutedSteel.withValues(alpha: 0.18);
    for (final double factor in <double>[0.32, 0.62, 0.92]) {
      canvas.drawCircle(center, radius * factor, ring);
    }

    final Paint axis = Paint()
      ..strokeWidth = 1
      ..color = AppColors.mutedSteel.withValues(alpha: 0.1);
    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      axis,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      axis,
    );

    if (progress > 0) {
      final double sweep = 2 * math.pi * progress;
      final Paint sweepPaint = Paint()
        ..shader = SweepGradient(
          startAngle: -math.pi / 2,
          endAngle: -math.pi / 2 + sweep,
          colors: <Color>[
            Colors.transparent,
            AppColors.iceCyan.withValues(alpha: 0.06),
            AppColors.iceCyan.withValues(alpha: 0.22),
          ],
        ).createShader(rect);
      canvas.drawArc(rect, -math.pi / 2, sweep, true, sweepPaint);

      final double angle = -math.pi / 2 + sweep;
      final Offset edge =
          center + Offset(math.cos(angle), math.sin(angle)) * radius;
      canvas.drawLine(
        center,
        edge,
        Paint()
          ..color = AppColors.iceCyan.withValues(alpha: 0.7)
          ..strokeWidth = 1.2,
      );
    }

    for (int i = 0; i < signalCount; i++) {
      final double angle = -math.pi / 2 + i * 2.399963;
      final double band = 0.32 + ((i * 37) % 61) / 100;
      final Offset point =
          center + Offset(math.cos(angle), math.sin(angle)) * radius * band;
      final Color dotColor =
          i % 3 == 0 ? AppColors.electricViolet : AppColors.iceCyan;
      canvas.drawCircle(
        point,
        5,
        Paint()
          ..color = dotColor.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      canvas.drawCircle(point, 2.2, Paint()..color = dotColor);
    }

    canvas.drawCircle(
      center,
      3,
      Paint()..color = AppColors.silver.withValues(alpha: 0.8),
    );
    canvas.drawCircle(
      center,
      9,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = AppColors.silver.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.signalCount != signalCount;
  }
}
