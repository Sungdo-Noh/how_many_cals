// ─────────────────────────────────────────────────────────────────────────────
// MacroChip  ·  Component: "MacroChip"
// Figma: Auto Layout col, centered, dot + value + label
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_typography.dart';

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
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color:        AppColors.surfaceAlt,
          borderRadius: AppRadius.bMd,
        ),
        child: Column(
          children: [
            Container(
              width: 6, height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(height: 3),
            Text(
              '$value$unit',
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize:   AppTypography.sizeBase,
                fontWeight: AppTypography.bold,
                color:      AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize:   AppTypography.sizeXs,
                color:      AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
