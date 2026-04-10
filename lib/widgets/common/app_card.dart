// ─────────────────────────────────────────────────────────────────────────────
// AppCard  ·  Component: "Card"
// Figma: Frame w/ Auto Layout + Corner Radius + Drop Shadow
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../../tokens/app_colors.dart';
import '../../tokens/app_radius.dart';

enum CardVariant { surface, dark }

class AppCard extends StatelessWidget {
  final Widget child;
  final CardVariant variant;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final VoidCallback? onTap;
  final Color? color;

  const AppCard({
    super.key,
    required this.child,
    this.variant    = CardVariant.surface,
    this.padding    = const EdgeInsets.all(16),
    this.borderRadius,
    this.boxShadow,
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final bg = color ?? (variant == CardVariant.dark ? AppColors.dark : AppColors.surface);
    final radius = borderRadius ?? AppRadius.bXl;
    final shadow = boxShadow ?? [
      BoxShadow(
        color:  variant == CardVariant.dark
            ? Colors.black.withValues(alpha: 0.20)
            : Colors.black.withValues(alpha: 0.08),
        blurRadius:   16,
        offset:       const Offset(0, 4),
      ),
    ];

    final container = Container(
      padding:    padding,
      decoration: BoxDecoration(
        color:        bg,
        borderRadius: radius,
        boxShadow:    shadow,
      ),
      child: child,
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: ClipRRect(borderRadius: radius, child: container),
      );
    }
    return container;
  }
}
