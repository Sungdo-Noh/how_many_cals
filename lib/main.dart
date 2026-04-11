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
import 'screens/login_screen.dart';
import 'data/auth_service.dart';
import 'tokens/app_colors.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  final token = await AuthService.getAccessToken();
  final initialRoute = token != null ? '/' : '/login';

  runApp(OcalmonApp(initialRoute: initialRoute));
}

// ── Router ────────────────────────────────────────────────────────────────────
GoRouter _createRouter(String initialLocation) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      // Shell: screens sharing the bottom navigation bar
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
          GoRoute(path: '/weight', builder: (_, _) => const WeightScreen()),
          GoRoute(path: '/meal-plan', builder: (_, _) => const MealPlanScreen()),
          GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
        ],
      ),
      // Full-screen routes without bottom nav
      GoRoute(path: '/camera', builder: (_, _) => const CameraScreen()),
      GoRoute(path: '/stats', builder: (_, _) => const StatsScreen()),
    ],
  );
}

// ── App ───────────────────────────────────────────────────────────────────────
class OcalmonApp extends StatelessWidget {
  final String initialRoute;
  const OcalmonApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '오칼몇',
      debugShowCheckedModeBanner: false,
      routerConfig: _createRouter(initialRoute),
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Pretendard',
        scaffoldBackgroundColor: AppColors.surfaceAlt,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        // Remove ink splash for cleaner mobile feel
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
      ),
    );
  }
}
