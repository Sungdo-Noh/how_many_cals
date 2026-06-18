// File description: Common section label widget. It provides consistent typography and spacing for titles
// that divide screen content into groups.

/*
  섹션 제목 라벨 컴포넌트입니다.

  - 리스트/카드 영역 사이의 "구분 제목"을 일관된 스타일로 보여줍니다.
  - 우측에 액션 버튼(TextButton)을 선택적으로 노출할 수 있습니다.
*/

import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

/// 화면 내 섹션 구분 라벨(제목 + optional action).
class SectionLabel extends StatelessWidget {
  final String label;
  final String? actionLabel;
  final VoidCallback? onAction;

  const SectionLabel({
    super.key,
    required this.label,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.body.copyWith(
                fontWeight: AppTypography.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}
