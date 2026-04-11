// ─────────────────────────────────────────────────────────────────────────────
// ProfileScreen
// Frame: "Profile" — independent screen frame
// Layers: Header / AchievementBanner / UserCard / InfoSection / GoalSection / AppSection / Actions
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import '../data/mock_data.dart';
import '../data/models.dart';
import '../data/auth_service.dart';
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
    if (key == '닉네임' || key == '이메일') {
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
      return;
    }

    // Determine picker items
    List<String> items = [];
    String unit = '';
    int initialIndex = 0;

    String cleanVal = currentValue.replaceAll(RegExp(r'[^0-9\.]'), '');
    
    if (key == '현재 체중' || key == '목표 체중') {
      unit = 'kg';
      for (double i = 40.0; i <= 150.0; i += 0.5) {
        items.add(i.toStringAsFixed(1));
      }
      initialIndex = items.indexOf(cleanVal);
      if (initialIndex < 0) initialIndex = items.length ~/ 2;
    } else if (key == '키') {
      unit = 'cm';
      for (double i = 120.0; i <= 250.0; i += 1.0) {
        items.add(i.toStringAsFixed(1));
      }
      initialIndex = items.indexOf(cleanVal);
      if (initialIndex < 0) initialIndex = items.length ~/ 2;
    } else if (key == '일일 목표 칼로리') {
      unit = 'kcal';
      for (int i = 1000; i <= 5000; i += 50) {
        items.add(i.toString());
      }
      initialIndex = items.indexOf(cleanVal);
      if (initialIndex < 0) initialIndex = items.length ~/ 2;
    } else if (key == '활동량') {
      items = ['거의 없음', '조금 활동적', '보통', '매우 활동적'];
      initialIndex = items.indexOf(currentValue);
      if (initialIndex < 0) initialIndex = 0;
    } else if (key == '성별') {
      items = ['남성', '여성', '기타'];
      initialIndex = items.indexOf(currentValue);
      if (initialIndex < 0) initialIndex = 0;
    }

    showModalBottomSheet(
      context:            context,
      isScrollControlled: true,
      backgroundColor:    Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: _PickerSheet(
           title: '$key 수정',
           unit: unit,
           items: items,
           initialIndex: initialIndex,
           onSave: (val) {
             setState(() => _info = _applyEdit(_info, key, val));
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
          _AchievementBanner(onViewStats: () => context.push('/stats')),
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

// ── PickerSheet ───────────────────────────────────────────────────────────────
class _PickerSheet extends StatefulWidget {
  final String title;
  final String unit;
  final List<String> items;
  final int initialIndex;
  final ValueChanged<String> onSave;
  final VoidCallback onCancel;

  const _PickerSheet({
    required this.title,
    required this.unit,
    required this.items,
    required this.initialIndex,
    required this.onSave,
    required this.onCancel,
  });

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 380,
      padding:    const EdgeInsets.fromLTRB(20, 20, 20, 32),
      decoration: const BoxDecoration(
        color:        AppColors.surface,
        borderRadius: BorderRadius.vertical(top: AppRadius.xxl),
      ),
      child: Column(
        children: [
          // Handle bar
          Center(
            child: Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: AppColors.border, borderRadius: AppRadius.bFull),
            ),
          ),
          // Title row
          Row(
            children: [
              Text(widget.title, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeTitle, fontWeight: AppTypography.bold, color: AppColors.textPrimary)),
              const Spacer(),
              IconButton(onPressed: widget.onCancel, icon: const Icon(Icons.close, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: 12),
          // Picker area
          Expanded(
            child: Stack(
              alignment: Alignment.center,
              children: [
                CupertinoPicker(
                  itemExtent: 48,
                  scrollController: FixedExtentScrollController(initialItem: widget.initialIndex),
                  onSelectedItemChanged: (idx) => setState(() => _currentIndex = idx),
                  children: widget.items.map((e) => Center(
                    child: Text(e, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: 24, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  )).toList(),
                ),
                // Unit overlay
                if (widget.unit.isNotEmpty)
                  Positioned(
                    right: 48,
                    child: Container(
                      alignment: Alignment.centerLeft,
                      child: Text(widget.unit, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppButton(
            label:     '저장하기',
            variant:   ButtonVariant.primary,
            fullWidth: true,
            size:      ButtonSize.lg,
            onPressed: () => widget.onSave(widget.items[_currentIndex]),
          ),
        ],
      ),
    );
  }
}
