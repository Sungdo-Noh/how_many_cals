// File description: Central GoRouter configuration for the app. It maps paths to screens and defines
// navigation among welcome, login, onboarding, home, camera, stats, and profile pages.

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_service.dart';
import '../screens/camera_screen.dart';
import '../screens/home_screen.dart';
import '../screens/login_screen.dart';
import '../screens/main_shell.dart';
import '../screens/meal_plan_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/stats_screen.dart';
import '../screens/welcome_screen.dart';
import '../screens/weight_screen.dart';
import 'app_page_transition.dart';

const _publicPaths = {'/welcome', '/login', '/onboarding'};

GoRouter createAppRouter(String initialLocation) {
  return GoRouter(
    initialLocation: initialLocation,
    redirect: (context, state) async {
      final location = state.uri.toString();
      final isSkipAccountOnboarding =
          state.uri.path == '/onboarding' &&
          state.uri.queryParameters['skipAccount'] == '1';
      final isPublic = _publicPaths.any(
        (p) => location == p || location.startsWith('$p?'),
      );

      if (isSkipAccountOnboarding) {
        final hasSession = await AuthService.restoreSession();
        return hasSession ? null : '/welcome';
      }

      if (isPublic) return null;

      final hasSession = await AuthService.restoreSession();
      if (!hasSession) {
        return '/welcome';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/welcome',
        pageBuilder: (_, state) => _buildPage(state, const WelcomeScreen()),
      ),
      GoRoute(
        path: '/login',
        pageBuilder: (_, state) => _buildPage(state, const LoginScreen()),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (_, state) => _buildPage(
          state,
          OnboardingScreen(
            skipAccountStep: state.uri.queryParameters['skipAccount'] == '1',
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            MainShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                pageBuilder: (_, state) =>
                    _buildPage(state, const HomeScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/weight',
                pageBuilder: (_, state) =>
                    _buildPage(state, const WeightScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/meal-plan',
                pageBuilder: (_, state) =>
                    _buildPage(state, const MealPlanScreen()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                pageBuilder: (_, state) =>
                    _buildPage(state, const ProfileScreen()),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/camera',
        pageBuilder: (_, state) => _buildPage(state, const CameraScreen()),
      ),
      GoRoute(
        path: '/stats',
        pageBuilder: (_, state) => _buildPage(state, const StatsScreen()),
      ),
    ],
  );
}

Page<void> _buildPage(GoRouterState state, Widget child) {
  return appTransitionPage<void>(key: state.pageKey, child: child);
}
