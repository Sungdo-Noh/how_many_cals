// File description: First-run setup screen for collecting user profile and goal information. It gathers body
// data, calculates calorie targets, and saves the completed profile.

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_service.dart';
import '../data/onboarding_storage.dart';
import '../data/weight_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';

class OnboardingScreen extends StatefulWidget {
  final bool skipAccountStep;

  const OnboardingScreen({super.key, this.skipAccountStep = false});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _lastStep = 7;

  final _nicknameController = TextEditingController();
  final _currentWeightController = TextEditingController(text: '70.0');
  final _heightController = TextEditingController(text: '175.0');
  final _targetWeightController = TextEditingController(text: '65.0');
  final _goalDurationController = TextEditingController(text: '12');
  final _ageController = TextEditingController(text: '30');
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();

  int _step = 0;
  String? _goal;
  double _currentWeight = 70.0;
  double _height = 175.0;
  double? _targetWeight = 65.0;
  int? _goalDurationWeeks = 12;
  bool _skipTargetWeight = false;
  String? _gender;
  int _age = 30;
  String? _activityLevel;
  final Set<String> _dietInterests = {};
  bool _isLoading = false;
  bool _accountRegistered = false;
  String? _registeredEmail;
  String? _registeredPassword;
  String? _footerWarningMessage;

  bool get _isLastStep => _step == _lastStep;

  @override
  void initState() {
    super.initState();
    if (widget.skipAccountStep) {
      _step = 1;
      _accountRegistered = true;
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    _currentWeightController.dispose();
    _heightController.dispose();
    _targetWeightController.dispose();
    _goalDurationController.dispose();
    _ageController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  void _previous() {
    if (_step == 0 || (widget.skipAccountStep && _step == 1)) {
      context.go('/welcome');
      return;
    }
    setState(() {
      _footerWarningMessage = null;
      _step -= 1;
    });
  }

  Future<void> _next() async {
    final message = _validateStep();
    if (message != null) {
      _showSnack(message);
      return;
    }
    _clearFooterWarning();

    if (_step == 0) {
      await _submitAccountStep();
      return;
    }

    if (!_isLastStep) {
      if (_step == 3 && _targetWeight == null && !_skipTargetWeight) {
        _targetWeight = switch (_goal) {
          '체중 감량' => (_currentWeight - 5).clamp(40.0, 150.0).toDouble(),
          '체중 증량' => (_currentWeight + 5).clamp(40.0, 150.0).toDouble(),
          _ => _currentWeight,
        };
        _targetWeightController.text = _targetWeight!.toStringAsFixed(1);
        _goalDurationWeeks ??= 12;
        _goalDurationController.text = '${_goalDurationWeeks!}';
      }
      setState(() {
        _footerWarningMessage = null;
        _step += 1;
      });
      return;
    }

    await _submit();
  }

  String? _validateStep() {
    switch (_step) {
      case 0:
        return _validateAccountStep();
      case 1:
        return _validateNicknameStep();
      case 2:
        return _goal == null ? '목표를 하나 골라주세요.' : null;
      case 3:
        final currentWeight = _parseDecimal(_currentWeightController.text);
        final height = _parseDecimal(_heightController.text);
        if (currentWeight == null ||
            currentWeight < 20 ||
            currentWeight > 300) {
          return '현재 체중은 20.0kg에서 300.0kg 사이로 입력해주세요.';
        }
        if (height == null || height < 50 || height > 230) {
          return '키는 50.0cm에서 230.0cm 사이로 입력해주세요.';
        }
        _currentWeight = currentWeight;
        _height = height;
        return null;
      case 4:
        return _validateTargetPlanStep();
      case 5:
        if (_gender == null) {
          return '성별을 선택해주세요.';
        }
        final age = int.tryParse(_ageController.text.trim());
        if (age == null || age < 1 || age > 120) {
          return '나이는 1세에서 120세 사이의 정수로 입력해주세요.';
        }
        _age = age;
        return null;
      case 6:
        return _activityLevel == null ? '평소 활동량을 골라주세요.' : null;
      case 7:
        return _dietInterests.isEmpty ? '관심사를 하나 이상 골라주세요.' : null;
    }
    return null;
  }

  Future<void> _submitAccountStep() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (_accountRegistered &&
        _registeredEmail == email &&
        _registeredPassword == password) {
      setState(() => _step += 1);
      return;
    }

    setState(() => _isLoading = true);
    debugPrint('[OnboardingScreen] submitting account step email=$email');
    final signUp = await AuthService.signUp(email: email, password: password);
    if (!mounted) {
      return;
    }

    if (signUp['success'] == true) {
      setState(() {
        _isLoading = false;
        _accountRegistered = true;
        _registeredEmail = email;
        _registeredPassword = password;
        _footerWarningMessage = null;
        _step += 1;
      });
      return;
    }

    if (_isConnectionFailure(signUp)) {
      setState(() => _isLoading = false);
      _showSnack(signUp['message'] as String? ?? '서버 연결에 실패했어요.');
      return;
    }

    final signIn = await AuthService.signIn(email: email, password: password);
    if (!mounted) {
      return;
    }

    setState(() => _isLoading = false);
    if (signIn['success'] == true) {
      // Check if profile is already filled; if so go home, else continue onboarding.
      final existingProfile = await AuthService.fetchProfile();
      if (!mounted) return;
      if (AuthService.hasCompletedProfile(existingProfile)) {
        context.go('/');
      } else {
        setState(() {
          _accountRegistered = true;
          _registeredEmail = email;
          _registeredPassword = password;
          _footerWarningMessage = null;
          _step += 1;
        });
      }
      return;
    }

    _showSnack(
      signIn['message'] as String? ??
          signUp['message'] as String? ??
          '계정 확인에 실패했어요.',
    );
  }

  bool _isConnectionFailure(Map<String, dynamic> result) {
    final code = result['code'];
    return code == 'network_error' || code == 'invalid_response';
  }

  String? _validateAccountStep() {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final passwordConfirm = _passwordConfirmController.text;
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(email)) {
      return '올바른 이메일 형식으로 입력해주세요.';
    }
    if (password.length < 8) {
      return '비밀번호는 8자 이상으로 입력해주세요.';
    }
    if (!RegExp(
      r'^(?=.*[A-Za-z])(?=.*\d)(?=.*[^A-Za-z0-9]).+$',
    ).hasMatch(password)) {
      return '비밀번호는 영문, 숫자, 특수문자를 모두 포함해야 해요.';
    }
    if (password != passwordConfirm) {
      return '비밀번호가 서로 같지 않아요.';
    }
    return null;
  }

