// File description: Common list-row widget for compact information display. It aligns icons, labels,
// supporting text, and trailing values in a reusable row layout.

/*
  설정/리스트 화면에서 쓰는 "한 줄(Row) 아이템" 컴포넌트입니다.

  - label(좌측) + value(우측) 또는 trailing 위젯을 보여줍니다.
  - 마지막 아이템 여부에 따라 Divider를 제어합니다.
*/

import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

/// 설정/프로필 등에서 사용하는 리스트 한 줄 아이템.
class ListRow extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? leading;
  final Widget? trailing;
  final bool hasChevron;
  final bool isLast;
  final VoidCallback? onTap;

  const ListRow({
    super.key,
    required this.label,
    this.value,
    this.leading,
    this.trailing,
    this.hasChevron = true,
    this.isLast = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final row = InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              if (trailing != null)
                trailing!
              else if (value != null)
                Flexible(
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: AppTypography.body.copyWith(
                      fontWeight: AppTypography.semibold,
                    ),
                  ),
                ),
              if (hasChevron) ...[
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.textHint,
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        if (!isLast)
          const Divider(
            height: 1,
            thickness: 1,
            indent: AppSpacing.lg,
            color: AppColors.border,
          ),
      ],
    );
  }
}
