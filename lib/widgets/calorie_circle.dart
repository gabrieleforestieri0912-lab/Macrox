import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/colors.dart';

class CalorieCircle extends StatelessWidget {
  final double consumed;
  final double goal;
  final double protein;
  final double carbs;
  final double fat;

  const CalorieCircle({
    super.key,
    required this.consumed,
    required this.goal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  @override
  Widget build(BuildContext context) {
    final progress = ((consumed / goal).clamp(0.0, 1.0)).toDouble();
    final remaining = (goal - consumed).clamp(0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(200, 200),
                  painter: _CalorieArcPainter(progress: progress),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${consumed.toInt()}',
                      style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -1),
                    ),
                    Text(
                      '/ ${goal.toInt()} kcal',
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textHint),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.blue.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${remaining.toInt()} rimasti',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.blue),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _NutrientBadge(label: 'Proteine', value: '${protein.toInt()}g', color: AppColors.blue, icon: '💪'),
              _NutrientBadge(label: 'Carboidrati', value: '${carbs.toInt()}g', color: AppColors.orange, icon: '⚡'),
              _NutrientBadge(label: 'Grassi', value: '${fat.toInt()}g', color: AppColors.purple, icon: '💧'),
            ],
          ),
        ],
      ),
    );
  }
}

class _CalorieArcPainter extends CustomPainter {
  final double progress;
  _CalorieArcPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 12) / 2;
    final strokeWidth = 12.0;
    final bgPaint = Paint()
      ..color = const Color(0xFFF0F0F5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);
    if (progress > 0) {
      final progressPaint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.blue, AppColors.purple],
        ).createShader(Rect.fromCircle(center: center, radius: radius + 10))
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -pi / 2,
        2 * pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_CalorieArcPainter oldDelegate) => oldDelegate.progress != progress;
}

class _NutrientBadge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final String icon;
  const _NutrientBadge({required this.label, required this.value, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Center(child: Text(icon, style: const TextStyle(fontSize: 20))),
        ),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textHint)),
      ],
    );
  }
}
