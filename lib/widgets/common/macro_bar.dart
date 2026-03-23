// ─────────────────────────────────────────────────────────────────────────────
// MacroBar  ·  Component: "MacroBar"
// Figma: Auto Layout col, progress bar showing macro vs target
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_typography.dart';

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize:   AppTypography.sizeXs,
              fontWeight: AppTypography.medium,
              color:      AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          // Bar
          Row(
            children: [
              Container(
                width: 6, height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ClipRRect(
                  borderRadius: AppRadius.bFull,
                  child: LinearProgressIndicator(
                    value:           pct,
                    minHeight:       5,
                    backgroundColor: AppColors.border,
                    valueColor:      AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Values
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$cur',
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize:   AppTypography.sizeBase,
                    fontWeight: AppTypography.bold,
                    color:      AppColors.textPrimary,
                  ),
                ),
                TextSpan(
                  text: '/${total}g',
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize:   AppTypography.sizeBase,
                    color:      AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
