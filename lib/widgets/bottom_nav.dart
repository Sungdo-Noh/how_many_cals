// File description: Reusable bottom navigation widget for main app tabs. It displays tab icons and labels
// and communicates the selected destination back to the shell.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_typography.dart';

class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onSelectIndex,
  });

  static const _labels = [
    '\uD648',
    '\uCCB4\uC911',
    '\uC2DD\uB2E8',
    '\uD504\uB85C\uD544',
  ];
  static const _icons = [
    Icons.home_rounded,
    Icons.inventory_2_outlined,
    Icons.restaurant_rounded,
    Icons.person_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 78,
          child: Row(
            children: [
              _NavTab(
                label: _labels[0],
                icon: _icons[0],
                isActive: currentIndex == 0,
                onTap: () => onSelectIndex(0),
              ),
              _NavTab(
                label: _labels[1],
                icon: _icons[1],
                isActive: currentIndex == 1,
                onTap: () => onSelectIndex(1),
              ),
              Expanded(
                child: Center(
                  child: InkWell(
                    onTap: () => context.push('/camera'),
                    borderRadius: AppRadius.bFull,
                    child: Container(
                      width: 58,
                      height: 58,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x404EAC43),
                            blurRadius: 20,
                            offset: Offset(0, 9),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.camera_alt_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
              _NavTab(
                label: _labels[2],
                icon: _icons[2],
                isActive: currentIndex == 2,
                onTap: () => onSelectIndex(2),
              ),
              _NavTab(
                label: _labels[3],
                icon: _icons[3],
                isActive: currentIndex == 3,
                onTap: () => onSelectIndex(3),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;
  final VoidCallback onTap;

  const _NavTab({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 23,
                color: isActive ? AppColors.primary : const Color(0xFF9AA294),
              ),
              const SizedBox(height: 5),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  fontSize: 12,
                  fontWeight: isActive
                      ? AppTypography.bold
                      : AppTypography.medium,
                  color: isActive ? AppColors.primary : const Color(0xFF9AA294),
                ),
              ),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 18,
                height: 4,
                decoration: BoxDecoration(
                  color: isActive ? AppColors.primary : Colors.transparent,
                  borderRadius: AppRadius.bFull,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
