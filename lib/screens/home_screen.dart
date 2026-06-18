// File description: Main dashboard screen of the app. It displays weekly dates, calories, macro nutrients,
// goal progress, meal records, refresh behavior, and record deletion actions.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../data/calorie_goal_rules.dart';
import '../data/food_service.dart';
import '../data/home_refresh_notifier.dart';
import '../data/models.dart';
import '../data/user_data_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_snack_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _initialWeekPage = 10000;
  static const List<String> _mealOrder = [
    '\uC544\uCE68',
    '\uC810\uC2EC',
    '\uC800\uB141',
    '\uAC04\uC2DD',
  ];
  static HomeDashboardData? _cachedHomeData;
  static DateTime? _cachedVisibleWeekDate;
  static int? _cachedSelectedDate;

  final GlobalKey _mealRecordCardKey = GlobalKey();
  late final PageController _weekPageController;
  int _currentWeekPage = _initialWeekPage;
  DateTime _visibleWeekDate = _cachedVisibleWeekDate ?? DateTime.now();
  late int _selectedDate = _cachedSelectedDate ?? DateTime.now().day;
  bool _mealExpanded = false;
  String _selectedMealType = '\uC810\uC2EC';
  late HomeDashboardData _homeData =
      _cachedHomeData ??
      HomeDashboardData.empty(_cachedVisibleWeekDate ?? DateTime.now());
  bool _isLoading = false;
  int _loadRequestId = 0;
  int? _deletingRecordId;
  MealRecordCelebration? _celebration;
  bool _celebrationVisible = false;

  DayData? get _selectedDayData => _homeData.dayData[_selectedDate];
  int get _kcal => _selectedDayData?.kcal ?? 0;
  int get _targetKcal => _selectedDayData?.targetKcal ?? 0;
  double get _carb => _selectedDayData?.carb ?? 0;
  double get _protein => _selectedDayData?.protein ?? 0;
  double get _fat => _selectedDayData?.fat ?? 0;
  int get _remainingKcal => (_targetKcal - _kcal).clamp(0, 99999).toInt();
  int get _progressPercent =>
      _targetKcal == 0 ? 0 : ((_kcal / _targetKcal) * 100).round();
  int get _completionStreak =>
      _homeData.displayCurrentGoalStreak(today: DateTime.now());

  List<MealEntry> get _mealRecords => (_selectedDayData?.meals ?? const [])
      .where((meal) => meal.mealType == _selectedMealType)
      .toList();
  WeekDay get _selectedWeekDay => _homeData.weekDays.firstWhere(
    (day) => day.date == _selectedDate,
    orElse: () => const WeekDay(dayLabel: '', date: 0, isToday: false),
  );
  DateTime get _selectedFullDate =>
      _selectedWeekDay.dateTime ?? _visibleWeekDate;
  String get _headerMonthText =>
      '${_selectedFullDate.year}\uB144 ${_selectedFullDate.month}\uC6D4';

  @override
  void initState() {
    super.initState();
    _weekPageController = PageController(initialPage: _initialWeekPage);
    HomeRefreshNotifier.signal.addListener(_handleHomeRefresh);
    _loadHomeData(showLoading: _cachedHomeData == null);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showPendingCelebration();
    });
  }

  @override
  void dispose() {
    HomeRefreshNotifier.signal.removeListener(_handleHomeRefresh);
    _weekPageController.dispose();
    super.dispose();
  }

  void _scrollMealRecordsIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final context = _mealRecordCardKey.currentContext;
      if (context == null) return;
      Scrollable.ensureVisible(
        context,
        alignment: 1,
        alignmentPolicy: ScrollPositionAlignmentPolicy.explicit,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _handleHomeRefresh() {
    if (!mounted) return;
    _loadHomeData(showLoading: false);
    _showPendingCelebration();
  }

  Future<void> _showPendingCelebration() async {
    final celebration = HomeRefreshNotifier.takePendingCelebration();
    if (celebration == null || !mounted) return;

    ScaffoldMessenger.of(context).clearSnackBars();
    HapticFeedback.mediumImpact();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    HapticFeedback.selectionClick();
    if (!mounted) return;

    setState(() {
      _celebration = celebration;
      _celebrationVisible = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 2400));
    if (!mounted || _celebration != celebration) return;
    setState(() => _celebrationVisible = false);

    await Future<void>.delayed(const Duration(milliseconds: 320));
    if (!mounted || _celebration != celebration) return;
    setState(() => _celebration = null);
  }

  Future<void> _loadHomeData({bool showLoading = true}) async {
    final requestId = ++_loadRequestId;
    if (showLoading) {
      setState(() => _isLoading = true);
    }
    final data = await UserDataService.fetchHomeDashboard(_visibleWeekDate);
    if (!mounted || requestId != _loadRequestId) return;
    if (!showLoading && _cachedHomeData != null && _isPlaceholderData(data)) {
      setState(() => _isLoading = false);
      return;
    }
    final selectedDate = _defaultSelectedDate(data);
    _cacheHomeData(
      data: data,
      visibleWeekDate: _visibleWeekDate,
      selectedDate: selectedDate,
    );
    setState(() {
      _homeData = data;
      _selectedDate = selectedDate;
      _isLoading = false;
    });
  }

  static void _cacheHomeData({
    required HomeDashboardData data,
    required DateTime visibleWeekDate,
    required int selectedDate,
  }) {
    _cachedHomeData = data;
    _cachedVisibleWeekDate = visibleWeekDate;
    _cachedSelectedDate = selectedDate;
  }

  static bool _isPlaceholderData(HomeDashboardData data) {
    final hasAnyDayValue = data.dayData.values.any(
      (day) =>
          day.kcal > 0 ||
          day.targetKcal > 0 ||
          day.carb > 0 ||
          day.protein > 0 ||
          day.fat > 0 ||
          day.meals.isNotEmpty,
    );

    return !hasAnyDayValue &&
        data.macroTargetCarb == 0 &&
        data.macroTargetProtein == 0 &&
        data.macroTargetFat == 0 &&
        data.totalRecordDays == 0 &&
        data.currentGoalStreakDays == null &&
        data.maxGoalStreakDays == null;
  }

  int _defaultSelectedDate(HomeDashboardData data) {
    for (final day in data.weekDays) {
      if (day.isToday) return day.date;
    }

    final weekdayIndex = (DateTime.now().weekday - 1).clamp(0, 6).toInt();
    if (data.weekDays.length > weekdayIndex) {
      return data.weekDays[weekdayIndex].date;
    }

    return data.weekDays.isNotEmpty
        ? data.weekDays.first.date
        : DateTime.now().day;
  }

  DateTime _weekStart(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  int _weekPageForDate(DateTime date) {
    final baseWeek = _weekStart(DateTime.now());
    final targetWeek = _weekStart(date);
    return _initialWeekPage + (targetWeek.difference(baseWeek).inDays ~/ 7);
  }

  Future<void> _showWeekAtPage(int page) async {
    final offset = page - _initialWeekPage;
    final nextVisibleDate = DateTime.now().add(Duration(days: offset * 7));
    setState(() {
      _currentWeekPage = page;
      _visibleWeekDate = nextVisibleDate;
      _isLoading = true;
    });

    final requestId = ++_loadRequestId;
    final nextData = await UserDataService.fetchHomeDashboard(nextVisibleDate);
    if (!mounted || requestId != _loadRequestId) return;

    final selectedDate = _defaultSelectedDate(nextData);
    _cacheHomeData(
      data: nextData,
      visibleWeekDate: nextVisibleDate,
      selectedDate: selectedDate,
    );
    setState(() {
      _homeData = nextData;
      _selectedDate = selectedDate;
      _mealExpanded = false;
      _isLoading = false;
    });
  }

  Future<void> _selectCalendarDate(DateTime date) async {
    final page = _weekPageForDate(date);
    final requestId = ++_loadRequestId;
    final data = await UserDataService.fetchHomeDashboard(date);
    if (!mounted || requestId != _loadRequestId) return;

    _cacheHomeData(data: data, visibleWeekDate: date, selectedDate: date.day);
    setState(() {
      _currentWeekPage = page;
      _visibleWeekDate = date;
      _homeData = data;
      _selectedDate = date.day;
      _mealExpanded = false;
      _isLoading = false;
    });

    if (_weekPageController.hasClients) {
      _weekPageController.jumpToPage(page);
    }
  }

  Future<void> _deleteMealRecord(MealEntry record) async {
    final recordId = record.recordId;
    if (recordId == null) {
      showAppSnackBar(context, '삭제할 식사 기록 ID를 찾지 못했어요.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('식사 기록 삭제'),
          content: Text('${record.foodName} 기록을 삭제할까요?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _deletingRecordId = recordId);
    final result = await FoodService.deleteFoodRecord(recordId);
    if (!mounted) return;

    if (result['success'] == true) {
      final selectedDate = _selectedFullDate;
      final requestId = ++_loadRequestId;
      final data = await UserDataService.fetchHomeDashboard(selectedDate);
      if (!mounted || requestId != _loadRequestId) return;
      _cacheHomeData(
        data: data,
        visibleWeekDate: selectedDate,
        selectedDate: selectedDate.day,
      );
      setState(() {
        _homeData = data;
        _visibleWeekDate = selectedDate;
        _selectedDate = selectedDate.day;
        _deletingRecordId = null;
      });
      return;
    }

    setState(() => _deletingRecordId = null);
  }

  Future<void> _openMonthCalendar() async {
    final selected = _selectedFullDate;
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _MonthCalendarSheet(
          initialMonth: DateTime(selected.year, selected.month),
          selectedDate: selected,
          onToday: () => Navigator.pop(context, DateTime.now()),
        );
      },
    );

    if (picked == null) return;
    await _selectCalendarDate(picked);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final scale = (width / 393).clamp(0.86, 1.0).toDouble();

    return Container(
      color: const Color(0xFFFFFEFB),
      child: Stack(
        children: [
          SafeArea(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20 * scale,
                18 * scale,
                20 * scale,
                20 * scale,
              ),
              children: [
                _HomeHeader(
                  scale: scale,
                  monthText: _headerMonthText,
                  completionStreak: _completionStreak,
                  onMonthTap: _openMonthCalendar,
                  onStreakTap: () => context.push('/stats'),
                ),
                SizedBox(height: 18 * scale),
                SizedBox(
                  height: 112 * scale,
                  child: PageView.builder(
                    controller: _weekPageController,
                    onPageChanged: _showWeekAtPage,
                    itemBuilder: (context, index) {
                      final offset = index - _initialWeekPage;
                      final pageDate = DateTime.now().add(
                        Duration(days: offset * 7),
                      );
                      final isCurrentPage = index == _currentWeekPage;
                      final pageData = isCurrentPage
                          ? _homeData
                          : HomeDashboardData.empty(pageDate);

                      return _WeeklyCalendar(
                        scale: scale,
                        days: pageData.weekDays,
                        dayData: pageData.dayData,
                        goalType: pageData.goalType,
                        selected: isCurrentPage
                            ? _selectedDate
                            : _defaultSelectedDate(pageData),
                        onSelect: (date) {
                          _cacheHomeData(
                            data: pageData,
                            visibleWeekDate: pageDate,
                            selectedDate: date,
                          );
                          setState(() {
                            _currentWeekPage = index;
                            _visibleWeekDate = pageDate;
                            _homeData = pageData;
                            _selectedDate = date;
                          });
                        },
                      );
                    },
                  ),
                ),
                SizedBox(height: 22 * scale),
                _CalorieHero(
                  scale: scale,
                  kcal: _kcal,
                  targetKcal: _targetKcal,
                  goalType: _homeData.goalType,
                  progressPercent: _progressPercent,
                  remainingKcal: _remainingKcal,
                ),
                SizedBox(height: 22 * scale),
                _MacroSummaryCard(
                  scale: scale,
                  carb: _carb,
                  protein: _protein,
                  fat: _fat,
                  targetCarb: _homeData.macroTargetCarb,
                  targetProtein: _homeData.macroTargetProtein,
                  targetFat: _homeData.macroTargetFat,
                ),
                SizedBox(height: 18 * scale),
                _MealRecordCard(
                  key: _mealRecordCardKey,
                  scale: scale,
                  expanded: _mealExpanded,
                  selectedMealType: _selectedMealType,
                  records: _mealRecords,
                  allRecords: _selectedDayData?.meals ?? const [],
                  mealOrder: _mealOrder,
                  isLoading: _isLoading,
                  deletingRecordId: _deletingRecordId,
                  onToggleExpanded: () {
                    setState(() => _mealExpanded = !_mealExpanded);
                    if (_mealExpanded) _scrollMealRecordsIntoView();
                  },
                  onSelectMealType: (value) {
                    setState(() {
                      final isSameMeal = _selectedMealType == value;
                      _selectedMealType = value;
                      _mealExpanded = isSameMeal ? !_mealExpanded : true;
                    });
                    if (_mealExpanded) _scrollMealRecordsIntoView();
                  },
                  onDeleteRecord: _deleteMealRecord,
                ),
              ],
            ),
          ),
          if (_celebration != null)
            _MealRecordCelebrationToast(
              celebration: _celebration!,
              visible: _celebrationVisible,
            ),
        ],
      ),
    );
  }
}

