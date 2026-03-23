// ─────────────────────────────────────────────────────────────────────────────
// ListRow  ·  Component: "ListRow"
// Figma: Auto Layout row, height 56, with optional chevron
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_typography.dart';

class ListRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? trailing;
  final bool hasChevron;
  final bool isLast;
  final VoidCallback? onTap;

  const ListRow({
    super.key,
    required this.label,
    this.value,
    this.trailing,
    this.hasChevron = true,
    this.isLast     = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize:   AppTypography.sizeBody,
                      fontWeight: AppTypography.medium,
                      color:      AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  if (trailing != null)
                    trailing!
                  else if (value != null)
                    Text(
                      value!,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize:   AppTypography.sizeBody,
                        fontWeight: AppTypography.medium,
                        color:      AppColors.textPrimary,
                      ),
                    ),
                  if (hasChevron) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right, size: 18, color: AppColors.textHint),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (!isLast)
          const Divider(
            height: 1,
            thickness: 1,
            indent: 16,
            color: AppColors.borderMid,
          ),
      ],
    );
  }
}
