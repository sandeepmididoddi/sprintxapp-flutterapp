import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Vector approximation of the SprintX circular purple swoosh logo from Figma.
class SprintXLogo extends StatelessWidget {
  const SprintXLogo({super.key, this.size = 156});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _SwooshPainter(),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'SprintX',
                style: TextStyle(
                  fontSize: size * 0.19,
                  fontWeight: FontWeight.w800,
                  fontStyle: FontStyle.italic,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                'INSPIRE • INNOVATE • IMPACT',
                style: TextStyle(
                  fontSize: size * 0.042,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SwooshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.41;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.095
      ..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(
        colors: [AppColors.accentViolet, Color(0xFFB620E0)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);

    canvas.drawArc(rect, math.pi * 0.25, math.pi * 1.48, false, arcPaint);

    // Small star sparkles echoing the Figma logo mark
    final sparkPaint = Paint()..color = AppColors.accentViolet;
    canvas.drawCircle(Offset(size.width * 0.78, size.height * 0.24), size.width * 0.032, sparkPaint);
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.34), size.width * 0.02, sparkPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
