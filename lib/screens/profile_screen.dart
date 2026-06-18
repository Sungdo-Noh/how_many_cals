// File description: Profile screen for account and personal information. It displays saved profile data and
// provides account actions such as logout and profile management.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_service.dart';
import '../data/models.dart';
import '../data/onboarding_storage.dart';
import '../data/weight_service.dart';
import '../routes/app_page_transition.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_snack_bar.dart';
import '../widgets/common/list_row.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/section_label.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const UserInfo _emptyUserInfo = UserInfo(
    nickname: '',
    currentWeight: 0,
    goalWeight: 0,
    dailyTargetKcal: 0,
    goal: '',
    goalDurationWeeks: null,
    height: 0,
    activityLevel: '',
    gender: '',
    age: 0,
    dietInterests: [],
    email: '',
  );

  static const _appItems = [
    _AppItem(icon: Icons.notifications_outlined, label: '알림 설정'),
    _AppItem(icon: Icons.lock_outline, label: '개인정보 처리방침'),
    _AppItem(icon: Icons.description_outlined, label: '이용약관'),
    _AppItem(icon: Icons.star_outline, label: '앱 평가하기'),
    _AppItem(
      icon: Icons.phone_android_outlined,
      label: '앱 버전',
      value: 'v1.0.0',
    ),
  ];

  UserInfo? _info;
  bool _isLoading = true;

  UserInfo get _displayInfo => _info ?? _emptyUserInfo;

  @override
  void initState() {
    super.initState();
    _loadProfile(showLoading: true);
  }

  Future<void> _loadProfile({bool showLoading = false}) async {
    if (showLoading && mounted) {
      setState(() => _isLoading = true);
    }

    final profile = await AuthService.fetchProfile().timeout(
      const Duration(seconds: 12),
      onTimeout: () => null,
    );
    final weightSummary = await WeightService.fetchSummary().timeout(
      const Duration(seconds: 12),
      onTimeout: () => null,
    );
    if (!mounted) return;

    final previous = _info;
    final merged = _mergeWeightSummary(profile, weightSummary);
    setState(() {
      _info = merged?.copyWith(
        goalDurationWeeks:
            merged.goalDurationWeeks ?? previous?.goalDurationWeeks,
      );
      _isLoading = false;
    });
  }

  UserInfo? _mergeWeightSummary(
    UserInfo? profile,
    WeightApiSummary? weightSummary,
  ) {
    if (profile == null) return null;
    return profile.copyWith(
      currentWeight: weightSummary?.currentWeight ?? profile.currentWeight,
      goalWeight: weightSummary?.targetWeight ?? profile.goalWeight,
    );
  }

  Future<void> _openEditProfile() async {
    final updated = await Navigator.of(context).push<UserInfo>(
      appPageRoute(
        builder: (_) =>
            _ProfileEditScreen(info: _displayInfo, hasProfile: _info != null),
      ),
    );

    if (!mounted || updated == null) return;
    setState(() => _info = updated);
    await _loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    final info = _displayInfo;

    return Scaffold(
      appBar: const ScreenHeader(title: '프로필', subtitle: '내 목표와 설정 관리'),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _loadProfile,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(8, 12, 8, AppSpacing.screen),
          children: [
            if (_isLoading)
              const _InfoNotice(message: '프로필 데이터를 불러오는 중이에요.')
            else if (_info == null)
              _InfoNotice(
                message: '저장된 프로필이 아직 없어요. 수정에서 기본 정보를 채워주세요.',
                onRetry: () => _loadProfile(showLoading: true),
              ),
            if (_isLoading || _info == null)
              const SizedBox(height: AppSpacing.lg),
            _ProfileSummaryCard(
              info: info,
              hasProfile: _info != null,
              onEdit: _openEditProfile,
            ),
            const SizedBox(height: AppSpacing.lg),
            _StatsShortcut(onTap: () => context.push('/stats')),
            const SizedBox(height: AppSpacing.xl),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: SectionLabel(label: '앱 설정'),
            ),
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: _AppSettingsList(items: _appItems),
            ),
            const SizedBox(height: AppSpacing.xl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: AppButton(
                label: '로그아웃',
                variant: ButtonVariant.danger,
                fullWidth: true,
                onPressed: () async {
                  await AuthService.logout();
                  await OnboardingStorage.clearProfile();
                  if (context.mounted) context.go('/welcome');
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextButton(
                onPressed: () {},
                child: Text(
                  '계정 탈퇴',
                  style: AppTypography.body.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoNotice extends StatelessWidget {
  final String message;
  final Future<void> Function()? onRetry;

  const _InfoNotice({required this.message, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      variant: CardVariant.tinted,
      shadow: false,
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: Text(message, style: AppTypography.bodyMuted)),
          if (onRetry != null)
            TextButton(onPressed: () => onRetry!(), child: const Text('다시 시도')),
        ],
      ),
    );
  }
}

class _ProfileSummaryCard extends StatelessWidget {
  final UserInfo info;
  final bool hasProfile;
  final VoidCallback onEdit;

  const _ProfileSummaryCard({
    required this.info,
    required this.hasProfile,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final nickname = _textOrFallback(info.nickname, '사용자');
    final email = _textOrFallback(info.email, '이메일 미연동');
    final remain = _remainingWeight(info);

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 435).clamp(0.78, 1.0);

        return Container(
          padding: EdgeInsets.fromLTRB(
            18 * scale,
            20 * scale,
            18 * scale,
            18 * scale,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20 * scale),
            border: Border.all(color: const Color(0xFFDCEED2)),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFE6F5DA), Color(0xFFF4FAED), Color(0xFFE7F6D9)],
              stops: [0, 0.56, 1],
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 84 * scale,
                    height: 84 * scale,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 14 * scale,
                          offset: Offset(0, 5 * scale),
                        ),
                      ],
                    ),
                    child: Icon(
                      hasProfile
                          ? Icons.account_circle_rounded
                          : Icons.person_rounded,
                      size: 45 * scale,
                      color: const Color(0xFF4CAF45),
                    ),
                  ),
                  SizedBox(width: 20 * scale),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 23 * scale,
                            height: 1.08,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF111111),
                          ),
                        ),
                        SizedBox(height: 9 * scale),
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 15 * scale,
                            height: 1.1,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF6C6C6C),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12 * scale),
                  _ProfileEditButton(scale: scale, onTap: onEdit),
                ],
              ),
              SizedBox(height: 19 * scale),
              Container(
                height: 137 * scale,
                padding: EdgeInsets.symmetric(
                  horizontal: 19 * scale,
                  vertical: 19 * scale,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(17 * scale),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 22 * scale,
                      offset: Offset(0, 8 * scale),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _MetricCell(
                        icon: Icons.trending_up_rounded,
                        label: '현재',
                        value: _weightOrUnset(info.currentWeight),
                        scale: scale,
                      ),
                    ),
                    _MetricDivider(scale: scale),
                    Expanded(
                      child: _MetricCell(
                        icon: Icons.adjust_rounded,
                        label: '목표',
                        value: _weightOrUnset(info.goalWeight),
                        scale: scale,
                      ),
                    ),
                    _MetricDivider(scale: scale),
                    Expanded(
                      child: _MetricCell(
                        icon: Icons.refresh_rounded,
                        label: '남은 변화',
                        value: remain,
                        scale: scale,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatsShortcut extends StatelessWidget {
  final VoidCallback onTap;

  const _StatsShortcut({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = (constraints.maxWidth / 435).clamp(0.78, 1.0);

        return Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20 * scale),
            child: Container(
              height: 100 * scale,
              padding: EdgeInsets.fromLTRB(
                20 * scale,
                21 * scale,
                19 * scale,
                21 * scale,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20 * scale),
                border: Border.all(color: const Color(0xFFF0F0F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 20 * scale,
                    offset: Offset(0, 6 * scale),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 54 * scale,
                    height: 54 * scale,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFF1F4ED)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 12 * scale,
                          offset: Offset(0, 4 * scale),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.trending_up_rounded,
                      color: const Color(0xFF4CAF45),
                      size: 25 * scale,
                    ),
                  ),
                  SizedBox(width: 21 * scale),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '실제 기록 보기',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 20 * scale,
                            height: 1.05,
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF161616),
                          ),
                        ),
                        SizedBox(height: 11 * scale),
                        Text(
                          '식사 기록과 칼로리 흐름을 확인해요.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: AppTypography.fontFamily,
                            fontSize: 14 * scale,
                            height: 1.05,
                            fontWeight: FontWeight.w500,
                            color: const Color(0xFF6A6A6A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12 * scale),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: const Color(0xFF3A3A3A),
                    size: 34 * scale,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProfileEditButton extends StatelessWidget {
  final double scale;
  final VoidCallback onTap;

  const _ProfileEditButton({required this.scale, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20 * scale),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20 * scale),
        child: Container(
          width: 81 * scale,
          height: 40 * scale,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20 * scale),
            border: Border.all(color: const Color(0xFFE9E9E9)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10 * scale,
                offset: Offset(0, 4 * scale),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.edit_rounded,
                size: 15 * scale,
                color: const Color(0xFF6C6C6C),
              ),
              SizedBox(width: 6 * scale),
              Text(
                '수정',
                style: TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 15 * scale,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF6C6C6C),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCell extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final double scale;

  const _MetricCell({
    required this.icon,
    required this.label,
    required this.value,
    required this.scale,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 34 * scale,
          height: 34 * scale,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF6E5),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20 * scale, color: const Color(0xFF4CAF45)),
        ),
        SizedBox(height: 13 * scale),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 16 * scale,
            height: 1.05,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF666666),
          ),
        ),
        SizedBox(height: 8 * scale),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 20 * scale,
            height: 1.05,
            fontWeight: FontWeight.w800,
            color: const Color(0xFF4CAF45),
          ),
        ),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  final double scale;

  const _MetricDivider({required this.scale});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 72 * scale,
      color: const Color(0xFFE6E6E6),
    );
  }
}