  String? _validateNicknameStep() {
    final nickname = _nicknameController.text.trim();
    if (nickname.isEmpty) {
      return '불러드릴 이름을 입력해주세요.';
    }
    if (nickname.length < 2 || nickname.length > 12) {
      return '닉네임은 2자에서 12자 사이로 입력해주세요.';
    }
    return null;
  }

  String? _nicknameWarning() {
    final nickname = _nicknameController.text.trim();
    if (nickname.isEmpty) {
      return null;
    }
    if (nickname.length < 2 || nickname.length > 12) {
      return '닉네임은 2자에서 12자 사이로 입력할 수 있어요.';
    }
    return null;
  }

  String? _validateTargetPlanStep() {
    if (_skipTargetWeight) {
      _targetWeight = null;
      _goalDurationWeeks = null;
      return null;
    }

    final targetWeight = _parseDecimal(_targetWeightController.text);
    if (targetWeight == null || targetWeight < 20 || targetWeight > 300) {
      return '목표 체중은 20.0kg에서 300.0kg 사이로 입력해주세요.';
    }

    final durationWeeks = int.tryParse(_goalDurationController.text.trim());
    if (durationWeeks == null || durationWeeks < 1 || durationWeeks > 104) {
      return '기간은 1주에서 104주 사이의 정수로 입력해주세요.';
    }

    final goalMessage = _goalPlanWarning(
      targetWeight: targetWeight,
      durationWeeks: durationWeeks,
    );
    if (goalMessage != null) {
      return goalMessage;
    }

    _targetWeight = targetWeight;
    _goalDurationWeeks = durationWeeks;
    return null;
  }