class _MealRecordCelebrationToast extends StatelessWidget {
  final MealRecordCelebration celebration;
  final bool visible;

  const _MealRecordCelebrationToast({
    required this.celebration,
    required this.visible,
  });

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + AppSpacing.md;

    return Positioned(
      left: AppSpacing.screen,
      right: AppSpacing.screen,
      bottom: bottom,
      child: IgnorePointer(
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 0.42),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutBack,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 220),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: visible ? 1 : 0),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: 0.88 + (0.12 * value),
                  child: child,
                );
              },
              child: _CelebrationCard(celebration: celebration),
            ),
          ),
        ),
      ),
    );
  }
}

class _CelebrationCard extends StatelessWidget {
  final MealRecordCelebration celebration;

  const _CelebrationCard({required this.celebration});

  @override
  Widget build(BuildContext context) {
    final kcalLabel = FoodSourceType.kcalLabel(
      celebration.kcal,
      celebration.sourceType,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.bXl,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26344127),
            blurRadius: 26,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          const Positioned(
            top: -10,
            right: 24,
            child: _CelebrationSpark(color: AppColors.accent, delay: 120),
          ),
          const Positioned(
            top: 14,
            right: 68,
            child: _CelebrationSpark(color: AppColors.peach, delay: 240),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                const _CelebrationBadge(),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '좋았어, 한 끼 완료!',
                        style: AppTypography.title.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${celebration.foodName} · $kcalLabel 기록',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: AppColors.primary,
                  size: 28,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CelebrationBadge extends StatelessWidget {
  const _CelebrationBadge();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 620),
      curve: Curves.easeOutBack,
      builder: (context, value, child) {
        return Transform.rotate(
          angle: math.sin(value * math.pi) * 0.12,
          child: Transform.scale(scale: 0.78 + (0.22 * value), child: child),
        );
      },
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: AppRadius.bLg,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
        ),
        child: const Icon(
          Icons.restaurant_menu_rounded,
          color: AppColors.primaryDark,
          size: 30,
        ),
      ),
    );
  }
}

