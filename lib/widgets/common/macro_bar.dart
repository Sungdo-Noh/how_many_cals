// File description: Reusable macro-nutrient bar widget. It visualizes carbohydrate, protein, and fat
// proportions in a compact horizontal bar.

/*
  탄수/단백질/지방 등 영양소 진행률을 표시하는 바(Progress) 컴포넌트입니다.

  - 홈 화면에서 탄단지 요약에 사용합니다.
  - `cur/total` 비율을 진행바로 표현합니다.
*/

import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

/// 영양소 진행률 바(라벨 + 수치 + 프로그레스).
class MacroBar extends StatelessWidget {
  final String label;
  final int cur;
  final int total;
  final Color color;

  const MacroBar({
    super.key,
    required this.label,
    required this.cur,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (cur / total).clamp(0.0, 1.0) : 0.0;

    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.bLg,
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '$cur g',
              style: AppTypography.body.copyWith(
                fontWeight: AppTypography.black,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppRadius.bFull,
              child: LinearProgressIndicator(
                value: pct,
                minHeight: 6,
                backgroundColor: AppColors.surfaceChip,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text('목표 ${total}g', style: AppTypography.caption),
          ],
        ),
      ),
    );
  }
}