  String? _goalPlanWarning({
    required double targetWeight,
    required int durationWeeks,
  }) {
    final difference = (targetWeight - _currentWeight).abs();

    if (_goal == '체중 감량' && targetWeight >= _currentWeight) {
      return '감량 목표라면 현재 체중보다 낮게 설정해주세요.';
    }
    if (_goal == '체중 증량' && targetWeight <= _currentWeight) {
      return '증량 목표라면 현재 체중보다 높게 설정해주세요.';
    }
    if (_goal == '체중 유지' && difference > 2.0) {
      return '유지 목표는 현재 체중과 2kg 이내로 잡는 편이 자연스러워요.';
    }
    if (_goal == '건강한 식습관 만들기' && difference > 15.0) {
      return '식습관 개선 목표에서는 체중 차이를 너무 크게 두지 않는 편이 좋아요.';
    }

    if (difference < 0.1) {
      return durationWeeks > 24 ? '변화 폭이 작아서 기간은 24주 이내로 잡아도 충분해요.' : null;
    }

    final minWeeks = (difference / 1.0).ceil().clamp(1, 104);
    final maxWeeks = (difference < 2.0 ? 52 : (difference / 0.15).ceil()).clamp(
      minWeeks,
      104,
    );

    if (durationWeeks < minWeeks) {
      return '${difference.toStringAsFixed(1)}kg 변화는 조금 빠른 편이에요. 최소 $minWeeks주 이상으로 잡아주세요.';
    }
    if (durationWeeks > maxWeeks) {
      return '설정한 기간이 너무 길어요. 이 목표는 $maxWeeks주 안팎으로 잡으면 더 자연스러워요.';
    }

    return null;
  }

  String? _targetPlanHint() {
    if (_skipTargetWeight) {
      return null;
    }

    final targetWeight = _parseDecimal(_targetWeightController.text);
    final durationWeeks = int.tryParse(_goalDurationController.text.trim());
    if (targetWeight == null || durationWeeks == null) {
      return null;
    }

    return _goalPlanWarning(
      targetWeight: targetWeight,
      durationWeeks: durationWeeks,
    );
  }

  double? _parseDecimal(String value) {
    return double.tryParse(value.trim());
  }

  String _goalTypeValue(String? goal) {
    return switch (goal) {
      '체중 감량' => 'DIET',
      '체중 유지' => 'MAINTAIN',
      '체중 증량' => 'BULK',
      '건강한 식습관 만들기' => 'HABIT',
      _ => 'HABIT',
    };
  }

  Future<void> _submit() async {
    // Ensure the user has a valid session before proceeding.
    final hasSession = await AuthService.restoreSession();
    if (!mounted) return;

    if (!hasSession) {
      _showSnack('로그인이 필요해요. 먼저 계정을 만들어주세요.');
      context.go('/welcome');
      return;
    }

    setState(() => _isLoading = true);

    final profile = await AuthService.updateProfile(
      nickname: _nicknameController.text.trim(),
      gender: _gender ?? 'MALE',
      age: _age,
      height: _height.round(),
      weight: _currentWeight.round(),
      goalType: _goalTypeValue(_goal),
      activityLevel: _activityLevel ?? 'MEDIUM',
    );

    if (!mounted) return;

    if (profile['success'] != true) {
      setState(() => _isLoading = false);
      _showSnack(profile['message'] as String? ?? '프로필은 나중에 다시 저장할 수 있어요.');
      return;
    }

    final weightRecord = await WeightService.saveWeightRecord(
      weight: _currentWeight,
      recordedDate: DateTime.now(),
    );
    if (!mounted) return;
    if (weightRecord['success'] != true) {
      setState(() => _isLoading = false);
      _showSnack(weightRecord['message'] as String? ?? '체중 기록을 저장하지 못했어요.');
      return;
    }

    if (!_skipTargetWeight && _targetWeight != null) {
      final goalWeight = await WeightService.saveGoalWeight(_targetWeight!);
      if (!mounted) return;
      if (goalWeight['success'] != true) {
        setState(() => _isLoading = false);
        _showSnack(goalWeight['message'] as String? ?? '목표 체중을 저장하지 못했어요.');
        return;
      }
    }

    final localProfile = OnboardingProfile(
      nickname: _nicknameController.text.trim(),
      goal: _goal ?? '건강한 식습관 만들기',
      goalType: _goalTypeValue(_goal),
      currentWeight: _currentWeight,
      height: _height,
      targetWeight: _skipTargetWeight ? null : _targetWeight,
      goalDurationWeeks: _skipTargetWeight ? null : _goalDurationWeeks,
      gender: _gender ?? 'MALE',
      age: _age,
      activityLevel: _activityLevel ?? 'MEDIUM',
      dietInterests: _dietInterests.toList(),
      email: _emailController.text.trim(),
    );
    await OnboardingStorage.saveProfile(localProfile);

    if (!mounted) return;
    setState(() => _isLoading = false);

    context.go('/');
  }

