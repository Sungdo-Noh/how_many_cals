// ─────────────────────────────────────────────────────────────────────────────
// MainShell  ·  Shell route with BottomNav
// Wraps Home / Weight / MealPlan / Profile screens
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../tokens/app_colors.dart';
import '../widgets/bottom_nav.dart';

class MainShell extends StatefulWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  DateTime? currentBackPressTime;

  int _navIndex(BuildContext context) {
    final loc = GoRouterState.of(context).uri.toString();
    if (loc == '/')                   return 0;
    if (loc.startsWith('/weight'))    return 1;
    if (loc.startsWith('/meal-plan')) return 2;
    if (loc.startsWith('/profile'))   return 3;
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

        // 2. 만약 이미 홈 탭이라면, 2번 뒤로 가기를 눌러야 종료됨 (토스 스타일)
        final now = DateTime.now();
        if (currentBackPressTime == null || 
            now.difference(currentBackPressTime!) > const Duration(seconds: 2)) {
          
          currentBackPressTime = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                '앱을 끄려면 한 번 더 눌러주세요.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
              ),
              backgroundColor: AppColors.primary.withValues(alpha: 0.9),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
              elevation: 0,
              margin: EdgeInsets.only(
                bottom: 24, // Nav bar is excluded since it's inside Scaffold, but wait, SnackBar applies above bottom nav usually.
                left: MediaQuery.of(context).size.width * 0.2, // ~60% width
                right: MediaQuery.of(context).size.width * 0.2,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          );
          return;
        }

        // 2초 내에 한 번 더 눌렀을 경우 실제 앱 강제 종료
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F8FA),
        body:            widget.child,
        bottomNavigationBar: AppBottomNav(currentIndex: currentIndex),
      ),
    );
  }
}
