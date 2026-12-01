import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:money_manager_app/shared/theme/app_colors.dart';

class DonutChartPainter extends CustomPainter {
  final double surplusPercentage;
  final double expensePercentage;

  DonutChartPainter({
    required this.surplusPercentage,
    required this.expensePercentage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    const strokeWidth = 10.0;

    // Background track ring
    final bgPaint = Paint()
      ..color = AppColors.surfaceContainer
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, bgPaint);

    final total = surplusPercentage + expensePercentage;
    if (total == 0) return;

    final surplusSweep = (surplusPercentage / total) * 2 * math.pi;
    final expenseSweep = (expensePercentage / total) * 2 * math.pi;

    // Primary arc (Surplus)
    final surplusPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      surplusSweep,
      false,
      surplusPaint,
    );

    // Secondary arc (Expense)
    final expensePaint = Paint()
      ..color = AppColors.secondary
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2 + surplusSweep,
      expenseSweep,
      false,
      expensePaint,
    );
  }

  @override
  bool shouldRepaint(covariant DonutChartPainter oldDelegate) {
    return oldDelegate.surplusPercentage != surplusPercentage ||
        oldDelegate.expensePercentage != expensePercentage;
  }
}