  void _showSnack(String message) {
    setState(() => _footerWarningMessage = message);
  }

  void _clearFooterWarning() {
    if (_footerWarningMessage == null) {
      return;
    }
    setState(() => _footerWarningMessage = null);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _isLoading) {
          return;
        }
        _previous();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: Column(
            children: [
              _ProgressHeader(
                currentStep: _step,
                totalSteps: _lastStep + 1,
                onBack: _previous,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.lg,
                    AppSpacing.screen,
                    AppSpacing.xxl + bottomInset,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _buildStep(Key('step-$_step')),
                  ),
                ),
              ),
              Container(
                color: AppColors.surface,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.md,
                  AppSpacing.screen,
                  AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_footerWarningMessage != null) ...[
                      _InlineNotice(message: _footerWarningMessage!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    AppButton(
                      label: _buttonLabel,
                      fullWidth: true,
                      size: ButtonSize.lg,
                      enabled: !_isLoading,
                      onPressed: _next,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String get _buttonLabel {
    if (_isLoading) return '준비 중이에요...';
    return switch (_step) {
      0 => '계속하기',
      1 => '좋아요',
      4 => '계속하기',
      7 => '오칼몇 시작하기',
      _ => '다음',
    };
  }

  Widget _buildStep(Key key) {
    return KeyedSubtree(
      key: key,
      child: switch (_step) {
        0 => _StepSection(
          title: '먼저 계정을 준비할게요 ✨',
          subtitle: '이메일과 비밀번호를 먼저 설정하면 이어서 편하게 입력할 수 있어요.',
          child: Column(
            children: [
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _markAccountStepDirty(),
                decoration: const InputDecoration(
                  labelText: '이메일',
                  hintText: 'you@example.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _passwordController,
                obscureText: true,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _markAccountStepDirty(),
                decoration: const InputDecoration(
                  labelText: '비밀번호',
                  hintText: '영문, 숫자, 특수문자 포함 8자 이상',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _passwordConfirmController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => _markAccountStepDirty(),
                onSubmitted: (_) => _next(),
                decoration: const InputDecoration(
                  labelText: '비밀번호 확인',
                  prefixIcon: Icon(Icons.lock_reset_rounded),
                ),
              ),
            ],
          ),
        ),
        1 => _StepSection(
          title: '어떻게 불러드릴까요? 😊',
          subtitle: '편하게 사용할 이름을 알려주세요.',
          child: Column(
            children: [
              TextField(
                controller: _nicknameController,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: '닉네임',
                  hintText: '예: 칼로리요정',
                  prefixIcon: Icon(Icons.face_rounded),
                ),
              ),
              if (_nicknameWarning() != null) ...[
                const SizedBox(height: AppSpacing.md),
                _InlineNotice(message: _nicknameWarning()!),
              ],
            ],
          ),
        ),
        2 => _StepSection(
          title: '오칼몇과 어떤 목표를 이루고 싶나요? 🎯',
          subtitle: '지금 가장 가까운 마음을 골라주세요.',
          child: _OptionList(
            options: const [
              _OptionData('체중 감량', '가볍고 건강하게 줄여볼래요.', '📉'),
              _OptionData('체중 유지', '지금의 리듬을 지키고 싶어요.', '⚖️'),
              _OptionData('체중 증량', '든든하게 늘려보고 싶어요.', '📈'),
              _OptionData('건강한 식습관 만들기', '먹는 흐름부터 차근차근 볼래요.', '🍽️'),
            ],
            selected: {_goal},
            onTap: (value) => setState(() => _goal = value),
          ),
        ),
        3 => _StepSection(
          title: '현재 몸 상태를 알려주세요 💪',
          subtitle: '더 정확한 칼로리 계산에 필요해요.',
          child: Column(
            children: [
              _NumberInputField(
                controller: _currentWeightController,
                label: '현재 체중',
                hintText: '70.0',
                suffixText: 'kg',
                allowDecimal: true,
              ),
              const SizedBox(height: AppSpacing.md),
              _NumberInputField(
                controller: _heightController,
                label: '키',
                hintText: '175.0',
                suffixText: 'cm',
                allowDecimal: true,
              ),
            ],
          ),
        ),
        4 => _StepSection(
          title: '목표 체중이 있나요? 🌱',
          subtitle: _goal == '체중 유지'
              ? '유지는 현재 체중과 비슷하게 적어도 좋아요.'
              : '기간도 함께 정하면 더 현실적인 목표를 잡을 수 있어요.',
          child: Column(
            children: [
              _NumberInputField(
                controller: _targetWeightController,
                label: '목표 체중',
                hintText: '65.0',
                suffixText: 'kg',
                allowDecimal: true,
                enabled: !_skipTargetWeight,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.md),
              _NumberInputField(
                controller: _goalDurationController,
                label: '목표 기간',
                hintText: '12',
                suffixText: '주',
                allowDecimal: false,
                enabled: !_skipTargetWeight,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: AppSpacing.md),
              _ChoiceChipCard(
                label: '아직 잘 모르겠어요',
                selected: _skipTargetWeight,
                onTap: () => setState(() {
                  _skipTargetWeight = !_skipTargetWeight;
                  if (_skipTargetWeight) {
                    _targetWeight = null;
                    _goalDurationWeeks = null;
                  } else {
                    _targetWeight ??= _currentWeight;
                    _goalDurationWeeks ??= 12;
                    _targetWeightController.text = _targetWeight!
                        .toStringAsFixed(1);
                    _goalDurationController.text = '${_goalDurationWeeks!}';
                  }
                }),
              ),
              if (_targetPlanHint() != null) ...[
                const SizedBox(height: AppSpacing.md),
                _InlineNotice(message: _targetPlanHint()!),
              ],
            ],
          ),
        ),
        5 => _StepSection(
          title: '조금 더 알려주세요 🙂',
          subtitle: '더 정확한 추천을 위해 필요해요.',
          child: Column(
            children: [
              _SegmentedCards(
                label: '성별',
                options: const {'MALE': '남성', 'FEMALE': '여성'},
                selected: _gender,
                onChanged: (value) => setState(() => _gender = value),
              ),
              const SizedBox(height: AppSpacing.md),
              _NumberInputField(
                controller: _ageController,
                label: '나이',
                hintText: '30',
                suffixText: '세',
                allowDecimal: false,
              ),
            ],
          ),
        ),
        6 => _StepSection(
          title: '평소 활동량은 어느 정도인가요? 🚶',
          subtitle: '한 주 기준으로 편하게 골라주세요.',
          child: _OptionList(
            options: const [
              _OptionData('거의 움직이지 않음', '대부분 앉아서 생활해요', '🪑', 'MIN'),
              _OptionData('가벼운 활동', '가끔 산책하거나 가벼운 운동을 해요', '🚶', 'LOW'),
              _OptionData('보통 활동', '주 2~3회 운동해요', '🏃', 'MEDIUM'),
              _OptionData('활동이 많은 편', '주 4~5회 운동하거나 많이 걸어요', '🥾', 'HIGH'),
              _OptionData('매우 활동적', '운동량이 많거나 육체활동이 많아요', '🔥', 'MAX'),
            ],
            selected: {_activityLevel},
            onTap: (value) => setState(() => _activityLevel = value),
          ),
        ),
        _ => _StepSection(
          title: '식단에서 가장 신경 쓰고 싶은 것은 무엇인가요? 🍱',
          subtitle: '여러 개 골라도 좋아요.',
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final label in const [
                '칼로리 줄이기',
                '단백질 챙기기',
                '탄수화물 조절하기',
                '균형 잡힌 식사',
                '야식/간식 줄이기',
                '아직 모르겠어요',
              ])
                _InterestChip(
                  label: label,
                  selected: _dietInterests.contains(label),
                  onTap: () => setState(() {
                    if (label == '아직 모르겠어요') {
                      _dietInterests
                        ..clear()
                        ..add(label);
                      return;
                    }
                    _dietInterests.remove('아직 모르겠어요');
                    _dietInterests.contains(label)
                        ? _dietInterests.remove(label)
                        : _dietInterests.add(label);
                  }),
                ),
            ],
          ),
        ),
      },
    );
  }

