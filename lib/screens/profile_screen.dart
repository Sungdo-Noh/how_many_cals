// ─────────────────────────────────────────────────────────────────────────────
// ProfileScreen
// Frame: "Profile" — independent screen frame
// Layers: Header / AchievementBanner / UserCard / InfoSection / GoalSection / AppSection / Actions
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/mock_data.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/list_row.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/section_label.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  UserInfo _info = MockData.initialUserInfo;

  static const List<Map<String, String>> _goalItems = [
    {'label': '다이어트 시작일', 'value': '2026.03.01'},
    {'label': '목표 종료일',     'value': '2026.06.01'},
    {'label': '목표 기간',       'value': '92일'},
  ];

  static const List<_AppItem> _appItems = [
    _AppItem(icon: Icons.notifications_outlined,    label: '알림 설정'),
    _AppItem(icon: Icons.lock_outline,              label: '개인정보 처리방침'),
    _AppItem(icon: Icons.description_outlined,      label: '이용약관'),
    _AppItem(icon: Icons.star_outline,              label: '앱 평가하기'),
    _AppItem(icon: Icons.upload_outlined,           label: '데이터 내보내기 / 백업'),
    _AppItem(icon: Icons.refresh,                   label: '데이터 복원'),
    _AppItem(icon: Icons.phone_android_outlined,    label: '앱 버전', value: 'v1.0.0'),
  ];

  // ── Edit modal ─────────────────────────────────────────────────────────────
  void _openEdit(String key, String currentValue) {
    final ctrl = TextEditingController(text: currentValue);
    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _EditSheet(
          title:      '$key 수정',
          controller: ctrl,
          onSave: () {
            setState(() => _info = _applyEdit(_info, key, ctrl.text.trim()));
            Navigator.pop(context);
          },
          onCancel: () => Navigator.pop(context),
        ),
      ),
    );
  }

  UserInfo _applyEdit(UserInfo info, String key, String val) {
    return switch (key) {
      '닉네임'          => info.copyWith(nickname:        val),
      '현재 체중'        => info.copyWith(currentWeight:   double.tryParse(val.replaceAll(' kg', '')) ?? info.currentWeight),
      '목표 체중'        => info.copyWith(goalWeight:      double.tryParse(val.replaceAll(' kg', '')) ?? info.goalWeight),
      '일일 목표 칼로리'  => info.copyWith(dailyTargetKcal: int.tryParse(val.replaceAll(RegExp(r'[^\d]'), '')) ?? info.dailyTargetKcal),
      '키'             => info.copyWith(height:          double.tryParse(val.replaceAll(' cm', '')) ?? info.height),
      '활동량'          => info.copyWith(activityLevel:   val),
      '성별'           => info.copyWith(gender:          val),
      '이메일'          => info.copyWith(email:           val),
      _               => info,
    };
  }

  Map<String, String> get _infoMap => {
    '닉네임':          _info.nickname,
    '현재 체중':        '${_info.currentWeight} kg',
    '목표 체중':        '${_info.goalWeight} kg',
    '일일 목표 칼로리':  '${_info.dailyTargetKcal} kcal',
    '키':             '${_info.height} cm',
    '활동량':          _info.activityLevel,
    '성별':            _info.gender,
    '이메일':          _info.email,
  };

  static const _infoOrder = [
    '닉네임', '현재 체중', '목표 체중', '일일 목표 칼로리', '키', '활동량', '성별', '이메일',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: const ScreenHeader(title: '프로필'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // ── AchievementBanner ────────────────────────────────────────────
          _AchievementBanner(onViewStats: () => context.go('/diet')),
          const SizedBox(height: AppSpacing.lg),

          // ── UserCard ─────────────────────────────────────────────────────
          _UserCard(
            name:    _info.nickname,
            current: '${_info.currentWeight} kg',
            goal:    '${_info.goalWeight} kg',
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── InfoSection ──────────────────────────────────────────────────
          const SectionLabel(label: '내 정보 수정'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            borderRadius: AppRadius.bXl,
            child: Column(
              children: _infoOrder.asMap().entries.map((e) {
                return ListRow(
                  label:      e.value,
                  value:      _infoMap[e.value],
                  isLast:     e.key == _infoOrder.length - 1,
                  onTap:      () => _openEdit(e.value, _infoMap[e.value]!),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── GoalSection ──────────────────────────────────────────────────
          AppCard(
            padding: EdgeInsets.zero,
            borderRadius: AppRadius.bXl,
            child: Column(
              children: _goalItems.asMap().entries.map((e) {
                return ListRow(
                  label:       e.value['label']!,
                  value:       e.value['value'],
                  hasChevron:  false,
                  isLast:      e.key == _goalItems.length - 1,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── AppSection ───────────────────────────────────────────────────
          const SectionLabel(label: '계정 / 앱 정보'),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            padding: EdgeInsets.zero,
            borderRadius: AppRadius.bXl,
            child: Column(
              children: _appItems.asMap().entries.map((e) {
                return _AppListRow(
                  item:   e.value,
                  isLast: e.key == _appItems.length - 1,
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── Actions ──────────────────────────────────────────────────────
          AppButton(label: '로그아웃', variant: ButtonVariant.danger, fullWidth: true),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: TextButton(
              onPressed: () {},
              child: const Text('계정 탈퇴', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, color: AppColors.textMuted)),
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _AppItem {
  final IconData icon;
  final String   label;
  final String?  value;
  const _AppItem({required this.icon, required this.label, this.value});
}

class _AchievementBanner extends StatelessWidget {
  final VoidCallback onViewStats;

  const _AchievementBanner({required this.onViewStats});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryBanner],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.bXl,
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🏆 목표 달성', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, color: Color(0xCCFFFFFF))),
              const SizedBox(height: 4),
              const Text('0일', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: 36, fontWeight: AppTypography.bold, color: Colors.white)),
            ],
          ),
          const Spacer(),
          GestureDetector(
            onTap: onViewStats,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                border:       Border.all(color: Colors.white.withValues(alpha: 0.8), width: 2),
                borderRadius: AppRadius.bFull,
              ),
              child: const Text('통계 보기 →', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, fontWeight: AppTypography.semibold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final String name;
  final String current;
  final String goal;

  const _UserCard({required this.name, required this.current, required this.goal});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 72, height: 72,
                decoration: BoxDecoration(
                  color:  AppColors.primaryLight,
                  shape:  BoxShape.circle,
                  border: Border.all(color: AppColors.borderMid, width: 3),
                ),
                child: const Center(child: Text('👤', style: TextStyle(fontSize: 32))),
              ),
              Positioned(
                right: 0, bottom: 0,
                child: Container(
                  width: 22, height: 22,
                  decoration: BoxDecoration(
                    color:  AppColors.primary,
                    shape:  BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  child: const Center(child: Text('+', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
                ),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.lg),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeTitle, fontWeight: AppTypography.bold, color: AppColors.textPrimary)),
              const SizedBox(height: 3),
              Text('현재 $current → 목표 $goal', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, color: AppColors.textSecondary)),
              const SizedBox(height: 3),
              const Text('목표까지 5.0 kg 남음', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, fontWeight: AppTypography.medium, color: AppColors.primaryBanner)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppListRow extends StatelessWidget {
  final _AppItem item;
  final bool     isLast;

  const _AppListRow({required this.item, required this.isLast});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Icon(item.icon, size: 18, color: AppColors.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Text(item.label, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBody, fontWeight: AppTypography.medium, color: AppColors.textPrimary)),
                const Spacer(),
                item.value != null
                    ? Text(item.value!, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, color: AppColors.textMuted))
                    : const Icon(Icons.chevron_right, size: 18, color: AppColors.textHint),
              ],
            ),
          ),
        ),
        if (!isLast) const Divider(height: 1, thickness: 1, indent: AppSpacing.lg, color: AppColors.borderMid),
      ],
    );
  }
}

// ── EditSheet ─────────────────────────────────────────────────────────────────
class _EditSheet extends StatelessWidget {
  final String title;
  final TextEditingController controller;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  const _EditSheet({
    required this.title,
    required this.controller,
    required this.onSave,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:    const EdgeInsets.fromLTRB(20, 20, 20, 32),
      decoration: const BoxDecoration(
        color:        AppColors.surface,
        borderRadius: BorderRadius.vertical(top: AppRadius.xxl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: AppColors.border, borderRadius: AppRadius.bFull),
            ),
          ),
          Row(
            children: [
              Text(title, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeTitle, fontWeight: AppTypography.bold, color: AppColors.textPrimary)),
              const Spacer(),
              IconButton(onPressed: onCancel, icon: const Icon(Icons.close, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color:        AppColors.surfaceAlt,
              borderRadius: AppRadius.bLg,
              border:       Border.all(color: AppColors.primaryLight, width: 2),
            ),
            child: TextField(
              controller:  controller,
              autofocus:   true,
              decoration:  const InputDecoration.collapsed(hintText: ''),
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize:   AppTypography.sizeTitle,
                fontWeight: AppTypography.medium,
                color:      AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label:     '저장하기',
            variant:   ButtonVariant.primary,
            fullWidth: true,
            size:      ButtonSize.lg,
            onPressed: onSave,
          ),
        ],
      ),
    );
  }
}
