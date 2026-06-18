// File description: Design token file for app colors. It centralizes backgrounds, text colors, accents, and
// status colors so the UI stays visually consistent.

import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF4EAC43);
  static const Color primaryDark = Color(0xFF2F8438);
  static const Color primarySoft = Color(0xFFE5F3DA);
  static const Color primaryTint = Color(0xFFF5FAF0);
  static const Color accent = Color(0xFFE7F177);
  static const Color accentSoft = Color(0xFFF7FACD);
  static const Color peach = Color(0xFFFFB66A);

  // Surface
  static const Color background = Color(0xFFFFFEFB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF8FAF4);
  static const Color surfaceChip = Color(0xFFF0F5EA);
  static const Color surfacePressed = Color(0xFFE6EFDE);

  // Text
  static const Color textPrimary = Color(0xFF2B352B);
  static const Color textSecondary = Color(0xFF657060);
  static const Color textMuted = Color(0xFF939C8F);
  static const Color textHint = Color(0xFFB7C0B1);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // Border
  static const Color border = Color(0xFFECEFE8);
  static const Color borderMid = Color(0xFFDDE7D4);

  // Semantic
  static const Color danger = Color(0xFFD94343);
  static const Color dangerLight = Color(0xFFFFECEC);
  static const Color warning = Color(0xFFF2A65A);
  static const Color warningDark = Color(0xFF9B5514);
  static const Color warningLight = Color(0xFFFFF4E6);
  static const Color success = Color(0xFF4EAC43);
  static const Color info = Color(0xFF3D7CC9);
  static const Color indigo = Color(0xFF5C6BC0);

  // Macro
  static const Color macroCarb = Color(0xFF8376F4);
  static const Color macroProtein = Color(0xFFF47FB7);
  static const Color macroFat = Color(0xFFFFA63E);

  // Dark
  static const Color dark = Color(0xFF334532);
  static const Color darkAlt = Color(0xFF5E7058);

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x12344127), blurRadius: 22, offset: Offset(0, 8)),
  ];
}