  void _markAccountStepDirty() {
    if (!_accountRegistered) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (_registeredEmail == email && _registeredPassword == password) {
      return;
    }

    setState(() {
      _accountRegistered = false;
      _registeredEmail = null;
      _registeredPassword = null;
    });
  }
}

class _ProgressHeader extends StatelessWidget {
  final int currentStep;
  final int totalSteps;
  final VoidCallback onBack;

  const _ProgressHeader({
    required this.currentStep,
    required this.totalSteps,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back_ios_new_rounded),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: AppRadius.bFull,
              child: LinearProgressIndicator(
                minHeight: 12,
                value: (currentStep + 1) / totalSteps,
                color: AppColors.primary,
                backgroundColor: AppColors.surfacePressed,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepSection extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _StepSection({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.xl),
        Text(title, style: AppTypography.h2),
        const SizedBox(height: AppSpacing.sm),
        Text(subtitle, style: AppTypography.bodyMuted),
        const SizedBox(height: AppSpacing.xxxl),
        child,
      ],
    );
  }
}

class _OptionData {
  final String title;
  final String subtitle;
  final String emoji;
  final String? value;

  const _OptionData(this.title, this.subtitle, this.emoji, [this.value]);
}

class _OptionList extends StatelessWidget {
  final List<_OptionData> options;
  final Set<String?> selected;
  final ValueChanged<String> onTap;