class _AppSettingsList extends StatelessWidget {
  final List<_AppItem> items;

  const _AppSettingsList({required this.items});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: items.asMap().entries.map((entry) {
          final item = entry.value;
          return ListRow(
            label: item.label,
            value: item.value,
            leading: Icon(item.icon, size: 20, color: AppColors.textSecondary),
            hasChevron: item.value == null,
            isLast: entry.key == items.length - 1,
          );
        }).toList(),
      ),
    );
  }
}

class _ProfileEditScreen extends StatefulWidget {
  final UserInfo info;
  final bool hasProfile;

  const _ProfileEditScreen({required this.info, required this.hasProfile});

  @override
  State<_ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<_ProfileEditScreen> {
  late String _nickname;
  late String _gender;
  late int _age;
  late double _height;
  late String _activityLevel;
  late double _currentWeight;
  late String _goal;
  late double _goalWeight;
  late int _goalDurationWeeks;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nickname = _safeNickname(widget.info.nickname);
    _gender = _genderApiValue(widget.info.gender);
    _age = widget.info.age > 0 ? widget.info.age : 30;
    _height = widget.info.height > 0 ? widget.info.height : 170;
    _activityLevel = _activityApiValue(widget.info.activityLevel);
    _currentWeight = widget.info.currentWeight > 0
        ? widget.info.currentWeight
        : 70;
    _goal = _goalLabel(widget.info.goal);
    _goalWeight = widget.info.goalWeight > 0
        ? widget.info.goalWeight
        : _currentWeight;
    _goalDurationWeeks = widget.info.goalDurationWeeks ?? 12;
  }