class _CelebrationSpark extends StatelessWidget {
  final Color color;
  final int delay;

  const _CelebrationSpark({required this.color, required this.delay});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 540 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, -8 * value),
            child: Transform.rotate(angle: value * 0.7, child: child),
          ),
        );
      },
      child: Icon(Icons.auto_awesome_rounded, color: color, size: 20),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final double scale;
  final String monthText;
  final int completionStreak;
  final VoidCallback onMonthTap;
  final VoidCallback onStreakTap;

  const _HomeHeader({
    required this.scale,
    required this.monthText,
    required this.completionStreak,
    required this.onMonthTap,
    required this.onStreakTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: onMonthTap,
              borderRadius: BorderRadius.circular(12 * scale),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 2 * scale,
                  vertical: 4 * scale,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      monthText,
                      style: AppTypography.h2.copyWith(
                        fontSize: 17 * scale,
                        height: 1.05,
                        color: const Color(0xFF2F3F2F),
                      ),
                    ),
                    SizedBox(width: 6 * scale),
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18 * scale,
                      color: const Color(0xFF2F3F2F),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        InkWell(
          onTap: onStreakTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            height: 33 * scale,
            padding: EdgeInsets.symmetric(horizontal: 10 * scale),
            decoration: BoxDecoration(
              color: completionStreak > 0
                  ? const Color(0xFFFFF0DB)
                  : const Color(0xFFF1F2EF),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 19 * scale,
                  color: completionStreak > 0
                      ? const Color(0xFFFF9600)
                      : const Color(0xFFB9BEB6),
                ),
                SizedBox(width: 4 * scale),
                Text(
                  '$completionStreak',
                  style: AppTypography.h2.copyWith(
                    fontSize: 17 * scale,
                    color: completionStreak > 0
                        ? const Color(0xFFFF9600)
                        : const Color(0xFFB9BEB6),
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 8 * scale),
        Container(
          width: 40 * scale,
          height: 40 * scale,
          decoration: const BoxDecoration(
            color: Color(0xFFF6F7EF),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x1488977E),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            Icons.notifications_none_rounded,
            color: const Color(0xFFA3B18F),
            size: 22 * scale,
          ),
        ),
      ],
    );
  }
}

