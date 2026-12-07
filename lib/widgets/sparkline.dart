// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.values,
    this.color = AppColors.iceCyan,
    this.height = 38,
  });

  final List<double> values;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 200;
        return SizedBox(
          height: height,
          child: CustomPaint(
            size: Size(width, height),
            painter: _SparklinePainter(values: values, color: color),
          ),
        );
      },
    );
  }
}

class _SparklinePainter extends CustomPainter {
  const _SparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) {
      return;
    }
    double min = values.first;
    double max = values.first;
    for (final double value in values) {
      min = value < min ? value : min;
      max = value > max ? value : max;
    }
    final double span = (max - min) == 0 ? 1 : max - min;
    final double step =
        values.length == 1 ? 0 : size.width / (values.length - 1);
    final Path line = Path();
    final Path fill = Path()..moveTo(0, size.height);
    for (int i = 0; i < values.length; i++) {
      final double x = step * i;
      final double y =
          size.height - ((values[i] - min) / span) * (size.height - 6) - 3;
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
      fill.lineTo(x, y);
    }
    fill
      ..lineTo(size.width, size.height)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            color.withValues(alpha: 0.22),
            color.withValues(alpha: 0.0),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.color != color;
  }
}
