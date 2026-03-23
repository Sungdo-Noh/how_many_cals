// ─────────────────────────────────────────────────────────────────────────────
// AppTypography  ·  Design Token — Typography
// Figma Variables: Typography / *
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract final class AppTypography {
  static const String fontFamily = 'Pretendard';

  // ── Font sizes ──────────────────────────────────────────────────────────
  static const double sizeXs    = 10;
  static const double sizeSm    = 11;
  static const double sizeBase  = 12;
  static const double sizeMd    = 13;
  static const double sizeBody  = 14;
  static const double sizeSub   = 15;
  static const double sizeTitle = 17;
  static const double sizeH3    = 18;
  static const double sizeH2    = 20;
  static const double sizeH1    = 24;

  // ── Font weights ─────────────────────────────────────────────────────────
  static const FontWeight regular  = FontWeight.w400;
  static const FontWeight medium   = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold     = FontWeight.w700;
  static const FontWeight black    = FontWeight.w800;

  // ── Predefined TextStyles ─────────────────────────────────────────────────
  static const TextStyle xs = TextStyle(
    fontFamily: fontFamily, fontSize: sizeXs,
    color: AppColors.textMuted, fontWeight: regular,
  );
  static const TextStyle sm = TextStyle(
    fontFamily: fontFamily, fontSize: sizeSm,
    color: AppColors.textMuted, fontWeight: regular,
  );
  static const TextStyle base = TextStyle(
    fontFamily: fontFamily, fontSize: sizeBase,
    color: AppColors.textMuted, fontWeight: regular,
  );
  static const TextStyle body = TextStyle(
    fontFamily: fontFamily, fontSize: sizeBody,
    color: AppColors.textPrimary, fontWeight: medium,
  );
  static const TextStyle sub = TextStyle(
    fontFamily: fontFamily, fontSize: sizeSub,
    color: AppColors.textPrimary, fontWeight: medium,
  );
  static const TextStyle title = TextStyle(
    fontFamily: fontFamily, fontSize: sizeTitle,
    color: AppColors.textPrimary, fontWeight: bold,
  );
  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily, fontSize: sizeH3,
    color: AppColors.textPrimary, fontWeight: bold,
  );
  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily, fontSize: sizeH2,
    color: AppColors.textPrimary, fontWeight: bold,
  );
  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily, fontSize: sizeH1,
    color: AppColors.textPrimary, fontWeight: bold,
  );
}
