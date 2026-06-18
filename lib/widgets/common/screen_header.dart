// File description: Common screen header widget. It standardizes title, subtitle, and optional action
// placement at the top of app screens.

/*
  화면 상단 헤더(AppBar 대체/확장) 컴포넌트입니다.

  - 타이틀/서브타이틀/좌측 leading/우측 actions를 지원합니다.
  - 화면마다 AppBar 스타일이 흔들리지 않게 공통으로 씁니다.
*/

import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_spacing.dart';
import '../../tokens/app_typography.dart';

/// 프로젝트 공통 상단 헤더 위젯(AppBar 역할).
class ScreenHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? actions;
  final bool noBorder;

  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.noBorder = false,
  });

  @override
  Size get preferredSize => Size.fromHeight(subtitle == null ? 64 : 76);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        height: preferredSize.height,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: noBorder
              ? null
              : const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            SizedBox(width: AppSpacing.minTap, child: leading),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.title,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: AppSpacing.minTap, child: actions),
          ],
        ),
      ),
    );
  }
}
