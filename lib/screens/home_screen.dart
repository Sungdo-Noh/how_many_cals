import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/user_data_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';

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

  late final PageController _weekPageController;
  int _currentWeekPage = _initialWeekPage;
  DateTime _visibleWeekDate = DateTime.now();
  late int _selectedDate = DateTime.now().day;
  bool _mealExpanded = false;
  String _selectedMealType = '\uC810\uC2EC';
  late HomeDashboardData _homeData = HomeDashboardData.empty(DateTime.now());
  bool _isLoading = false;

  DayData? get _selectedDayData => _homeData.dayData[_selectedDate];
  int get _kcal => _selectedDayData?.kcal ?? 0;
  int get _targetKcal => _selectedDayData?.targetKcal ?? 0;
  int get _carb => _selectedDayData?.carb ?? 0;
  int get _protein => _selectedDayData?.protein ?? 0;
  int get _fat => _selectedDayData?.fat ?? 0;
  int get _remainingKcal => (_targetKcal - _kcal).clamp(0, 99999).toInt();
  int get _progressPercent =>
      _targetKcal == 0 ? 0 : ((_kcal / _targetKcal) * 100).round();
  int get _completionStreak {
    var streak = 0;
    for (var index = _homeData.weekDays.length - 1; index >= 0; index--) {
      final day = _homeData.weekDays[index];
      final dayData = _homeData.dayData[day.date];
      final target = dayData?.targetKcal ?? 0;
      final kcal = dayData?.kcal ?? 0;
      if (target <= 0 || kcal / target < 0.9) {
        break;
      }
      streak++;
    }

    return streak;
  }

  List<MealEntry> get _mealRecords => (_selectedDayData?.meals ?? const [])
      .where((meal) => meal.mealType == _selectedMealType)
      .toList();
  WeekDay get _selectedWeekDay => _homeData.weekDays.firstWhere(
    (day) => day.date == _selectedDate,
    orElse: () => const WeekDay(dayLabel: '', date: 0, isToday: false),
  );
  String get _selectedDayLabel => _selectedWeekDay.dayLabel;
  String get _headerDateText {
    final selectedDate = _selectedWeekDay.dateTime ?? _visibleWeekDate;
    final weekday = switch (_selectedDayLabel) {
      '\uC6D4' => '\uC6D4\uC694\uC77C',
      '\uD654' => '\uD654\uC694\uC77C',
      '\uC218' => '\uC218\uC694\uC77C',
      '\uBAA9' => '\uBAA9\uC694\uC77C',
      '\uAE08' => '\uAE08\uC694\uC77C',
      '\uD1A0' => '\uD1A0\uC694\uC77C',
      '\uC77C' => '\uC77C\uC694\uC77C',
      _ => '',
    };
    return '${selectedDate.month}\uC6D4 $_selectedDate\uC77C $weekday';
  }

  @override
  void initState() {
    super.initState();
    _weekPageController = PageController(initialPage: _initialWeekPage);
    _loadHomeData();
  }

  @override
  void dispose() {
    _weekPageController.dispose();
    super.dispose();
  }

  Future<void> _loadHomeData() async {
    setState(() => _isLoading = true);
    final data = await UserDataService.fetchHomeDashboard(_visibleWeekDate);
    if (!mounted) return;
    setState(() {
      _homeData = data;
      _selectedDate = _defaultSelectedDate(data);
      _isLoading = false;
    });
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

  Future<void> _showWeekAtPage(int page) async {
    final offset = page - _initialWeekPage;
    final nextVisibleDate = DateTime.now().add(Duration(days: offset * 7));
    setState(() {
      _currentWeekPage = page;
      _visibleWeekDate = nextVisibleDate;
      _isLoading = true;
    });

    final nextData = await UserDataService.fetchHomeDashboard(nextVisibleDate);
    if (!mounted) return;

    setState(() {
      _homeData = nextData;
      _selectedDate = _defaultSelectedDate(nextData);
      _mealExpanded = false;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final scale = (width / 393).clamp(0.86, 1.0).toDouble();

    return Container(
      color: const Color(0xFFFFFEFB),
      child: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(20 * scale, 18 * scale, 20 * scale, 24),
          children: [
            _HomeHeader(
              scale: scale,
              dateText: _headerDateText,
              completionStreak: _completionStreak,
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
                    selected: isCurrentPage
                        ? _selectedDate
                        : _defaultSelectedDate(pageData),
                    onSelect: (date) => setState(() {
                      _currentWeekPage = index;
                      _visibleWeekDate = pageDate;
                      _homeData = pageData;
                      _selectedDate = date;
                    }),
                  );
                },
              ),
            ),
            SizedBox(height: 22 * scale),
            _CalorieHero(
              scale: scale,
              kcal: _kcal,
              targetKcal: _targetKcal,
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
              scale: scale,
              expanded: _mealExpanded,
              selectedMealType: _selectedMealType,
              records: _mealRecords,
              allRecords: _selectedDayData?.meals ?? const [],
              mealOrder: _mealOrder,
              isLoading: _isLoading,
              onToggleExpanded: () =>
                  setState(() => _mealExpanded = !_mealExpanded),
              onSelectMealType: (value) =>
                  setState(() => _selectedMealType = value),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final double scale;
  final String dateText;
  final int completionStreak;

  const _HomeHeader({
    required this.scale,
    required this.dateText,
    required this.completionStreak,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '\uC624\uB298\uC758 \uAE30\uB85D',
                style: AppTypography.h2.copyWith(
                  fontSize: 25 * scale,
                  height: 1.05,
                  color: const Color(0xFF2F3F2F),
                ),
              ),
              SizedBox(height: 6 * scale),
              Text(
                dateText,
                style: AppTypography.bodyMuted.copyWith(
                  fontSize: 14 * scale,
                  color: const Color(0xFF97A092),
                ),
              ),
            ],
          ),
        ),
        Container(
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

class _WeeklyCalendar extends StatelessWidget {
  final double scale;
  final List<WeekDay> days;
  final Map<int, DayData> dayData;
  final int selected;
  final ValueChanged<int> onSelect;

  const _WeeklyCalendar({
    required this.scale,
    required this.days,
    required this.dayData,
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
            final ratio = targetKcal == 0
                ? 0.0
                : (kcal / targetKcal).clamp(0.0, 1.0).toDouble();
            final statusColor = _goalStatusColor(ratio);
            final showStatusCircle = hasRecord || day.isToday;
            final foreground = isFuture
                ? const Color(0xFFC8CDC7)
                : showStatusCircle
                ? Colors.white
                : const Color(0xFF2F3F2F);
            final muted = isFuture
                ? const Color(0xFFC8CDC7)
                : day.isToday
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
                    color: day.isToday
                        ? const Color(0xFF696D72)
                        : isSelected
                        ? const Color(0xFFF1F4EC)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20 * scale),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        day.dayLabel,
                        style: AppTypography.caption.copyWith(
                          fontSize: 10.5 * scale,
                          fontWeight: day.isToday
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
                          color: isFuture
                              ? const Color(0xFFEDEFEA)
                              : showStatusCircle
                              ? statusColor
                              : Colors.transparent,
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
                              : day.isToday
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

Color _goalStatusColor(double ratio) {
  if (ratio >= 0.9) return const Color(0xFF24C96B);
  if (ratio >= 0.75) return const Color(0xFFE7D94A);
  if (ratio >= 0.5) return const Color(0xFFE7D94A);
  return const Color(0xFFFF6B5F);
}

class _CalorieHero extends StatefulWidget {
  final double scale;
  final int kcal;
  final int targetKcal;
  final int progressPercent;
  final int remainingKcal;

  const _CalorieHero({
    required this.scale,
    required this.kcal,
    required this.targetKcal,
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
    if (percent >= 100) return 100;
    if (percent >= 75) return 75;
    if (percent >= 50) return 50;
    return 0;
  }

  String _assetForProgress(int percent) {
    if (percent >= 90) return 'assets/logo/calorie_mascot_100.png';
    if (percent >= 75) return 'assets/logo/calorie_mascot_75.png';
    if (percent >= 50) return 'assets/logo/calorie_mascot_50.png';
    return 'assets/logo/calorie_mascot_0.png';
  }

  String _encouragementFor(int percent) {
    if (percent >= 90) {
      return '\uC624\uB298 \uBAA9\uD45C \uB2EC\uC131, \uC815\uB9D0 \uC798\uD588\uC5B4\uC694';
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
              right: -18 * widget.scale,
              top: 30 * widget.scale,
              child: Container(
                width: 185 * widget.scale,
                height: 185 * widget.scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF277834).withValues(alpha: 0.34),
                ),
              ),
            ),
            Positioned(
              right: 8.5 * widget.scale,
              top: 56.5 * widget.scale,
              child: Container(
                width: 132 * widget.scale,
                height: 132 * widget.scale,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE8F5D4).withValues(alpha: 0.16),
                ),
              ),
            ),
            Positioned(
              right: -18 * widget.scale,
              top: 30 * widget.scale,
              child: SizedBox(
                width: 185 * widget.scale,
                height: 185 * widget.scale,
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
              right: 8.5 * widget.scale,
              top: 56.5 * widget.scale,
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
                  width: 132 * widget.scale,
                  height: 132 * widget.scale,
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
                24 * widget.scale,
                27 * widget.scale,
                155 * widget.scale,
                22 * widget.scale,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '\uC624\uB298 \uBA39\uC740 \uCE7C\uB85C\uB9AC',
                    style: AppTypography.body.copyWith(
                      fontSize: 14 * widget.scale,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),
                  SizedBox(height: 11 * widget.scale),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${widget.kcal}',
                        style: AppTypography.display.copyWith(
                          fontSize: 47 * widget.scale,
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
                            fontSize: 16 * widget.scale,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10 * widget.scale),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 11 * widget.scale,
                      vertical: 5 * widget.scale,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '\uBAA9\uD45C ${widget.targetKcal} kcal',
                      style: AppTypography.caption.copyWith(
                        fontSize: 11.5 * widget.scale,
                        fontWeight: AppTypography.bold,
                        color: const Color(0xFF459E42),
                        height: 1,
                      ),
                    ),
                  ),
                  SizedBox(height: 7 * widget.scale),
                  Text(
                    encouragement,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      fontSize: 11 * widget.scale,
                      color: Colors.white.withValues(alpha: 0.8),
                      fontWeight: AppTypography.medium,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 160 * widget.scale,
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
                            fontSize: 22 * widget.scale,
                            color: heroProgressColor,
                            height: 1,
                          ),
                        ),
                        TextSpan(
                          text: ' \uB2EC\uC131',
                          style: AppTypography.body.copyWith(
                            fontSize: 13.5 * widget.scale,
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
                      fontSize: 13.5 * widget.scale,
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
  final int carb;
  final int protein;
  final int fat;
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
  final int value;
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
                text: '$value',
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
  final VoidCallback onToggleExpanded;
  final ValueChanged<String> onSelectMealType;
  final List<String> mealOrder;

  const _MealRecordCard({
    required this.scale,
    required this.expanded,
    required this.selectedMealType,
    required this.records,
    required this.allRecords,
    required this.isLoading,
    required this.onToggleExpanded,
    required this.onSelectMealType,
    required this.mealOrder,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderRadius: BorderRadius.circular(25 * scale),
      padding: EdgeInsets.fromLTRB(
        16 * scale,
        15 * scale,
        16 * scale,
        15 * scale,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggleExpanded,
            borderRadius: BorderRadius.circular(20 * scale),
            child: Row(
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
                        '\uD1A0\uAE00\uD558\uBA74 \uC544\uCE68\u00B7\uC810\uC2EC\u00B7\uC800\uB141\u00B7\uAC04\uC2DD \uAE30\uB85D\uC774 \uD3BC\uCCD0\uC838\uC694',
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
                Container(
                  width: 33 * scale,
                  height: 33 * scale,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF8F9F2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF9BA591),
                    size: 22 * scale,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12 * scale),
          const Divider(color: Color(0xFFEDEFE7), height: 1),
          SizedBox(height: 11 * scale),
          _MealCounterRow(
            scale: scale,
            records: allRecords,
            mealOrder: mealOrder,
          ),
          if (expanded) ...[
            SizedBox(height: 12 * scale),
            _MealTypeTabs(
              scale: scale,
              mealOrder: mealOrder,
              selectedMealType: selectedMealType,
              onSelectMealType: onSelectMealType,
            ),
            SizedBox(height: 10 * scale),
            if (isLoading)
              _EmptyMeal(scale: scale, selectedMealType: '\uB85C\uB529 \uC911')
            else if (records.isEmpty)
              _EmptyMeal(scale: scale, selectedMealType: selectedMealType)
            else
              ...records.map(
                (record) => Padding(
                  padding: EdgeInsets.only(bottom: 8 * scale),
                  child: _MealRow(scale: scale, record: record),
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

  const _MealCounterRow({
    required this.scale,
    required this.records,
    required this.mealOrder,
  });

  @override
  Widget build(BuildContext context) {
    final counters = [
      _Counter(
        label: '\uAE30\uB85D\uB428',
        value: records.length,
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
        return Expanded(
          flex: counter.flex,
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
                      color: const Color(0xFF9AA394),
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
        );
      }).toList(),
    );
  }
}

class _MealTypeTabs extends StatelessWidget {
  final double scale;
  final List<String> mealOrder;
  final String selectedMealType;
  final ValueChanged<String> onSelectMealType;

  const _MealTypeTabs({
    required this.scale,
    required this.mealOrder,
    required this.selectedMealType,
    required this.onSelectMealType,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4 * scale),
      decoration: BoxDecoration(
        color: const Color(0xFFF2F5EC),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: mealOrder.map((label) {
          final isSelected = selectedMealType == label;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelectMealType(label),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: EdgeInsets.symmetric(vertical: 7 * scale),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: isSelected ? AppColors.cardShadow : null,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTypography.body.copyWith(
                    fontSize: 11 * scale,
                    color: isSelected
                        ? const Color(0xFF6D8B55)
                        : const Color(0xFF98A18F),
                    fontWeight: isSelected
                        ? AppTypography.bold
                        : AppTypography.medium,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  final double scale;
  final MealEntry record;

  const _MealRow({required this.scale, required this.record});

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
          SizedBox(width: 8 * scale),
          Expanded(
            child: Text(
              record.foodName,
              style: AppTypography.body.copyWith(fontSize: 12 * scale),
            ),
          ),
          Text(
            '${record.kcal} kcal',
            style: AppTypography.body.copyWith(
              fontSize: 12 * scale,
              fontWeight: AppTypography.bold,
              color: const Color(0xFF52644A),
            ),
          ),
        ],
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
