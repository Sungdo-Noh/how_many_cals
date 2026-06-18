// File description: Login screen for account access. It handles credential input, authentication calls,
// signup navigation, social-login entry buttons, and post-login routing.

import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/auth_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_logo.dart';
import '../widgets/common/app_snack_bar.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final AppLinks _appLinks = AppLinks();

  bool _isLoading = false;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _bindSocialLoginCallbacks();
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isLoading = true);

    final result = await AuthService.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      context.go('/');
      return;
    }

    _showSnack(result['message'] as String? ?? '로그인에 실패했어요.');
  }

  Future<void> _bindSocialLoginCallbacks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        await _handleSocialCallback(initialUri, fromInitialLink: true);
      }
    } catch (_) {}

    _linkSubscription = _appLinks.uriLinkStream.listen(_handleSocialCallback);
  }

  Future<void> _handleSocialCallback(
    Uri uri, {
    bool fromInitialLink = false,
  }) async {
    if (!AuthService.isAuthCallback(uri) || !mounted) return;

    setState(() => _isLoading = true);
    final result = await AuthService.handleSocialCallback(
      uri,
      fromInitialLink: fromInitialLink,
    );
    if (!mounted) return;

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

    if (result['code'] == 'duplicate_callback' ||
        result['code'] == 'signed_out_callback') {
      return;
    }

    _showSnack(result['message'] as String? ?? '소셜 로그인에 실패했어요.');
  }

  Future<void> _startSocialLogin(SocialProvider provider) async {
    if (_isLoading) return;

    setState(() => _isLoading = true);
    final loginUri = AuthService.getSocialLoginUri(provider);
    debugPrint('[LoginScreen] opening social login: $loginUri');

    var launched = await launchUrl(
      loginUri,
      mode: LaunchMode.externalApplication,
    ).timeout(const Duration(seconds: 10), onTimeout: () => false);
    if (!launched) {
      debugPrint('[LoginScreen] external launch failed, retrying: $loginUri');
      launched = await launchUrl(
        loginUri,
      ).timeout(const Duration(seconds: 10), onTimeout: () => false);
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!launched) {
      _showSnack('소셜 로그인 화면을 열 수 없어요.');
    }
  }

  void _showSnack(String message) {
    showAppSnackBar(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => context.go('/welcome'),
                      icon: const Icon(Icons.arrow_back_ios_new_rounded),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Center(
                    child: Container(
                      width: 92,
                      height: 92,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      decoration: BoxDecoration(
                        color: AppColors.primaryTint,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const AppLogo(size: 56),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    '다시 만나 반가워요',
                    textAlign: TextAlign.center,
                    style: AppTypography.h2.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '오늘 기록도 편하게 이어가볼까요? 🙂',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMuted,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppCard(
                    shadow: false,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: '이메일',
                            hintText: 'you@example.com',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (value) {
                            final email = value?.trim() ?? '';
                            if (email.isEmpty) {
                              return '이메일을 입력해주세요.';
                            }
                            if (!RegExp(
                              r'^[^@]+@[^@]+\.[^@]+',
                            ).hasMatch(email)) {
                              return '이메일 형식을 확인해주세요.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _passwordController,
                          maxLength: 20,
                          obscureText: true,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          decoration: const InputDecoration(
                            labelText: '비밀번호',
                            prefixIcon: Icon(Icons.lock_outline_rounded),
                            counterText: '',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return '비밀번호를 입력해주세요.';
                            }
                            if (value.length < 8) {
                              return '비밀번호는 8자 이상이 필요해요.';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppButton(
                    label: _isLoading ? '로그인 중이에요...' : '로그인',
                    fullWidth: true,
                    size: ButtonSize.lg,
                    enabled: !_isLoading,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.xxxl),
                  const _DividerLabel(label: '또는'),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    '간편한 계정으로 바로 이어갈 수도 있어요',
                    textAlign: TextAlign.center,
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.lg,
                    runSpacing: AppSpacing.md,
                    children: [
                      _SocialIconButton(
                        provider: SocialProvider.kakao,
                        enabled: !_isLoading,
                        onPressed: () =>
                            _startSocialLogin(SocialProvider.kakao),
                      ),
                      _SocialIconButton(
                        provider: SocialProvider.google,
                        enabled: !_isLoading,
                        onPressed: () =>
                            _startSocialLogin(SocialProvider.google),
                      ),
                      _SocialIconButton(
                        provider: SocialProvider.naver,
                        enabled: !_isLoading,
                        onPressed: () =>
                            _startSocialLogin(SocialProvider.naver),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  TextButton(
                    onPressed: () => context.go('/onboarding'),
                    child: const Text('처음이라면 시작하기'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DividerLabel extends StatelessWidget {
  final String label;

  const _DividerLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.borderMid)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(label, style: AppTypography.caption),
        ),
        const Expanded(child: Divider(color: AppColors.borderMid)),
      ],
    );
  }
}

class _SocialIconButton extends StatelessWidget {
  final SocialProvider provider;
  final bool enabled;
  final VoidCallback onPressed;

  const _SocialIconButton({
    required this.provider,
    required this.enabled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final style = switch (provider) {
      SocialProvider.kakao => (asset: 'assets/logo/social_kakao.svg'),
      SocialProvider.google => (asset: 'assets/logo/social_google.svg'),
      SocialProvider.naver => (asset: 'assets/logo/social_naver.svg'),
    };

    return Tooltip(
      message: provider.label,
      child: SizedBox(
        width: 64,
        height: 64,
        child: Material(
          color: enabled ? AppColors.surface : AppColors.surfacePressed,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: enabled ? onPressed : null,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderMid),
                boxShadow: enabled ? AppColors.cardShadow : null,
              ),
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Opacity(
                opacity: enabled ? 1 : 0.55,
                child: SvgPicture.asset(style.asset),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
