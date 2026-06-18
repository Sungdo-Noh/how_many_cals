// File description: Common card container widget. It standardizes surface color, border radius, shadow, and
// padding for grouped UI content.

/*
  앱 공통 카드(컨테이너) 컴포넌트입니다.

  - 배경/테두리/그림자/라운드/패딩을 한 곳에서 관리합니다.
  - 화면들의 정보 블록을 카드 형태로 통일하기 위해 사용합니다.
*/

import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';
import '../../tokens/app_spacing.dart';

enum CardVariant { surface, dark, tinted }

/// 앱에서 재사용하는 공통 카드 위젯.
class AppCard extends StatelessWidget {
  final Widget child;
  final CardVariant variant;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;
  final Color? color;
  final bool shadow;

  const AppCard({
    super.key,
    required this.child,
    this.variant = CardVariant.surface,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderRadius = AppRadius.bXl,
    this.onTap,
    this.color,
    this.shadow = true,
  });

  @override
  Widget build(BuildContext context) {
    final background =
        color ??
        switch (variant) {
          CardVariant.surface => AppColors.surface,
          CardVariant.dark => AppColors.dark,
          CardVariant.tinted => AppColors.primaryTint,
        };

    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: borderRadius,
        border: Border.all(
          color: variant == CardVariant.dark
              ? AppColors.dark.withValues(alpha: 0.08)
              : AppColors.border,
        ),
        boxShadow: shadow ? AppColors.cardShadow : null,
      ),
      child: child,
    );

    if (onTap == null) return card;

    return Material(
      color: Colors.transparent,
      child: InkWell(onTap: onTap, borderRadius: borderRadius, child: card),
    );
  }
}
