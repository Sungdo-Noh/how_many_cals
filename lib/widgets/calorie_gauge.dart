// File description: Reusable calorie progress gauge widget. It visualizes consumed calories against the
// daily target so the user can understand progress quickly.

/*
  칼로리 게이지(원형 프로그레스) 위젯입니다.

  - 홈 화면에서 "섭취/목표 칼로리" 진행률을 시각적으로 보여줍니다.
  - CustomPainter로 링(원형)을 그려서 성능 좋게 렌더링합니다.
*/

import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

/// 원형 칼로리 진행률 게이지(UI 컴포넌트).
class CalorieGauge extends StatelessWidget {
  final int kcal;
  final int target;

  const CalorieGauge({super.key, required this.kcal, required this.target});

  @override
  Widget build(BuildContext context) {
    final progress = target > 0 ? (kcal / target).clamp(0.0, 1.0) : 0.0;

    return SizedBox(
      width: 184,
      height: 184,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(184, 184),
            painter: _RingPainter(progress: progress),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(progress * 100).round()}%',
                style: AppTypography.h2.copyWith(color: AppColors.primary),
              ),
              const SizedBox(height: 4),
              Text('목표 대비', style: AppTypography.caption),
            ],
          ),
        ],
      ),
    );
  }
}

/// `CalorieGauge`에서 사용하는 링(원형) 그리기용 Painter.
class _RingPainter extends CustomPainter {
  final double progress;

  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.width / 2 - 12;
    const strokeWidth = 16.0;

    final basePaint = Paint()
      ..color = AppColors.surfaceChip
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..shader = const SweepGradient(
        colors: [AppColors.primary, AppColors.accent, AppColors.primary],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, basePaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      progress * math.pi * 2,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
