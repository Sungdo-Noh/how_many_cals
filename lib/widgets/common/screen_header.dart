// ─────────────────────────────────────────────────────────────────────────────
// ScreenHeader  ·  Component: "ScreenHeader"
// Figma: Frame Auto Layout row, height 56, surface bg, drop shadow
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_typography.dart';

class ScreenHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? leading;
  final Widget? actions;
  final bool noBorder;

  const ScreenHeader({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.noBorder = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: noBorder
            ? null
            : [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          SizedBox(width: 36, child: leading),
          Expanded(
            child: Center(
              child: Text(
                title,
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize:   AppTypography.sizeTitle,
                  fontWeight: AppTypography.bold,
                  color:      AppColors.textPrimary,
                ),
              ),
            ),
          ),
          SizedBox(width: 36, child: actions),
        ],
      ),
    );
  }
}