  const _OptionList({
    required this.options,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final option in options) ...[
          _SelectableOptionCard(
            title: option.title,
            subtitle: option.subtitle,
            emoji: option.emoji,
            selected: selected.contains(option.value ?? option.title),
            onTap: () => onTap(option.value ?? option.title),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _SelectableOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableOptionCard({
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryTint : AppColors.surface,
      borderRadius: AppRadius.bXl,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.bXl,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadius.bXl,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderMid,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.title),
                    const SizedBox(height: AppSpacing.xs),
                    Text(subtitle, style: AppTypography.caption),
                  ],
                ),
              ),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: selected ? AppColors.primary : AppColors.borderMid,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hintText;
  final String suffixText;
  final bool allowDecimal;
  final bool enabled;
  final ValueChanged<String>? onChanged;

  const _NumberInputField({
    required this.controller,
    required this.label,
    required this.hintText,
    required this.suffixText,
    required this.allowDecimal,
    this.enabled = true,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: TextField(
        controller: controller,
        enabled: enabled,
        keyboardType: TextInputType.numberWithOptions(decimal: allowDecimal),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          hintText: hintText,
          suffixText: suffixText,
        ),
      ),
    );
  }
}

class _ChoiceChipCard extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceChipCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _SelectableOptionCard(
      title: label,
      subtitle: '목표는 언제든 바꿀 수 있어요.',
      emoji: '🌫️',
      selected: selected,
      onTap: onTap,
    );
  }
}

class _SegmentedCards extends StatelessWidget {
  final String label;
  final Map<String, String> options;
  final String? selected;
  final ValueChanged<String> onChanged;

  const _SegmentedCards({
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.title),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            for (final entry in options.entries) ...[
              Expanded(
                child: _InterestChip(
                  label: entry.value,
                  selected: selected == entry.key,
                  onTap: () => onChanged(entry.key),
                ),
              ),
              if (entry.key != options.keys.last)
                const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }
}

class _InlineNotice extends StatelessWidget {
  final String message;

  const _InlineNotice({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: AppRadius.bLg,
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.34)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: AppColors.warningDark,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.caption.copyWith(
                color: AppColors.warningDark,
                fontWeight: AppTypography.semibold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InterestChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _InterestChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surfaceAlt,
      borderRadius: AppRadius.bFull,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.bFull,
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSpacing.minTap),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: AppRadius.bFull,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderMid,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: selected ? Colors.white : AppColors.textPrimary,
              fontWeight: AppTypography.bold,
            ),
          ),
        ),
      ),
    );
  }
}