  Future<void> _save() async {
    final validationMessage = _validate();
    if (validationMessage != null) {
      _showSnack(validationMessage);
      return;
    }

    setState(() => _isSaving = true);
    final result = await AuthService.updateProfile(
      nickname: _nickname,
      gender: _gender,
      age: _age,
      height: _height.round(),
      weight: _currentWeight.round(),
      goalType: _goalTypeApiValue(_goal),
      activityLevel: _activityLevel,
    );

    if (!mounted) return;

    if (result['success'] != true) {
      setState(() => _isSaving = false);
      _showSnack(result['message'] as String? ?? '프로필을 저장하지 못했어요.');
      return;
    }

    if (_hasWeightChanged(_currentWeight, widget.info.currentWeight)) {
      final weightResult = await WeightService.saveWeightRecord(
        weight: _currentWeight,
        recordedDate: DateTime.now(),
      );
      if (!mounted) return;
      if (weightResult['success'] != true) {
        setState(() => _isSaving = false);
        _showSnack(weightResult['message'] as String? ?? '체중 기록을 저장하지 못했어요.');
        return;
      }
    }

    if (_hasWeightChanged(_goalWeight, widget.info.goalWeight)) {
      final goalResult = await WeightService.saveGoalWeight(_goalWeight);
      if (!mounted) return;
      if (goalResult['success'] != true) {
        setState(() => _isSaving = false);
        _showSnack(goalResult['message'] as String? ?? '목표 체중을 저장하지 못했어요.');
        return;
      }
    }

    setState(() => _isSaving = false);

    Navigator.of(context).pop(
      widget.info.copyWith(
        nickname: _nickname,
        currentWeight: _currentWeight,
        goalWeight: _goalWeight,
        height: _height,
        activityLevel: _activityLabel(_activityLevel),
        gender: _genderLabel(_gender),
        age: _age,
        goal: _goal,
        goalDurationWeeks: _goalDurationWeeks,
      ),
    );
  }