class _MonthCalendarSheet extends StatefulWidget {
  final DateTime initialMonth;
  final DateTime selectedDate;
  final VoidCallback onToday;

  const _MonthCalendarSheet({
    required this.initialMonth,
    required this.selectedDate,
    required this.onToday,
  });

  @override
  State<_MonthCalendarSheet> createState() => _MonthCalendarSheetState();
}

class _MonthCalendarSheetState extends State<_MonthCalendarSheet> {
  late DateTime _visibleMonth;

  static const _weekdayLabels = [
    '\uC6D4',
    '\uD654',
    '\uC218',
    '\uBAA9',
    '\uAE08',
    '\uD1A0',
    '\uC77C',
  ];

  @override
  void initState() {
    super.initState();
    _visibleMonth = DateTime(
      widget.initialMonth.year,
      widget.initialMonth.month,
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _moveMonth(int delta) {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    });
  }

  List<DateTime> get _visibleDates {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month);
    final gridStart = firstDay.subtract(Duration(days: firstDay.weekday - 1));
    return List.generate(42, (index) => gridStart.add(Duration(days: index)));
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final today = DateTime.now();

    return Container(
      padding: EdgeInsets.fromLTRB(28, 24, 28, 34 + bottomPadding),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1A1F2A1F),
            blurRadius: 30,
            offset: Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => _moveMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                  color: const Color(0xFF454B48),
                  iconSize: 34,
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${_visibleMonth.year}\uB144 ${_visibleMonth.month}\uC6D4',
                        style: AppTypography.h2.copyWith(
                          fontSize: 16,
                          color: const Color(0xFF202421),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: widget.onToday,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(58, 42),
                          padding: const EdgeInsets.symmetric(horizontal: 13),
                          foregroundColor: const Color(0xFF555D59),
                          side: const BorderSide(color: Color(0xFFE1E4E1)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          '\uC624\uB298',
                          style: AppTypography.body.copyWith(
                            fontSize: 11,
                            color: const Color(0xFF555D59),
                            fontWeight: AppTypography.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _moveMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                  color: const Color(0xFF454B48),
                  iconSize: 34,
                ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              children: _weekdayLabels.map((label) {
                return Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: AppTypography.body.copyWith(
                        fontSize: 11,
                        color: const Color(0xFF8F9692),
                        fontWeight: AppTypography.bold,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _visibleDates.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 16,
                crossAxisSpacing: 8,
              ),
              itemBuilder: (context, index) {
                final date = _visibleDates[index];
                final isCurrentMonth = date.month == _visibleMonth.month;
                final isSelected = _isSameDay(date, widget.selectedDate);
                final isToday = _isSameDay(date, today);
                final textColor = !isCurrentMonth
                    ? const Color(0xFFC8CDC7)
                    : isSelected
                    ? Colors.white
                    : const Color(0xFF4E5551);

                return Center(
                  child: InkWell(
                    onTap: () => Navigator.pop(context, date),
                    borderRadius: BorderRadius.circular(999),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected
                            ? const Color(0xFF24C96B)
                            : isToday
                            ? const Color(0xFFF0F5EA)
                            : Colors.transparent,
                      ),
                      child: Text(
                        '${date.day}',
                        style: AppTypography.body.copyWith(
                          fontSize: 12,
                          color: textColor,
                          fontWeight: isSelected
                              ? AppTypography.bold
                              : AppTypography.medium,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _WeeklyCalendar extends StatelessWidget {
  final double scale;
  final List<WeekDay> days;
  final Map<int, DayData> dayData;
  final String goalType;
  final int selected;
  final ValueChanged<int> onSelect;

  const _WeeklyCalendar({
    required this.scale,
    required this.days,
    required this.dayData,
    required this.goalType,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final todayIndex = days.indexWhere((day) => day.isToday);

    return AppCard(
      borderRadius: BorderRadius.circular(21 * scale),
      padding: EdgeInsets.symmetric(horizontal: 8 * scale, vertical: 9 * scale),
      child: SizedBox(
        height: 92 * scale,
        child: Row(
          children: days.asMap().entries.map((entry) {
            final index = entry.key;
            final day = entry.value;
            final isSelected = selected == day.date;
            final kcal = dayData[day.date]?.kcal ?? 0;
            final hasRecord = kcal > 0;
            final isFuture =
                todayIndex >= 0 && index > todayIndex && !hasRecord;
            final targetKcal = dayData[day.date]?.targetKcal ?? 0;
            final rawRatio = targetKcal == 0
                ? 0.0
                : (kcal / targetKcal).toDouble();
            final statusColor = _goalStatusColor(rawRatio, goalType);
            final circleColor = isFuture
                ? const Color(0xFFEDEFEA)
                : hasRecord
                ? statusColor
                : const Color(0xFFEDEFEA);
            final foreground = isFuture
                ? const Color(0xFFC8CDC7)
                : hasRecord
                ? Colors.white
                : const Color(0xFFC8CDC7);
            final muted = isFuture
                ? const Color(0xFFC8CDC7)
                : isSelected
                ? Colors.white.withValues(alpha: 0.88)
                : const Color(0xFFA0A89A);

            return Expanded(
              child: GestureDetector(
                onTap: isFuture ? null : () => onSelect(day.date),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  margin: EdgeInsets.symmetric(horizontal: 2 * scale),
                  padding: EdgeInsets.symmetric(vertical: 6 * scale),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF696D72)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(17 * scale),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        day.dayLabel,
                        style: AppTypography.caption.copyWith(
                          fontSize: 10.5 * scale,
                          fontWeight: isSelected
                              ? AppTypography.bold
                              : AppTypography.medium,
                          color: muted,
                        ),
                      ),
                      SizedBox(height: 5 * scale),
                      Container(
                        width: 39 * scale,
                        height: 39 * scale,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: circleColor,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${day.date}',
                          style: AppTypography.h2.copyWith(
                            fontSize: 17 * scale,
                            color: foreground,
                            height: 1,
                          ),
                        ),
                      ),
                      SizedBox(height: 4 * scale),
                      Text(
                        kcal == 0 ? '-' : '$kcal',
                        style: AppTypography.caption.copyWith(
                          fontSize: 10.5 * scale,
                          color: isFuture
                              ? const Color(0xFFC8CDC7)
                              : isSelected
                              ? Colors.white.withValues(alpha: 0.9)
                              : const Color(0xFF9BA397),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

Color _goalStatusColor(double ratio, String goalType) {
  return switch (CalorieGoalRules.statusForRatio(ratio, goalType)) {
    CalorieGoalStatus.danger => const Color(0xFFFF6B5F),
    CalorieGoalStatus.low => AppColors.warning,
    CalorieGoalStatus.achieved => const Color(0xFF24C96B),
    CalorieGoalStatus.over => AppColors.warning,
  };
}

class _CalorieHero extends StatefulWidget {
  final double scale;
  final int kcal;
  final int targetKcal;
  final String goalType;
  final int progressPercent;
  final int remainingKcal;

  const _CalorieHero({
    required this.scale,
    required this.kcal,
    required this.targetKcal,
    required this.goalType,
    required this.progressPercent,
    required this.remainingKcal,
  });

  @override
  State<_CalorieHero> createState() => _CalorieHeroState();
}

class _CalorieHeroState extends State<_CalorieHero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _effectController;
  late int _currentMilestone;

  @override
  void initState() {
    super.initState();
    _currentMilestone = _milestoneFor(widget.progressPercent);
    _effectController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
    if (_currentMilestone > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _effectController.forward(from: 0);
      });
    }
  }

  @override
  void didUpdateWidget(covariant _CalorieHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextMilestone = _milestoneFor(widget.progressPercent);
    if (nextMilestone != _currentMilestone && nextMilestone > 0) {
      _effectController.forward(from: 0);
    }
    _currentMilestone = nextMilestone;
  }

  @override
  void dispose() {
    _effectController.dispose();
    super.dispose();
  }

  int _milestoneFor(int percent) {
    final range = CalorieGoalRules.rangeFor(widget.goalType);
    final ratio = percent / 100;
    if (range.contains(ratio)) return 100;
    if (ratio > range.maxRatio) return 0;
    if (percent >= 75) return 75;
    if (percent >= 50) return 50;
    return 0;
  }

  String _assetForProgress(int percent) {
    final range = CalorieGoalRules.rangeFor(widget.goalType);
    final ratio = percent / 100;
    if (range.contains(ratio)) return 'assets/logo/calorie_mascot_100.png';
    if (ratio > range.maxRatio) return 'assets/logo/calorie_mascot_0.png';
    if (percent >= 75) return 'assets/logo/calorie_mascot_75.png';
    if (percent >= 50) return 'assets/logo/calorie_mascot_50.png';
    return 'assets/logo/calorie_mascot_0.png';
  }

  String _encouragementFor(int percent) {
    final range = CalorieGoalRules.rangeFor(widget.goalType);
    final ratio = percent / 100;
    if (range.contains(ratio)) {
      return '\uC624\uB298 \uBAA9\uD45C \uB2EC\uC131, \uC815\uB9D0 \uC798\uD588\uC5B4\uC694';
    }
    if (ratio > range.maxRatio) {
      return '목표 칼로리를 초과했어요,\n다음엔 조금 가볍게 드세요!';
    }
    if (percent >= 75) {
      return '\uAC70\uC758 \uB2E4 \uC654\uC5B4\uC694, \uC870\uAE08\uB9CC \uB354!';
    }
    if (percent >= 50) {
      return '\uC88B\uC740 \uD750\uB984\uC774\uC5D0\uC694, \uACC4\uC18D \uAC00\uBCF4\uC790\uC694';
    }
    return '\uAD1C\uCC2E\uC544\uC694, \uD55C \uB07C\uC529 \uCC44\uC6CC\uAC00\uBA74 \uB3FC\uC694';
  }

  @override
  Widget build(BuildContext context) {
    final ratio = widget.targetKcal == 0
        ? 0.0
        : (widget.kcal / widget.targetKcal).clamp(0.0, 1.0).toDouble();
    final mascotAsset = _assetForProgress(widget.progressPercent);
    final encouragement = _encouragementFor(widget.progressPercent);
    const heroProgressColor = Color(0xFFE7F177);

    return Container(
      height: 265 * widget.scale,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24 * widget.scale),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF61B954), Color(0xFF3FA94D)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2440A34B),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24 * widget.scale),
        child: Stack(
          children: [
            Positioned(
              right: -4 * widget.scale,
              top: 37 * widget.scale,
              child: Container(
                width: 168 * widget.scale,
                height: 168 * widget.scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF277834).withValues(alpha: 0.34),
                ),
              ),
            ),
            Positioned(
              right: 20 * widget.scale,
              top: 60 * widget.scale,
              child: Container(
                width: 122 * widget.scale,
                height: 122 * widget.scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE8F5D4).withValues(alpha: 0.16),
                ),
              ),
            ),
            Positioned(
              right: -4 * widget.scale,
              top: 37 * widget.scale,
              child: SizedBox(
                width: 168 * widget.scale,
                height: 168 * widget.scale,
                child: CustomPaint(
                  painter: _CircularGoalArcPainter(
                    progress: ratio,
                    scale: widget.scale,
                    color: heroProgressColor,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 15 * widget.scale,
              top: 55 * widget.scale,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 360),
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) {
                  return ScaleTransition(
                    scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
                    child: FadeTransition(opacity: animation, child: child),
                  );
                },
                child: Image.asset(
                  mascotAsset,
                  key: ValueKey(mascotAsset),
                  width: 122 * widget.scale,
                  height: 122 * widget.scale,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _effectController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _MilestoneEffectPainter(
                        progress: _effectController.value,
                        scale: widget.scale,
                        milestone: _currentMilestone,
                      ),
                    );
                  },
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                22 * widget.scale,
                25 * widget.scale,
                145 * widget.scale,
                20 * widget.scale,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '\uC624\uB298 \uBA39\uC740 \uCE7C\uB85C\uB9AC',
                    style: AppTypography.body.copyWith(
                      fontSize: 13 * widget.scale,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  SizedBox(height: 9 * widget.scale),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${widget.kcal}',
                        style: AppTypography.display.copyWith(
                          fontSize: 43 * widget.scale,
                          height: 0.9,
                          color: Colors.white,
                          letterSpacing: 0,
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.only(
                          left: 5 * widget.scale,
                          bottom: 8 * widget.scale,
                        ),
                        child: Text(
                          'kcal',
                          style: AppTypography.title.copyWith(
                            fontSize: 14 * widget.scale,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 8 * widget.scale),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10 * widget.scale,
                      vertical: 4 * widget.scale,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '\uBAA9\uD45C ${widget.targetKcal} kcal',
                      style: AppTypography.caption.copyWith(
                        fontSize: 10.5 * widget.scale,
                        fontWeight: AppTypography.bold,
                        color: const Color(0xFF459E42),
                        height: 1,
                      ),
                    ),
                  ),
                  SizedBox(height: 6 * widget.scale),
                  Text(
                    encouragement,
                    maxLines: 2,
                    overflow: TextOverflow.visible,
                    style: AppTypography.caption.copyWith(
                      fontSize: 10 * widget.scale,
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: AppTypography.medium,
                      height: 1.25,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 145 * widget.scale,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6 * widget.scale,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          heroProgressColor,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 8 * widget.scale),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${widget.progressPercent}%',
                          style: AppTypography.h2.copyWith(
                            fontSize: 20 * widget.scale,
                            color: heroProgressColor,
                            height: 1,
                          ),
                        ),
                        TextSpan(
                          text: ' \uB2EC\uC131',
                          style: AppTypography.body.copyWith(
                            fontSize: 12.5 * widget.scale,
                            color: Colors.white.withValues(alpha: 0.9),
                            fontWeight: AppTypography.bold,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 4 * widget.scale),
                  Text(
                    '${widget.remainingKcal} kcal \uB0A8\uC558\uC5B4\uC694',
                    style: AppTypography.body.copyWith(
                      fontSize: 12.5 * widget.scale,
                      color: Colors.white.withValues(alpha: 0.86),
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MilestoneEffectPainter extends CustomPainter {
  final double progress;
  final double scale;
  final int milestone;

  const _MilestoneEffectPainter({
    required this.progress,
    required this.scale,
    required this.milestone,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (milestone == 0 || progress <= 0 || progress >= 1) return;

    final eased = Curves.easeOutCubic.transform(progress);
    final fade = (1 - progress).clamp(0.0, 1.0).toDouble();
    final center = Offset(size.width * 0.78, size.height * 0.45);
    final colors = milestone >= 100
        ? const [Color(0xFFFFE46A), Color(0xFFFFFFFF), Color(0xFFBFE86B)]
        : const [Color(0xFFE7F177), Color(0xFFFFFFFF), Color(0xFFFFC76D)];

    for (var i = 0; i < 14; i++) {
      final angle = (math.pi * 2 / 14) * i - math.pi / 8;
      final distance = (28 + (i % 4) * 11) * scale * eased;
      final offset =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: fade)
        ..style = PaintingStyle.fill;
      final radius = (2.8 + (i % 3) * 1.2) * scale * (1 - progress * 0.25);
      if (i % 4 == 0) {
        _drawSparkle(canvas, offset, radius * 2.2, paint);
      } else {
        canvas.drawCircle(offset, radius, paint);
      }
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = -math.pi / 2 + i * math.pi / 4;
      final r = i.isEven ? radius : radius * 0.36;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * r;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _MilestoneEffectPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.scale != scale ||
        oldDelegate.milestone != milestone;
  }
}

class _CircularGoalArcPainter extends CustomPainter {
  final double progress;
  final double scale;
  final Color color;

  const _CircularGoalArcPainter({
    required this.progress,
    required this.scale,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;

    final rect = Offset.zero & size;
    final arcRect = rect.deflate(13.25 * scale);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 26.5 * scale
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0).toDouble(),
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CircularGoalArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.scale != scale ||
        oldDelegate.color != color;
  }
}

class _MacroSummaryCard extends StatelessWidget {
  final double scale;
  final double carb;
  final double protein;
  final double fat;
  final int targetCarb;
  final int targetProtein;
  final int targetFat;

  const _MacroSummaryCard({
    required this.scale,
    required this.carb,
    required this.protein,
    required this.fat,
    required this.targetCarb,
    required this.targetProtein,
    required this.targetFat,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: BorderRadius.circular(25 * scale),
      padding: EdgeInsets.symmetric(
        horizontal: 15 * scale,
        vertical: 16 * scale,
      ),
      child: SizedBox(
        height: 76 * scale,
        child: Row(
          children: [
            Expanded(
              child: _MacroColumn(
                scale: scale,
                color: const Color(0xFF8376F4),
                label: '\uD0C4\uC218\uD654\uBB3C',
                value: carb,
                total: targetCarb,
              ),
            ),
            _VerticalDivider(scale: scale),
            Expanded(
              child: _MacroColumn(
                scale: scale,
                color: const Color(0xFFF47FB7),
                label: '\uB2E8\uBC31\uC9C8',
                value: protein,
                total: targetProtein,
              ),
            ),
            _VerticalDivider(scale: scale),
            Expanded(
              child: _MacroColumn(
                scale: scale,
                color: const Color(0xFFFFB465),
                label: '\uC9C0\uBC29',
                value: fat,
                total: targetFat,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  final double scale;

  const _VerticalDivider({required this.scale});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 70 * scale,
      margin: EdgeInsets.symmetric(horizontal: 10 * scale),
      color: const Color(0xFFEDEFE7),
    );
  }
}

class _MacroColumn extends StatelessWidget {
  final double scale;
  final Color color;
  final String label;
  final double value;
  final int total;

  const _MacroColumn({
    required this.scale,
    required this.color,
    required this.label,
    required this.value,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : (value / total).clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.circle, size: 7 * scale, color: color),
            SizedBox(width: 6 * scale),
            Text(
              label,
              style: AppTypography.bodyMuted.copyWith(
                fontSize: 12.5 * scale,
                color: const Color(0xFF8F978C),
              ),
            ),
          ],
        ),
        const Spacer(),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value.toStringAsFixed(1),
                style: AppTypography.h2.copyWith(
                  fontSize: 21 * scale,
                  color: const Color(0xFF2F3F2F),
                ),
              ),
              TextSpan(
                text: ' / $total g',
                style: AppTypography.bodyMuted.copyWith(
                  fontSize: 13.5 * scale,
                  color: const Color(0xFF9CA398),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 8 * scale),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            minHeight: 6 * scale,
            value: ratio,
            backgroundColor: const Color(0xFFEDEFE8),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _MealRecordCard extends StatelessWidget {
  final double scale;
  final bool expanded;
  final String selectedMealType;
  final List<MealEntry> records;
  final List<MealEntry> allRecords;
  final bool isLoading;
  final int? deletingRecordId;
  final VoidCallback onToggleExpanded;
  final ValueChanged<String> onSelectMealType;
  final ValueChanged<MealEntry> onDeleteRecord;
  final List<String> mealOrder;

  const _MealRecordCard({
    super.key,
    required this.scale,
    required this.expanded,
    required this.selectedMealType,
    required this.records,
    required this.allRecords,
    required this.isLoading,
    required this.deletingRecordId,
    required this.onToggleExpanded,
    required this.onSelectMealType,
    required this.onDeleteRecord,
    required this.mealOrder,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onToggleExpanded,
      borderRadius: BorderRadius.circular(25 * scale),
      padding: EdgeInsets.fromLTRB(
        16 * scale,
        15 * scale,
        16 * scale,
        15 * scale,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 38 * scale,
                height: 38 * scale,
                decoration: const BoxDecoration(
                  color: Color(0xFFA8C985),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.restaurant_rounded,
                  color: Colors.white,
                  size: 20 * scale,
                ),
              ),
              SizedBox(width: 11 * scale),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '\uC2DD\uC0AC \uAE30\uB85D',
                      style: AppTypography.title.copyWith(
                        fontSize: 15 * scale,
                        color: const Color(0xFF3B4636),
                      ),
                    ),
                    SizedBox(height: 2 * scale),
                    Text(
                      '\uB204\uB974\uBA74 \uC544\uCE68\u00B7\uC810\uC2EC\u00B7\uC800\uB141\u00B7\uAC04\uC2DD \uAE30\uB85D\uC744 \uD655\uC778\uD574\uC694',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        fontSize: 10 * scale,
                        color: const Color(0xFFA0A89A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12 * scale),
          const Divider(color: Color(0xFFEDEFE7), height: 1),
          SizedBox(height: 11 * scale),
          _MealCounterRow(
            scale: scale,
            records: allRecords,
            mealOrder: mealOrder,
            selectedMealType: selectedMealType,
            expanded: expanded,
            onSelectMealType: onSelectMealType,
          ),
          if (expanded) ...[
            SizedBox(height: 12 * scale),
            if (isLoading)
              _EmptyMeal(scale: scale, selectedMealType: '\uB85C\uB529 \uC911')
            else if (records.isEmpty)
              _EmptyMeal(scale: scale, selectedMealType: selectedMealType)
            else
              ...records.map(
                (record) => Padding(
                  padding: EdgeInsets.only(bottom: 8 * scale),
                  child: _MealRow(
                    scale: scale,
                    record: record,
                    isDeleting: deletingRecordId == record.recordId,
                    onDelete: () => onDeleteRecord(record),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _MealCounterRow extends StatelessWidget {
  final double scale;
  final List<MealEntry> records;
  final List<String> mealOrder;
  final String selectedMealType;
  final bool expanded;
  final ValueChanged<String> onSelectMealType;

  const _MealCounterRow({
    required this.scale,
    required this.records,
    required this.mealOrder,
    required this.selectedMealType,
    required this.expanded,
    required this.onSelectMealType,
  });

  @override
  Widget build(BuildContext context) {
    final visibleRecords = records
        .where((meal) => mealOrder.contains(meal.mealType))
        .toList();
    final counters = [
      _Counter(
        label: '\uAE30\uB85D\uB428',
        value: visibleRecords.length,
        flex: 2,
        showDot: true,
      ),
      ...mealOrder.map(
        (label) => _Counter(
          label: label,
          value: records.where((meal) => meal.mealType == label).length,
        ),
      ),
    ];

    return Row(
      children: counters.map((counter) {
        final isMealCounter = mealOrder.contains(counter.label);
        final isSelected = expanded && selectedMealType == counter.label;
        return Expanded(
          flex: counter.flex,
          child: InkWell(
            onTap: isMealCounter ? () => onSelectMealType(counter.label) : null,
            borderRadius: BorderRadius.circular(14 * scale),
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 90),
              padding: EdgeInsets.symmetric(vertical: 6 * scale),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFF2F5EC)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14 * scale),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (counter.showDot) ...[
                    Icon(
                      Icons.circle,
                      size: 6 * scale,
                      color: const Color(0xFF9BC56D),
                    ),
                    SizedBox(width: 5 * scale),
                  ],
                  Column(
                    children: [
                      Text(
                        counter.label,
                        style: AppTypography.caption.copyWith(
                          fontSize: 10 * scale,
                          color: isSelected
                              ? const Color(0xFF6D8B55)
                              : const Color(0xFF9AA394),
                          fontWeight: isSelected
                              ? AppTypography.bold
                              : AppTypography.medium,
                        ),
                      ),
                      SizedBox(height: 4 * scale),
                      Text(
                        '${counter.value}',
                        style: AppTypography.h2.copyWith(
                          fontSize: 14 * scale,
                          color: const Color(0xFF83AF5B),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MealRow extends StatelessWidget {
  final double scale;
  final MealEntry record;
  final bool isDeleting;
  final VoidCallback onDelete;

  const _MealRow({
    required this.scale,
    required this.record,
    required this.isDeleting,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12 * scale,
        vertical: 10 * scale,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBF5),
        borderRadius: BorderRadius.circular(16 * scale),
      ),
      child: Row(
        children: [
          Icon(
            Icons.eco_rounded,
            color: const Color(0xFF9AC46D),
            size: 15 * scale,
          ),
          if (record.imageKey != null) ...[
            SizedBox(width: 7 * scale),
            _MealImageThumb(scale: scale, imageKey: record.imageKey!),
          ],
          SizedBox(width: 8 * scale),
          Expanded(
            child: Text(
              record.foodName,
              style: AppTypography.body.copyWith(fontSize: 12 * scale),
            ),
          ),
          Text(
            FoodSourceType.kcalLabel(record.kcal, record.sourceType),
            style: AppTypography.body.copyWith(
              fontSize: 12 * scale,
              fontWeight: AppTypography.bold,
              color: const Color(0xFF52644A),
            ),
          ),
          SizedBox(width: 6 * scale),
          SizedBox(
            width: 30 * scale,
            height: 30 * scale,
            child: IconButton(
              onPressed: isDeleting ? null : onDelete,
              padding: EdgeInsets.zero,
              tooltip: '식사 기록 삭제',
              icon: isDeleting
                  ? SizedBox(
                      width: 14 * scale,
                      height: 14 * scale,
                      child: const CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.delete_outline_rounded,
                      size: 17 * scale,
                      color: const Color(0xFFC66B62),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MealImageThumb extends StatefulWidget {
  final double scale;
  final String imageKey;

  const _MealImageThumb({required this.scale, required this.imageKey});

  @override
  State<_MealImageThumb> createState() => _MealImageThumbState();
}

class _MealImageThumbState extends State<_MealImageThumb> {
  static final Map<String, FoodImageData?> _imageCache = {};
  static final Map<String, Future<FoodImageData?>> _imageFutureCache = {};

  late Future<FoodImageData?> _imageFuture;

  @override
  void initState() {
    super.initState();
    _imageFuture = _loadImage(widget.imageKey);
  }

  @override
  void didUpdateWidget(covariant _MealImageThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageKey != widget.imageKey) {
      _imageFuture = _loadImage(widget.imageKey);
    }
  }

  Future<FoodImageData?> _loadImage(String imageKey) {
    if (_imageCache.containsKey(imageKey)) {
      return Future.value(_imageCache[imageKey]);
    }

    return _imageFutureCache.putIfAbsent(imageKey, () async {
      try {
        final image = await FoodService.fetchFoodImage(imageKey);
        _imageCache[imageKey] = image;
        return image;
      } finally {
        _imageFutureCache.remove(imageKey);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cachedImage = _imageCache[widget.imageKey];
    if (cachedImage != null) {
      return _image(cachedImage);
    }

    return FutureBuilder<FoodImageData?>(
      future: _imageFuture,
      builder: (context, snapshot) {
        final image = snapshot.data;
        if (image == null) {
          return _placeholder();
        }

        return _image(image);
      },
    );
  }

  Widget _image(FoodImageData image) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8 * widget.scale),
      child: Image.memory(
        image.bytes,
        width: 34 * widget.scale,
        height: 34 * widget.scale,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: 34 * widget.scale,
      height: 34 * widget.scale,
      decoration: BoxDecoration(
        color: const Color(0xFFEDEFE7),
        borderRadius: BorderRadius.circular(8 * widget.scale),
      ),
      child: Icon(
        Icons.image_rounded,
        size: 16 * widget.scale,
        color: const Color(0xFF9AA394),
      ),
    );
  }
}

class _EmptyMeal extends StatelessWidget {
  final double scale;
  final String selectedMealType;

  const _EmptyMeal({required this.scale, required this.selectedMealType});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(12 * scale),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FBF5),
        borderRadius: BorderRadius.circular(16 * scale),
      ),
      child: Text(
        '$selectedMealType \uAE30\uB85D\uC774 \uC544\uC9C1 \uC5C6\uC5B4\uC694.',
        style: AppTypography.bodyMuted.copyWith(fontSize: 12 * scale),
      ),
    );
  }
}

class _Counter {
  final String label;
  final int value;
  final int flex;
  final bool showDot;

  const _Counter({
    required this.label,
    required this.value,
    this.flex = 1,
    this.showDot = false,
  });
}
