// ─────────────────────────────────────────────────────────────────────────────
// AppButton  ·  Component: "Button"
// Figma: Component w/ variant property (primary/secondary/ghost/outline/danger)
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_typography.dart';

enum ButtonVariant { primary, secondary, ghost, outline, danger }
enum ButtonSize { sm, md, lg }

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
    this.variant   = ButtonVariant.primary,
    this.size      = ButtonSize.md,
    this.fullWidth = false,
    this.enabled   = true,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    // Resolve style from variant
    final (bgColor, fgColor, border) = switch (variant) {
      ButtonVariant.primary   => (AppColors.primary,     Colors.white,               null as BorderSide?),
      ButtonVariant.secondary => (AppColors.dark,         Colors.white,               null),
      ButtonVariant.ghost     => (AppColors.surfaceAlt,   AppColors.textPrimary,      null),
      ButtonVariant.outline   => (Colors.white,            AppColors.textPrimary,      const BorderSide(color: AppColors.textPrimary, width: 2)),
      ButtonVariant.danger    => (AppColors.dangerLight,   AppColors.danger,           null),
    };

    final (vPad, hPad, fontSize) = switch (size) {
      ButtonSize.sm => (8.0, 16.0, AppTypography.sizeMd),
      ButtonSize.md => (12.0, 24.0, AppTypography.sizeBody),
      ButtonSize.lg => (14.0, 32.0, AppTypography.sizeSub),
    };

    Widget child = Row(
      mainAxisSize:       fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment:  MainAxisAlignment.center,
      children: [
        if (icon != null) ...[icon!, const SizedBox(width: 6)],
        Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize:   fontSize,
            fontWeight: AppTypography.semibold,
            color:      fgColor,
          ),
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1.0 : 0.5,
      child: GestureDetector(
        onTap: enabled ? onPressed : null,
        child: Container(
          width:   fullWidth ? double.infinity : null,
          padding: EdgeInsets.symmetric(vertical: vPad, horizontal: hPad),
          decoration: BoxDecoration(
            color:        bgColor,
            borderRadius: AppRadius.bFull,
            border:       border != null ? Border.all(color: border.color, width: border.width) : null,
            boxShadow: variant == ButtonVariant.primary
                ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 18, offset: const Offset(0, 6))]
                : variant == ButtonVariant.secondary
                ? [BoxShadow(color: Colors.black.withValues(alpha: 0.20), blurRadius: 16, offset: const Offset(0, 4))]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
