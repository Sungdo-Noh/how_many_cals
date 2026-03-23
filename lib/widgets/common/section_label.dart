// ─────────────────────────────────────────────────────────────────────────────
// SectionLabel  ·  Component: "SectionLabel"
// Figma: Text component "Section / Label" style
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_typography.dart';

class SectionLabel extends StatelessWidget {
  final String label;

  const SectionLabel({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize:   AppTypography.sizeMd,
          fontWeight: AppTypography.semibold,
          color:      AppColors.textMuted,
        ),
      ),
    );
  }
}