  bool _hasWeightChanged(double next, double previous) {
    if (previous <= 0) return next > 0;
    return (next - previous).abs() >= 0.05;
  }

  String? _validate() {
    final nickname = _nickname.trim();
    if (nickname.length < 2 || nickname.length > 12) {
      return '닉네임은 2~12자로 입력해주세요.';
    }
    if (_age < 1 || _age > 120) {
      return '나이는 1세에서 120세 사이로 입력해주세요.';
    }
    if (_height < 50 || _height > 230) {
      return '키는 50cm에서 230cm 사이로 입력해주세요.';
    }
    if (_currentWeight < 20 || _currentWeight > 300) {
      return '현재 체중은 20kg에서 300kg 사이로 입력해주세요.';
    }
    if (_goalWeight < 20 || _goalWeight > 300) {
      return '목표 체중은 20kg에서 300kg 사이로 입력해주세요.';
    }
    if (_goalDurationWeeks < 1 || _goalDurationWeeks > 104) {
      return '목표 기간은 1주에서 104주 사이로 입력해주세요.';
    }
    return null;
  }

  void _showSnack(String message) {
    showAppSnackBar(context, message);
  }

  Future<void> _editNickname() async {
    final value = await _showTextEditor(
      title: '닉네임',
      initialValue: _nickname,
      hintText: '2~12자',
      minLength: 2,
      maxLength: 12,
    );
    if (!mounted || value == null) return;
    setState(() => _nickname = value);
  }

  Future<void> _pickGender() async {
    final selected = await _showOptionPicker(
      title: '성별',
      selected: _gender,
      options: const [
        _PickerOption(value: 'MALE', label: '남자'),
        _PickerOption(value: 'FEMALE', label: '여자'),
      ],
    );
    if (!mounted || selected == null) return;
    setState(() => _gender = selected);
  }

  Future<void> _pickActivity() async {
    final selected = await _showOptionPicker(
      title: '평소 활동량',
      selected: _activityLevel,
      options: _activityOptions,
    );
    if (!mounted || selected == null) return;
    setState(() => _activityLevel = selected);
  }

  Future<void> _pickGoal() async {
    final selected = await _showOptionPicker(
      title: '목표',
      selected: _goalTypeApiValue(_goal),
      options: _goalOptions,
    );
    if (!mounted || selected == null) return;
    setState(() => _goal = _goalLabel(selected));
  }

  Future<void> _editAge() async {
    final value = await _showNumberEditor(
      title: '나이',
      initialValue: _age.toDouble(),
      suffix: '세',
      min: 1,
      max: 120,
      allowDecimal: false,
    );
    if (!mounted || value == null) return;
    setState(() => _age = value.round());
  }

