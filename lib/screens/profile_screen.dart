import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/auth_service.dart';
import '../data/mock_data.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/list_row.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/section_label.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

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

  @override
  Widget build(BuildContext context) {
    const info = MockData.initialUserInfo;

    return Scaffold(
      appBar: const ScreenHeader(title: '프로필', subtitle: '내 정보와 목표 관리'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          _StatsBanner(onTap: () => context.push('/stats')),
          const SizedBox(height: AppSpacing.lg),
          const _UserCard(info: info),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(label: '내 정보'),
          const SizedBox(height: AppSpacing.sm),
          _InfoList(info: info),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(label: '목표 설정'),
          const SizedBox(height: AppSpacing.sm),
          _GoalList(info: info),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(label: '앱 설정'),
          const SizedBox(height: AppSpacing.sm),
          _AppSettingsList(items: _appItems),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: '로그아웃',
            variant: ButtonVariant.danger,
            fullWidth: true,
            onPressed: () async {
              await AuthService.logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton(onPressed: () {}, child: const Text('계정 탈퇴')),
        ],
      ),
    );
  }
}

class _StatsBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _StatsBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      variant: CardVariant.tinted,
      padding: const EdgeInsets.all(AppSpacing.xl),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '통계',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '실제 기록 보기',
                  style: AppTypography.display.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '최근 식사 기록과 칼로리 흐름을 확인할 수 있어요.',
                  style: AppTypography.bodyMuted,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textSecondary,
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserInfo info;

  const _UserCard({required this.info});

  @override
  Widget build(BuildContext context) {
    final remain = (info.goalWeight - info.currentWeight).abs();

    return AppCard(
      child: Row(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.borderMid, width: 2),
            ),
            child: const Icon(
              Icons.person_rounded,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(info.nickname, style: AppTypography.title),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '현재 ${info.currentWeight.toStringAsFixed(1)}kg · 목표 ${info.goalWeight.toStringAsFixed(1)}kg',
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '목표까지 ${remain.toStringAsFixed(1)}kg',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: AppTypography.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoList extends StatelessWidget {
  final UserInfo info;

  const _InfoList({required this.info});

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('닉네임', info.nickname),
      ('현재 체중', '${info.currentWeight.toStringAsFixed(1)} kg'),
      ('목표 체중', '${info.goalWeight.toStringAsFixed(1)} kg'),
      ('일일 목표 칼로리', '${info.dailyTargetKcal} kcal'),
      ('키', '${info.height.toStringAsFixed(1)} cm'),
      ('나이', '${info.age}세'),
      ('활동량', info.activityLevel),
      ('성별', info.gender),
      ('이메일', info.email),
    ];

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: rows.asMap().entries.map((entry) {
          final row = entry.value;
          return ListRow(
            label: row.$1,
            value: row.$2,
            hasChevron: false,
            isLast: entry.key == rows.length - 1,
          );
        }).toList(),
      ),
    );
  }
}

class _GoalList extends StatelessWidget {
  final UserInfo info;

  const _GoalList({required this.info});

  @override
  Widget build(BuildContext context) {
    final rows = [
      ('목표', info.goal),
      ('목표 체중', '${info.goalWeight.toStringAsFixed(1)} kg'),
      ('목표 기간', '${info.goalDurationWeeks ?? 0}주'),
      ('식단 관심사', info.dietInterests.join(', ')),
    ];

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: rows.asMap().entries.map((entry) {
          final row = entry.value;
          return ListRow(
            label: row.$1,
            value: row.$2,
            hasChevron: false,
            isLast: entry.key == rows.length - 1,
          );
        }).toList(),
      ),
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
            leading: Icon(
              item.icon,
              size: 20,
              color: AppColors.textSecondary,
            ),
            hasChevron: item.value == null,
            isLast: entry.key == items.length - 1,
          );
        }).toList(),
      ),
    );
  }
}

class _AppItem {
  final IconData icon;
  final String label;
  final String? value;

  const _AppItem({required this.icon, required this.label, this.value});
}
