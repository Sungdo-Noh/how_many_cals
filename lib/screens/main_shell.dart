// ─────────────────────────────────────────────────────────────────────────────
// MainShell  ·  Shell route with BottomNav
// Wraps Home / Weight / MealPlan / Profile screens
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../widgets/bottom_nav.dart';

class MainShell extends StatelessWidget {
  final Widget child;

  const MainShell({super.key, required this.child});

  int _navIndex(BuildContext context) {
    final loc = GoRouterState.of(context).uri.toString();
    if (loc == '/')              return 0;
    if (loc.startsWith('/weight'))    return 1;
    if (loc.startsWith('/meal-plan')) return 2;
    if (loc.startsWith('/profile'))   return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _navIndex(context);
    return PopScope(
      canPop: currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        context.go('/');
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F8FA),
        body:            child,
        bottomNavigationBar: AppBottomNav(currentIndex: currentIndex),
      ),
    );
  }
}
