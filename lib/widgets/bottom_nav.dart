// ─────────────────────────────────────────────────────────────────────────────
// AppBottomNav  ·  Component: "BottomNav"
// Figma: Auto Layout row, 72h, 5 tabs w/ center camera FAB
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;

  const AppBottomNav({super.key, required this.currentIndex});

  // Tabs (camera is handled separately as FAB)
  static const _paths  = ['/', '/weight', '/meal-plan', '/profile'];
  static const _labels = ['홈', '체중', '식단추천', '프로필'];
  static const _icons  = [
    Icons.home_outlined,
    Icons.monitor_weight_outlined,
    Icons.restaurant_menu_outlined,
    Icons.person_outline,
  ];
  static const _activeIcons = [
    Icons.home,
    Icons.monitor_weight,
    Icons.restaurant_menu,
    Icons.person,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.borderMid)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              // Left tabs: 홈, 체중
              _NavTab(
                label: _labels[0], icon: _icons[0], activeIcon: _activeIcons[0],
                isActive: currentIndex == 0,
                onTap: () => context.go(_paths[0]),
              ),
              _NavTab(
                label: _labels[1], icon: _icons[1], activeIcon: _activeIcons[1],
                isActive: currentIndex == 1,
                onTap: () => context.go(_paths[1]),
              ),

              // Center camera FAB
              Expanded(
                child: Center(
                  child: GestureDetector(
                    onTap: () => context.push('/camera'),
                    child: Container(
                      width: 56, height: 56,
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color:  AppColors.primary,
                        shape:  BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color:  AppColors.primary.withValues(alpha: 0.45),
                            blurRadius: 16, offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.camera_alt, color: Colors.white, size: 24),
                    ),
                  ),
                ),
              ),

              // Right tabs: 식단추천, 프로필
              _NavTab(
                label: _labels[2], icon: _icons[2], activeIcon: _activeIcons[2],
                isActive: currentIndex == 2,
                onTap: () => context.go(_paths[2]),
              ),
              _NavTab(
                label: _labels[3], icon: _icons[3], activeIcon: _activeIcons[3],
                isActive: currentIndex == 3,
                onTap: () => context.go(_paths[3]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── _NavTab ────────────────────────────────────────────────────────────────
class _NavTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isActive;
  final VoidCallback onTap;

  const _NavTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              size:  22,
              color: isActive ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize:   AppTypography.sizeXs,
                fontWeight: isActive ? AppTypography.semibold : AppTypography.regular,
                color:      isActive ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
