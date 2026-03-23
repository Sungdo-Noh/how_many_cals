// ─────────────────────────────────────────────────────────────────────────────
// AppColors  ·  Design Token — Color
// Figma Variables: Color / *
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand
  static const Color primary       = Color(0xFF2E7D32);
  static const Color primaryLight  = Color(0xFFE8F5E9);
  static const Color primaryBanner = Color(0xFF43A047);

  // Surface
  static const Color surface      = Color(0xFFFFFFFF);
  static const Color surfaceAlt   = Color(0xFFF7F8FA);
  static const Color surfaceChip  = Color(0xFFF0F0F0);

  // Border
  static const Color border    = Color(0xFFEEEEEE);
  static const Color borderMid = Color(0xFFF0F0F0);

  // Text
  static const Color textPrimary   = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF616161);
  static const Color textMuted     = Color(0xFF9E9E9E);
  static const Color textHint      = Color(0xFFBDBDBD);

  // Dark
  static const Color dark    = Color(0xFF1C1C1E);
  static const Color darkAlt = Color(0xFF3A3A3C);

  // Semantic
  static const Color danger       = Color(0xFFE53935);
  static const Color dangerLight  = Color(0xFFFFEBEE);
  static const Color warning      = Color(0xFFFF8F00);
  static const Color success      = Color(0xFF4CAF50);
  static const Color info         = Color(0xFF42A5F5);
  static const Color indigo       = Color(0xFF5C6BC0);

  // Macro
  static const Color macroCarb    = Color(0xFFE53935);
  static const Color macroProtein = Color(0xFFFFD600);
  static const Color macroFat     = Color(0xFF42A5F5);
}