  Future<void> _editHeight() async {
    final value = await _showNumberEditor(
      title: '키',
      initialValue: _height,
      suffix: 'cm',
      min: 50,
      max: 230,
      allowDecimal: false,
    );
    if (!mounted || value == null) return;
    setState(() => _height = value);
  }

  Future<void> _editCurrentWeight() async {
    final value = await _showNumberEditor(
      title: '현재 체중',
      initialValue: _currentWeight,
      suffix: 'kg',
      min: 20,
      max: 300,
      allowDecimal: true,
    );
    if (!mounted || value == null) return;
    setState(() => _currentWeight = value);
  }

  Future<void> _editGoalWeight() async {
    final value = await _showNumberEditor(
      title: '목표 체중',
      initialValue: _goalWeight,
      suffix: 'kg',
      min: 20,
      max: 300,
      allowDecimal: true,
    );
    if (!mounted || value == null) return;
    setState(() => _goalWeight = value);
  }

  Future<void> _editGoalDuration() async {
    final value = await _showNumberEditor(
      title: '목표 기간',
      initialValue: _goalDurationWeeks.toDouble(),
      suffix: '주',
      min: 1,
      max: 104,
      allowDecimal: false,
    );
    if (!mounted || value == null) return;
    setState(() => _goalDurationWeeks = value.round());
  }

  Future<String?> _showOptionPicker({
    required String title,
    required String selected,
    required List<_PickerOption> options,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: Container(
            margin: const EdgeInsets.all(AppSpacing.screen),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.bXl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.title),
                const SizedBox(height: AppSpacing.md),
                for (final option in options)
                  _PickerOptionRow(
                    option: option,
                    selected: option.value == selected,
                    onTap: () => Navigator.of(context).pop(option.value),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<double?> _showNumberEditor({
    required String title,
    required double initialValue,
    required String suffix,
    required double min,
    required double max,
    required bool allowDecimal,
  }) {
    return showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _NumberEditorSheet(
        title: title,
        initialValue: initialValue,
        suffix: suffix,
        min: min,
        max: max,
        allowDecimal: allowDecimal,
      ),
    );
  }

  Future<String?> _showTextEditor({
    required String title,
    required String initialValue,
    required String hintText,
    required int minLength,
    required int maxLength,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _TextEditorSheet(
        title: title,
        initialValue: initialValue,
        hintText: hintText,
        minLength: minLength,
        maxLength: maxLength,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.lg,
                  AppSpacing.screen,
                  AppSpacing.xxxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '기본 프로필을\n먼저 확인해 주세요',
                      textAlign: TextAlign.center,
                      style: AppTypography.h2.copyWith(
                        fontSize: 24,
                        height: 1.25,
                        color: Colors.black,
                      ),
                    ),
                    const SizedBox(height: 46),
                    Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF4F5F7),
                        borderRadius: AppRadius.bXxl,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xl,
                        vertical: AppSpacing.lg,
                      ),
                      child: Column(
                        children: [
                          _EditProfileRow(
                            label: '닉네임',
                            value: _nickname,
                            onTap: _editNickname,
                          ),
                          _EditProfileRow(
                            label: '성별',
                            value: _genderLabel(_gender),
                            onTap: _pickGender,
                          ),
                          _EditProfileRow(
                            label: '나이',
                            value: '$_age 세',
                            onTap: _editAge,
                          ),
                          _EditProfileRow(
                            label: '키',
                            value: '${_height.round()} cm',
                            onTap: _editHeight,
                          ),
                          _EditProfileRow(
                            label: '평소 활동량',
                            value: _activityLabel(_activityLevel),
                            onTap: _pickActivity,
                          ),
                          _EditProfileRow(
                            label: '현재 체중',
                            value: '${_currentWeight.toStringAsFixed(1)} kg',
                            onTap: _editCurrentWeight,
                          ),
                          _EditProfileRow(
                            label: '목표',
                            value: _goal,
                            onTap: _pickGoal,
                          ),
                          _EditProfileRow(
                            label: '목표 체중',
                            value: '${_goalWeight.toStringAsFixed(1)} kg',
                            onTap: _editGoalWeight,
                          ),
                          _EditProfileRow(
                            label: '목표 기간',
                            value: '$_goalDurationWeeks주',
                            onTap: _editGoalDuration,
                            isLast: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              color: AppColors.background,
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.md,
                AppSpacing.screen,
                AppSpacing.lg,
              ),
              child: AppButton(
                label: _isSaving ? '저장 중이에요...' : '프로필 저장하기',
                variant: ButtonVariant.secondary,
                size: ButtonSize.lg,
                fullWidth: true,
                enabled: !_isSaving,
                onPressed: _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberEditorSheet extends StatefulWidget {
  final String title;
  final double initialValue;
  final String suffix;
  final double min;
  final double max;
  final bool allowDecimal;

  const _NumberEditorSheet({
    required this.title,
    required this.initialValue,
    required this.suffix,
    required this.min,
    required this.max,
    required this.allowDecimal,
  });

  @override
  State<_NumberEditorSheet> createState() => _NumberEditorSheetState();
}

class _NumberEditorSheetState extends State<_NumberEditorSheet> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.allowDecimal
          ? widget.initialValue.toStringAsFixed(1)
          : widget.initialValue.round().toString(),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final parsed = double.tryParse(_controller.text.trim());
    if (parsed == null || parsed < widget.min || parsed > widget.max) {
      setState(() {
        _error =
            '${widget.min.toStringAsFixed(0)}~${widget.max.toStringAsFixed(0)}${widget.suffix} 사이로 입력해주세요.';
      });
      return;
    }

    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Container(
        margin: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.screen,
          AppSpacing.screen,
          AppSpacing.screen + bottomInset,
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.bXl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: AppTypography.title),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _controller,
              autofocus: true,
              keyboardType: TextInputType.numberWithOptions(
                decimal: widget.allowDecimal,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(
                  widget.allowDecimal
                      ? RegExp(r'^\d*\.?\d{0,1}')
                      : RegExp(r'\d+'),
                ),
              ],
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _apply(),
              decoration: InputDecoration(
                suffixText: widget.suffix,
                errorText: _error,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(label: '적용', fullWidth: true, onPressed: _apply),
          ],
        ),
      ),
    );
  }
}

class _TextEditorSheet extends StatefulWidget {
  final String title;
  final String initialValue;
  final String hintText;
  final int minLength;
  final int maxLength;

