// File description: Main entry point of the Flutter app. It configures orientation and system UI, restores
// login session state, chooses the initial route, and creates the MaterialApp router.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'data/auth_service.dart';
import 'routes/app_router.dart';
import 'tokens/app_colors.dart';
import 'tokens/app_typography.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  String initialRoute = '/welcome';
  final hasSession = await AuthService.restoreSession();
  if (hasSession) {
    final profile = await AuthService.fetchProfile();
    if (AuthService.hasCompletedProfile(profile)) {
      initialRoute = '/';
    }
  }
  runApp(OcalmonApp(initialRoute: initialRoute));
}

class OcalmonApp extends StatefulWidget {
  final String initialRoute;

  const OcalmonApp({super.key, required this.initialRoute});

  @override
  State<OcalmonApp> createState() => _OcalmonAppState();
}

class _OcalmonAppState extends State<OcalmonApp> {
  late final _router = createAppRouter(widget.initialRoute);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '오칼몇',
      debugShowCheckedModeBanner: false,
      routerConfig: _router,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: AppTypography.fontFamily,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.surface,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: AppColors.primary,
          selectionColor: AppColors.primarySoft,
          selectionHandleColor: AppColors.primary,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surfaceAlt,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 18,
          ),
          errorStyle: const TextStyle(
            color: AppColors.warningDark,
            fontWeight: FontWeight.w600,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(color: AppColors.warning, width: 1.5),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: const BorderSide(
              color: AppColors.warningDark,
              width: 1.8,
            ),
          ),
        ),
        dividerColor: AppColors.border,
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: AppColors.warningLight,
          contentTextStyle: const TextStyle(
            color: AppColors.warningDark,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 96),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.warning.withValues(alpha: 0.36)),
          ),
        ),
      ),
    );
  }
}
