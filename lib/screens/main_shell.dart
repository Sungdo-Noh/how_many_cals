/*
  하단 탭(바텀 네비게이션) 기반 앱의 "껍데기(Shell)" 화면입니다.

  - `AppBottomNav`(하단바)를 항상 노출합니다.
  - 현재 라우트 위치(go_router location)를 보고 선택된 탭 index를 계산합니다.
  - 뒤로가기(안드로이드) 동작을 커스터마이즈해서:
    1) 홈이 아닌 탭이면 홈(`/`)으로 이동
    2) 홈에서 2초 내 2번 누르면 앱 종료
*/

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../tokens/app_colors.dart';
import '../widgets/bottom_nav.dart';

/// 바텀 네비게이션이 붙는 "메인 컨테이너" 화면.
class MainShell extends StatefulWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  @override
  State<MainShell> createState() => _MainShellState();
}

/// `MainShell`의 상태.
///
/// - 현재 탭 index 계산
/// - 뒤로가기 제어
class _MainShellState extends State<MainShell> {
  DateTime? _lastBackPressedAt;

  int _navIndex(BuildContext context) {
    final loc = GoRouterState.of(context).uri.toString();
    if (loc == '/') return 0;
    if (loc.startsWith('/weight')) return 1;
    if (loc.startsWith('/meal-plan')) return 2;
    if (loc.startsWith('/profile')) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _navIndex(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;

        if (currentIndex != 0) {
          Future.microtask(() {
            if (context.mounted) context.go('/');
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              '한 번 더 누르면 앱이 종료돼요',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppColors.dark.withValues(alpha: 0.92),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
            elevation: 0,
            margin: EdgeInsets.only(
              left: 40,
              right: 40,
              bottom: MediaQuery.of(context).padding.bottom + 88,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(28),
            ),
          ),
        );
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: widget.child,
        bottomNavigationBar: AppBottomNav(currentIndex: currentIndex),
      ),
    );
  }
}
