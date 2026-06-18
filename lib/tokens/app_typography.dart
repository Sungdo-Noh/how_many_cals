// File description: Design token file for text styles. It defines the app font family and reusable
// typography styles for headings, body text, labels, and captions.

import 'package:flutter/material.dart';
import 'app_colors.dart';

abstract final class AppTypography {
  static const String fontFamily = 'Pretendard';

  static const double sizeXs = 11;
  static const double sizeSm = 12;
  static const double sizeBase = 13;
  static const double sizeMd = 14;
  static const double sizeBody = 15;
  static const double sizeSub = 16;
  static const double sizeTitle = 18;
  static const double sizeH3 = 20;
  static const double sizeH2 = 22;
  static const double sizeH1 = 28;
  static const double sizeDisplay = 40;

  static const FontWeight regular = FontWeight.w400;
  static const FontWeight medium = FontWeight.w500;
  static const FontWeight semibold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight black = FontWeight.w800;

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: sizeSm,
    fontWeight: regular,
    color: AppColors.textMuted,
    height: 1.35,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: sizeBody,
    fontWeight: medium,
    color: AppColors.textPrimary,
    height: 1.4,
  );

  static const TextStyle bodyMuted = TextStyle(
    fontFamily: fontFamily,
    fontSize: sizeMd,
    fontWeight: regular,
    color: AppColors.textSecondary,
    height: 1.4,
  );

  static const TextStyle title = TextStyle(
    fontFamily: fontFamily,
    fontSize: sizeTitle,
    fontWeight: bold,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: sizeH2,
    fontWeight: black,
    color: AppColors.textPrimary,
    height: 1.2,
  );

  static const TextStyle display = TextStyle(
    fontFamily: fontFamily,
    fontSize: sizeDisplay,
    fontWeight: black,
    color: AppColors.textPrimary,
    height: 1.05,
  );
}
