import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/auth_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final AppLinks _appLinks = AppLinks();

  StreamSubscription<Uri>? _linkSubscription;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _bindSocialLoginCallbacks();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  Future<void> _bindSocialLoginCallbacks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        await _handleSocialCallback(initialUri);
      }
    } catch (_) {}

    _linkSubscription = _appLinks.uriLinkStream.listen(_handleSocialCallback);
  }

  Future<void> _handleSocialCallback(Uri uri) async {
    if (!AuthService.isAuthCallback(uri) || !mounted) {
      return;
    }

    setState(() => _isLoading = true);
    final result = await AuthService.handleSocialCallback(uri);
    if (!mounted) {
      return;
    }

    setState(() => _isLoading = false);
    if (result['success'] == true) {
      final profile = await AuthService.fetchProfile();
      if (!mounted) {
        return;
      }
      if (AuthService.hasCompletedProfile(profile)) {
        context.go('/');
      } else {
        context.go('/onboarding?skipAccount=1');
      }
      return;
    }

    _showSnack(result['message'] as String? ?? '소셜 로그인에 실패했어요.');
  }

  Future<void> _startSocialLogin(SocialProvider provider) async {
    if (_isLoading) {
      return;
    }

    setState(() => _isLoading = true);
    final launched = await launchUrl(
      AuthService.getSocialLoginUri(provider),
      mode: LaunchMode.externalApplication,
    );

    if (!mounted) {
      return;
    }

    setState(() => _isLoading = false);
    if (!launched) {
      _showSnack('소셜 로그인 화면을 열 수 없어요.');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34),
          child: Column(
            children: [
              const Spacer(flex: 9),
              Image.asset(
                'assets/logo/logo.png',
                width: 108,
                height: 108,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 22),
              Text(
                '오칼몇',
                textAlign: TextAlign.center,
                style: AppTypography.display.copyWith(
                  fontSize: 46,
                  height: 1,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '오늘 먹은 음식을 쉽게 기록해요 🍽️',
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  fontSize: 17,
                  height: 1.25,
                  color: AppColors.textSecondary,
                  fontWeight: AppTypography.medium,
                ),
              ),
              const Spacer(flex: 7),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _isLoading ? null : () => context.go('/'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textMuted,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    minimumSize: Size.zero,
                  ),
                  child: Text(
                    '개발자용 바로 시작',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textMuted.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _WelcomeActionButton(
                label: _isLoading ? '연결 중...' : '카카오톡으로 시작하기',
                backgroundColor: const Color(0xFFFFD42A),
                foregroundColor: const Color(0xFF2C220F),
                borderColor: Colors.transparent,
                shadow: AppColors.cardShadow,
                leading: Container(
                  width: 27,
                  height: 27,
                  decoration: const BoxDecoration(
                    color: Color(0xFF3B1E1E),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    'assets/logo/social_kakao.svg',
                    width: 15,
                    height: 15,
                  ),
                ),
                onTap: () => _startSocialLogin(SocialProvider.kakao),
              ),
              const SizedBox(height: 18),
              _WelcomeActionButton(
                label: _isLoading ? '연결 중...' : '구글로 시작하기',
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.textPrimary,
                borderColor: const Color(0xFFE4E7DE),
                shadow: AppColors.cardShadow,
                leading: SvgPicture.asset(
                  'assets/logo/social_google.svg',
                  width: 27,
                  height: 27,
                ),
                onTap: () => _startSocialLogin(SocialProvider.google),
              ),
              const SizedBox(height: 16),
              _WelcomeActionButton(
                label: '이메일로 시작하기',
                backgroundColor: const Color(0xFFF6FAEE),
                foregroundColor: AppColors.primaryDark,
                borderColor: const Color(0xFFD7E3CA),
                shadow: const [
                  BoxShadow(
                    color: Color(0x10344127),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
                leading: const Icon(
                  Icons.email_outlined,
                  size: 29,
                  color: AppColors.primaryDark,
                ),
                onTap: _isLoading ? null : () => context.go('/onboarding'),
              ),
              const Spacer(flex: 3),
            ],
          ),
        ),
      ),
    );
  }
}

class _WelcomeActionButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;
  final List<BoxShadow>? shadow;
  final Widget leading;
  final VoidCallback? onTap;

  const _WelcomeActionButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.borderColor,
    required this.shadow,
    required this.leading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 60,
      child: Material(
        color: onTap == null ? AppColors.surfacePressed : backgroundColor,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            decoration: BoxDecoration(
              color: onTap == null ? AppColors.surfacePressed : backgroundColor,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: borderColor, width: 1.2),
              boxShadow: shadow,
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 24,
                  top: 0,
                  bottom: 0,
                  child: Center(child: leading),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 56),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 17,
                        height: 1.1,
                        fontWeight: AppTypography.bold,
                        color: foregroundColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
