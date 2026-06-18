// File description: Main tab shell for the signed-in app. It keeps the bottom navigation and tab screens
// together while preserving each tab state with an IndexedStack.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../tokens/app_colors.dart';
import '../widgets/bottom_nav.dart';
import '../widgets/common/app_snack_bar.dart';

class MainShell extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  DateTime? _lastBackPressedAt;

  void _goBranch(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.navigationShell.currentIndex;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;

        if (currentIndex != 0) {
          Future.microtask(() {
            if (context.mounted) _goBranch(0);
          });
          return;
        }

        final now = DateTime.now();
        final shouldExit =
            _lastBackPressedAt != null &&
            now.difference(_lastBackPressedAt!) < const Duration(seconds: 2);

        if (shouldExit) {
          SystemNavigator.pop();
          return;
        }

        _lastBackPressedAt = now;
        showAppSnackBar(
          context,
          '한 번 더 누르면 앱이 종료돼요',
          type: AppSnackBarType.neutral,
          duration: const Duration(seconds: 2),
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: widget.navigationShell,
        bottomNavigationBar: AppBottomNav(
          currentIndex: currentIndex,
          onSelectIndex: _goBranch,
        ),
      ),
    );
  }
}
