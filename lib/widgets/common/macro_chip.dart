// File description: Reusable macro-nutrient chip widget. It displays a small nutrition value and label as a
// compact badge-like UI element.

/*
  영양소 칩(작은 카드) 컴포넌트입니다.

  - 식단 추천 카드/카메라 결과 화면 등에서 탄단지 수치를 보여줄 때 사용합니다.
*/

import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

/// 영양소 수치를 표시하는 작은 칩 UI.
class MacroChip extends StatelessWidget {
  final String label;
  final int value;
  final String unit;
  final Color color;

  const MacroChip({
    super.key,
    required this.label,
    required this.value,
    this.unit = 'g',
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: AppRadius.bMd,
          border: Border.all(color: color.withValues(alpha: 0.16)),
        ),
        child: Column(
          children: [
            Text(
              '$value$unit',
              style: AppTypography.body.copyWith(
                fontWeight: AppTypography.black,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    );
  }
}
