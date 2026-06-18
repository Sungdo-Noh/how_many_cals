// File description: Common snackbar helper for app messages. It presents success, error, and informational
// feedback with consistent styling.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

enum AppSnackBarType { warning, success, neutral }

void showAppSnackBar(
  BuildContext context,
  String message, {
  AppSnackBarType type = AppSnackBarType.warning,
  Duration duration = const Duration(seconds: 3),
}) {
  final media = MediaQuery.of(context);
  final bottomOffset = math.max(media.viewInsets.bottom, media.padding.bottom);
  final colors = switch (type) {
    AppSnackBarType.success => (
      background: AppColors.primaryTint,
      foreground: AppColors.primaryDark,
      border: AppColors.primary.withValues(alpha: 0.24),
      icon: Icons.check_circle_rounded,
    ),
    AppSnackBarType.neutral => (
      background: AppColors.surfaceAlt,
      foreground: AppColors.textPrimary,
      border: AppColors.borderMid,
      icon: Icons.info_outline_rounded,
    ),
    AppSnackBarType.warning => (
      background: AppColors.warningLight,
      foreground: AppColors.warningDark,
      border: AppColors.warning.withValues(alpha: 0.36),
      icon: Icons.warning_amber_rounded,
    ),
  };

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(colors.icon, size: 20, color: colors.foreground),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTypography.body.copyWith(
                  color: colors.foreground,
                  fontWeight: AppTypography.semibold,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: colors.background,
        behavior: SnackBarBehavior.floating,
        duration: duration,
        elevation: 0,
        margin: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          bottomOffset + 96,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.bLg,
          side: BorderSide(color: colors.border),
        ),
      ),
    );
}