  const _TextEditorSheet({
    required this.title,
    required this.initialValue,
    required this.hintText,
    required this.minLength,
    required this.maxLength,
  });

  @override
  State<_TextEditorSheet> createState() => _TextEditorSheetState();
}

class _TextEditorSheetState extends State<_TextEditorSheet> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final value = _controller.text.trim();
    if (value.length < widget.minLength || value.length > widget.maxLength) {
      setState(() {
        _error = '${widget.minLength}~${widget.maxLength}자로 입력해주세요.';
      });
      return;
    }

    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Container(
        margin: EdgeInsets.fromLTRB(
          AppSpacing.screen,
          AppSpacing.screen,
          AppSpacing.screen,
          AppSpacing.screen + bottomInset,
        ),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.bXl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: AppTypography.title),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _controller,
              autofocus: true,
              maxLength: widget.maxLength,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _apply(),
              decoration: InputDecoration(
                hintText: widget.hintText,
                errorText: _error,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(label: '적용', fullWidth: true, onPressed: _apply),
          ],
        ),
      ),
    );
  }
}

class _EditProfileRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool isLast;

  const _EditProfileRow({
    required this.label,
    required this.value,
    required this.onTap,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final row = InkWell(
      onTap: onTap,
      borderRadius: AppRadius.bLg,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Row(
          children: [
            const Text(
              '•',
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Text(
                label,
                style: AppTypography.body.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: AppTypography.bold,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppTypography.body.copyWith(
                  color: Colors.black,
                  fontWeight: AppTypography.bold,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            const Icon(
              Icons.chevron_right_rounded,
              color: Colors.black,
              size: 26,
            ),
          ],
        ),
      ),
    );

    return Column(
      children: [
        row,
        if (!isLast) const Divider(height: 1, color: Colors.transparent),
      ],
    );
  }
}

class _PickerOptionRow extends StatelessWidget {
  final _PickerOption option;
  final bool selected;
  final VoidCallback onTap;

  const _PickerOptionRow({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primaryTint : AppColors.surface,
      borderRadius: AppRadius.bLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.bLg,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  option.label,
                  style: AppTypography.body.copyWith(
                    fontWeight: AppTypography.bold,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerOption {
  final String value;
  final String label;

  const _PickerOption({required this.value, required this.label});
}

class _AppItem {
  final IconData icon;
  final String label;
  final String? value;

  const _AppItem({required this.icon, required this.label, this.value});
}

const _activityOptions = [
  _PickerOption(value: 'MIN', label: '거의 움직이지 않음'),
  _PickerOption(value: 'LOW', label: '가벼운 활동'),
  _PickerOption(value: 'MEDIUM', label: '보통 활동'),
  _PickerOption(value: 'HIGH', label: '활동이 많은 편'),
  _PickerOption(value: 'MAX', label: '매우 활동적'),
];

const _goalOptions = [
  _PickerOption(value: 'DIET', label: '체중 감량'),
  _PickerOption(value: 'MAINTAIN', label: '체중 유지'),
  _PickerOption(value: 'BULK', label: '체중 증량'),
  _PickerOption(value: 'HABIT', label: '건강한 식습관 만들기'),
];

String _safeNickname(String value) {
  final trimmed = value.trim();
  return trimmed.length >= 2 ? trimmed : '사용자';
}

String _goalTypeApiValue(String value) {
  final normalized = value.trim().toUpperCase();
  return switch (normalized) {
    'DIET' => 'DIET',
    'MAINTAIN' => 'MAINTAIN',
    'BULK' => 'BULK',
    'HABIT' => 'HABIT',
    _ when value.contains('감량') => 'DIET',
    _ when value.contains('유지') => 'MAINTAIN',
    _ when value.contains('증량') => 'BULK',
    _ when value.contains('습관') => 'HABIT',
    _ => 'HABIT',
  };
}

String _goalLabel(String value) {
  final apiValue = _goalTypeApiValue(value);
  return _goalOptions
      .firstWhere(
        (option) => option.value == apiValue,
        orElse: () => _goalOptions[3],
      )
      .label;
}

String _textOrFallback(String value, String fallback) {
  final trimmed = value.trim();
  return trimmed.isEmpty || trimmed == '미설정' ? fallback : trimmed;
}

String _weightOrUnset(double value) {
  return value > 0 ? '${value.toStringAsFixed(1)} kg' : '미설정';
}

String _remainingWeight(UserInfo info) {
  if (info.currentWeight <= 0 || info.goalWeight <= 0) return '미설정';
  return '${(info.goalWeight - info.currentWeight).abs().toStringAsFixed(1)} kg';
}

String _genderLabel(String value) {
  return switch (_genderApiValue(value)) {
    'MALE' => '남자',
    'FEMALE' => '여자',
    _ => '미설정',
  };
}

String _genderApiValue(String value) {
  final normalized = value.trim().toUpperCase();
  if (normalized == 'MALE' || value.contains('남')) return 'MALE';
  if (normalized == 'FEMALE' || value.contains('여')) return 'FEMALE';
  return 'MALE';
}

String _activityLabel(String value) {
  final apiValue = _activityApiValue(value);
  return _activityOptions
      .firstWhere(
        (option) => option.value == apiValue,
        orElse: () => _activityOptions[2],
      )
      .label;
}

String _activityApiValue(String value) {
  final normalized = value.trim().toUpperCase();
  for (final option in _activityOptions) {
    if (normalized == option.value || value.trim() == option.label) {
      return option.value;
    }
  }
  return 'MEDIUM';
}
