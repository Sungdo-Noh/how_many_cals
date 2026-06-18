// File description: Common app button widget. It applies consistent sizing, colors, loading or disabled
// behavior, and text style to primary actions.

/*
  앱 공통 버튼 컴포넌트입니다.

  - 프로젝트 전체에서 버튼 스타일을 통일하기 위해 사용합니다.
  - variant/size/fullWidth 등을 통해 디자인을 일관되게 유지합니다.
*/

import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

enum ButtonVariant { primary, secondary, ghost, outline, danger }

enum ButtonSize { sm, md, lg }

/// 앱에서 재사용하는 공통 버튼 위젯.
class AppButton extends StatelessWidget {
  final String label;
  final Widget? icon;
  final ButtonVariant variant;
  final ButtonSize size;
  final bool fullWidth;
  final bool enabled;
  final VoidCallback? onPressed;

  const AppButton({
    super.key,
    required this.label,
    this.icon,
    this.variant = ButtonVariant.primary,
    this.size = ButtonSize.md,
    this.fullWidth = false,
    this.enabled = true,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final (background, foreground, border) = switch (variant) {
      ButtonVariant.primary => (
        AppColors.primary,
        Colors.white,
        null as BorderSide?,
      ),
      ButtonVariant.secondary => (AppColors.dark, Colors.white, null),
      ButtonVariant.ghost => (
        AppColors.surfaceChip,
        AppColors.textPrimary,
        null,
      ),
      ButtonVariant.outline => (
        AppColors.surface,
        AppColors.primaryDark,
        const BorderSide(color: AppColors.borderMid),
      ),
      ButtonVariant.danger => (AppColors.dangerLight, AppColors.danger, null),
    };

    final (height, horizontal, fontSize) = switch (size) {
      ButtonSize.sm => (44.0, 16.0, AppTypography.sizeMd),
      ButtonSize.md => (50.0, 22.0, AppTypography.sizeBody),
      ButtonSize.lg => (56.0, 26.0, AppTypography.sizeSub),
    };

    final child = Row(
      mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          IconTheme.merge(
            data: IconThemeData(color: foreground, size: 18),
            child: icon!,
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize: fontSize,
              fontWeight: AppTypography.bold,
              color: foreground,
            ),
          ),
        ),
      ],
    );

    return SizedBox(
      width: fullWidth ? double.infinity : null,
      height: height,
      child: Material(
        color: enabled ? background : AppColors.surfacePressed,
        borderRadius: AppRadius.bFull,
        elevation: enabled && variant == ButtonVariant.primary ? 1 : 0,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: AppRadius.bFull,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: horizontal),
            decoration: BoxDecoration(
              borderRadius: AppRadius.bFull,
              border: border != null
                  ? Border.all(color: border.color, width: border.width)
                  : null,
            ),
            alignment: Alignment.center,
            child: Opacity(opacity: enabled ? 1 : 0.55, child: child),
          ),
        ),
      ),
    );
  }
}
