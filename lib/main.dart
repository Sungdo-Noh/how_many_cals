// ─────────────────────────────────────────────────────────────────────────────
// main.dart  ·  오칼몇 Flutter App Entry Point
// Navigation: go_router w/ ShellRoute for bottom-nav screens
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'screens/main_shell.dart';
import 'screens/home_screen.dart';
import 'screens/weight_screen.dart';
import 'screens/camera_screen.dart';
import 'screens/meal_plan_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/profile_screen.dart';
import 'tokens/app_colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor:            Colors.transparent,
      statusBarIconBrightness:   Brightness.dark,
      statusBarBrightness:       Brightness.light,
    ),
  );
  runApp(const OcalmonApp());
}

// ── Router ────────────────────────────────────────────────────────────────────
final _router = GoRouter(
  initialLocation: '/',
  routes: [
    // Shell: screens sharing the bottom navigation bar
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(path: '/',          builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/weight',    builder: (_, __) => const WeightScreen()),
        GoRoute(path: '/meal-plan', builder: (_, __) => const MealPlanScreen()),
        GoRoute(path: '/stats',     builder: (_, __) => const StatsScreen()),
        GoRoute(path: '/profile',   builder: (_, __) => const ProfileScreen()),
      ],
    ),
    // Camera: full-screen, no bottom nav
    GoRoute(path: '/camera', builder: (_, __) => const CameraScreen()),
  ],
);

// ── App ───────────────────────────────────────────────────────────────────────
class OcalmonApp extends StatelessWidget {
  const OcalmonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title:                    '오칼몇',
      debugShowCheckedModeBanner: false,
      routerConfig:             _router,
      theme: ThemeData(
        useMaterial3:           true,
        fontFamily:             'Pretendard',
        scaffoldBackgroundColor: AppColors.surfaceAlt,
        colorScheme: ColorScheme.fromSeed(
          seedColor:   AppColors.primary,
          surface:     AppColors.surface,
          background:  AppColors.surfaceAlt,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        // Remove ink splash for cleaner mobile feel
        splashFactory:          NoSplash.splashFactory,
        highlightColor:         Colors.transparent,
      ),
    );
  }
}
