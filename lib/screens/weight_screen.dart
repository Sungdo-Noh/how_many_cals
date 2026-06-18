// File description: Weight tracking screen for entering and reviewing body weight. It saves new weight
// records and displays recent progress data to the user.

/*
  체중 기록 화면입니다.

  - 일간/월간 체중 변화 그래프를 보여줍니다.
  - 바텀시트에서 오늘 체중을 입력하는 UI를 제공합니다.

  - ???? ???? ?? ??? ???? ?????.
*/

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/user_data_service.dart';
import '../data/weight_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_snack_bar.dart';
import '../widgets/common/screen_header.dart';

/// 체중 탭 화면(그래프 + 기록 입력).
class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key});

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

/// `WeightScreen`의 상태: 일간/월간 토글, 입력 바텀시트 상태 등을 관리합니다.
class _WeightScreenState extends State<WeightScreen> {
  bool _isDaily = true;
  bool _isMonthlyLoading = false;
  bool _hasLoadedMonthly = false;
  int _intIdx = 2;
  int _decIdx = 0;
  WeightDashboardData _weightData = WeightDashboardData.fallback();
  OverlayEntry? _toastEntry;
  late List<int> _intOptions;
  final _decOptions = [
    '.0',
    '.1',
    '.2',
    '.3',
    '.4',
    '.5',
    '.6',
    '.7',
    '.8',
    '.9',
  ];

  List<WeightEntry> get _chartData =>
      _isDaily ? _weightData.dailyWeights : _weightData.monthlyWeights;

  double get _selectedWeight {
    return _intOptions[_intIdx] + (_decIdx / 10);
  }

  @override
  void initState() {
    super.initState();
    _intOptions = _buildWeightIntOptions(_weightInputBaseWeight(_weightData));
    _loadWeightData();
  }

  @override
  void dispose() {
    _toastEntry?.remove();
    super.dispose();
  }

  Future<void> _loadWeightData() async {
    final data = await UserDataService.fetchWeightDashboard();
    if (!mounted) return;
    setState(() {
      final inputBaseWeight = _weightInputBaseWeight(data);
      _weightData = WeightDashboardData(
        summary: data.summary,
        dailyWeights: data.dailyWeights,
        monthlyWeights: _hasLoadedMonthly
            ? _weightData.monthlyWeights
            : data.monthlyWeights,
      );
      _intOptions = _buildWeightIntOptions(inputBaseWeight);
      _syncWeightPicker(
        data.summary.currentWeight > 0
            ? data.summary.currentWeight
            : inputBaseWeight,
      );
    });
  }

  Future<void> _loadMonthlyWeights() async {
    if (_isMonthlyLoading || _hasLoadedMonthly) return;

    setState(() => _isMonthlyLoading = true);
    final monthly = await UserDataService.fetchMonthlyWeightChart(
      fallbackRecords: _weightData.dailyWeights,
      currentWeight: _weightData.summary.currentWeight,
    );
    if (!mounted) return;

    setState(() {
      _weightData = WeightDashboardData(
        summary: _weightData.summary,
        dailyWeights: _weightData.dailyWeights,
        monthlyWeights: monthly,
      );
      _isMonthlyLoading = false;
      _hasLoadedMonthly = true;
    });
  }

  void _changePeriod(bool isDaily) {
    setState(() => _isDaily = isDaily);
    if (!isDaily) {
      _loadMonthlyWeights();
    }
  }

  List<int> _buildWeightIntOptions(double weight) {
    final base = weight > 0 ? weight.floor() : 70;
    return [for (int value = base - 10; value <= base + 10; value += 1) value];
  }

  double _weightInputBaseWeight(WeightDashboardData data) {
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final previousEntries =
        data.dailyWeights
            .where(
              (entry) =>
                  entry.recordedDate != null &&
                  entry.weight != null &&
                  entry.recordedDate!.isBefore(todayOnly),
            )
            .toList()
          ..sort((a, b) => a.recordedDate!.compareTo(b.recordedDate!));

    if (previousEntries.isNotEmpty) {
      return previousEntries.last.weight!;
    }

    return data.summary.currentWeight > 0 ? data.summary.currentWeight : 70.0;
  }

  void _syncWeightPicker(double weight) {
    final safeWeight = weight > 0 ? weight : 70.0;
    final integer = safeWeight.floor();
    final decimal = ((safeWeight - integer) * 10).round().clamp(0, 9);
    final optionIndex = _intOptions.indexOf(integer);
    if (optionIndex >= 0) {
      _intIdx = optionIndex;
    } else if (integer < _intOptions.first) {
      _intIdx = 0;
    } else {
      _intIdx = _intOptions.length - 1;
    }
    _decIdx = decimal.toInt();
  }

  Future<void> _saveWeight(BuildContext sheetContext) async {
    final result = await WeightService.saveWeightRecord(
      weight: _selectedWeight,
      recordedDate: DateTime.now(),
    );
    if (!mounted) return;

    if (result['success'] == true) {
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
      _showSnack('측정됨', isError: false);
      if (_hasLoadedMonthly) {
        _hasLoadedMonthly = false;
      }
      await _loadWeightData();
      if (!_isDaily) {
        await _loadMonthlyWeights();
      }
      return;
    }

    _showSnack(result['message'] as String? ?? '체중 기록을 저장하지 못했어요.');
  }

  void _showSnack(String message, {bool isError = true}) {
    if (!isError) {
      _showSuccessToast(message);
      return;
    }

    showAppSnackBar(context, message);
  }

  void _showSuccessToast(String message) {
    _toastEntry?.remove();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _PopToast(
        message: message,
        onDismissed: () {
          if (_toastEntry == entry) {
            _toastEntry = null;
          }
          entry.remove();
        },
      ),
    );

    _toastEntry = entry;
    Overlay.of(context).insert(entry);
  }

  void _showWeightModal() {
    var isSaving = false;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) {
          return _WeightInputSheet(
            intOptions: _intOptions,
            decOptions: _decOptions,
            intIdx: _intIdx,
            decIdx: _decIdx,
            isSaving: isSaving,
            onIntChanged: (i) => setModal(() => _intIdx = i),
            onDecChanged: (i) => setModal(() => _decIdx = i),
            onSave: () async {
              if (isSaving) return;
              setModal(() => isSaving = true);
              await _saveWeight(ctx);
              if (ctx.mounted && isSaving) {
                setModal(() => isSaving = false);
              }
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ScreenHeader(title: '체중', subtitle: '변화를 천천히 확인해요'),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          _SummaryCard(summary: _weightData.summary),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('체중 변화', style: AppTypography.title)),
                    _PeriodToggle(isDaily: _isDaily, onChanged: _changePeriod),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 210,
                  child: _isMonthlyLoading && !_isDaily
                      ? const _WeightChartLoading()
                      : _WeightChart(
                          data: _chartData,
                          goalWeight: _weightData.summary.goalWeight,
                        ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _Legend(color: AppColors.primary, label: '기록'),
                    if (_weightData.summary.goalWeight > 0) ...[
                      const SizedBox(width: AppSpacing.xl),
                      Container(width: 18, height: 2, color: AppColors.danger),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        '목표 ${_weightData.summary.goalWeight.toStringAsFixed(1)}kg',
                        style: AppTypography.caption,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: '오늘 체중 기록',
            icon: const Icon(Icons.add_rounded),
            variant: ButtonVariant.primary,
            size: ButtonSize.lg,
            fullWidth: true,
            onPressed: _showWeightModal,
          ),
        ],
      ),
    );
  }
}

class _PopToast extends StatefulWidget {
  final String message;
  final VoidCallback onDismissed;

  const _PopToast({required this.message, required this.onDismissed});

  @override
  State<_PopToast> createState() => _PopToastState();
}

class _PopToastState extends State<_PopToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 190),
      reverseDuration: const Duration(milliseconds: 130),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _play();
  }

  Future<void> _play() async {
    await _controller.forward();
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (!mounted) return;
    await _controller.reverse();
    widget.onDismissed();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom + 108;

    return Positioned(
      left: 0,
      right: 0,
      bottom: bottom,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.bFull,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.message,
                      style: const TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 15,
                        fontWeight: AppTypography.bold,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 상단 요약 카드(현재/목표 체중 등).
class _SummaryCard extends StatelessWidget {
  final WeightSummary summary;

  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final current = summary.currentWeight;
    final goal = summary.goalWeight;
    final progress = summary.progress;
    final hasCurrent = current > 0;
    final hasGoal = goal > 0;
    final bmiInfo = _BmiInfo.fromValue(summary.bmi);

    return AppCard(
      variant: CardVariant.tinted,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  label: '현재 체중',
                  value: hasCurrent
                      ? '${current.toStringAsFixed(1)} kg'
                      : '미설정',
                  large: true,
                ),
              ),
              _GoalMetricWithBmi(
                goalValue: hasGoal ? '${goal.toStringAsFixed(1)} kg' : '미설정',
                bmiInfo: bmiInfo,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            hasCurrent && hasGoal
                ? '목표까지 ${summary.remainingToGoal.toStringAsFixed(1)} kg 남았어요'
                : '체중과 목표를 설정하면 진행률을 볼 수 있어요',
            style: AppTypography.body.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.bFull,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.surface,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
            ),
          ),
        ],
      ),
    );
  }
}

/// 요약 카드 안에서 "라벨 + 값"을 보여주는 작은 컴포넌트.
class _SummaryMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool large;

  const _SummaryMetric({
    required this.label,
    required this.value,
    this.large = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: large
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: (large ? AppTypography.display : AppTypography.title).copyWith(
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _GoalMetricWithBmi extends StatelessWidget {
  final String goalValue;
  final _BmiInfo bmiInfo;

  const _GoalMetricWithBmi({required this.goalValue, required this.bmiInfo});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _SummaryMetric(label: '목표 체중', value: goalValue),
        const SizedBox(height: 7),
        _BmiButton(info: bmiInfo),
      ],
    );
  }
}

class _BmiButton extends StatelessWidget {
  final _BmiInfo info;

  const _BmiButton({required this.info});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showBmiDialog(context, info),
        borderRadius: AppRadius.bFull,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BmiFaceBadge(info: info, size: 18, fontSize: 11),
              const SizedBox(width: 5),
              Text(
                '나의 BMI : ${info.valueText} >',
                style: const TextStyle(
                  fontFamily: AppTypography.fontFamily,
                  fontSize: 12,
                  fontWeight: AppTypography.semibold,
                  color: AppColors.textSecondary,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBmiDialog(BuildContext context, _BmiInfo info) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.48),
      builder: (_) => _BmiDialog(info: info),
    );
  }
}

class _BmiDialog extends StatelessWidget {
  final _BmiInfo info;

  const _BmiDialog({required this.info});

  static const _textScale = 0.7;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 30),
      backgroundColor: Colors.transparent,
      child: Container(
        height: 520,
        constraints: const BoxConstraints(maxWidth: 340),
        padding: const EdgeInsets.fromLTRB(28, 30, 28, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          children: [
            Row(
              children: [
                _BmiFaceBadge(info: info, size: 28, fontSize: 17),
                const SizedBox(width: 10),
                const Text(
                  '나의 BMI',
                  style: TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize: 22 * _textScale,
                    fontWeight: AppTypography.black,
                    color: Colors.black,
                    height: 1,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: Colors.black,
                  iconSize: 34,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 44,
                    height: 44,
                  ),
                  tooltip: '닫기',
                ),
              ],
            ),
            const SizedBox(height: 54),
            Text(
              info.valueText,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 52 * _textScale,
                fontWeight: FontWeight.w500,
                color: Colors.black,
                height: 0.95,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              info.label,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 20 * _textScale,
                fontWeight: AppTypography.black,
                color: Colors.black,
                height: 1,
              ),
            ),
            const SizedBox(height: 26),
            _BmiScale(info: info),
            const SizedBox(height: 22),
            const Text(
              'BMI 계산 기준',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 18 * _textScale,
                fontWeight: AppTypography.black,
                color: Colors.black,
                height: 1,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              '18.5 미만 : 저체중 / 18.5 ~ 22.9 : 정상 체중\n'
              '23 ~ 24.9 : 과체중 / 25 ~ 29.9 : 비만\n'
              '30.0 이상 : 고도 비만\n'
              '(WHO 아시아 태평양 지역, 2000년)',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: 15 * _textScale,
                fontWeight: AppTypography.medium,
                color: Color(0xFFA1A8B3),
                height: 1.5,
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: Material(
                color: Colors.black,
                borderRadius: AppRadius.bFull,
                child: InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: AppRadius.bFull,
                  child: const Center(
                    child: Text(
                      '확인',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize: 20 * _textScale,
                        fontWeight: AppTypography.black,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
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

class _BmiScale extends StatelessWidget {
  final _BmiInfo info;

  const _BmiScale({required this.info});

  static const _min = 15.0;
  static const _max = 32.0;
  static const _segmentFlexes = [10, 16, 12, 16, 10];
  static const _segmentGap = 7.0;
  static const _labelWidth = 46.0;
  static const _labelTextScale = 0.7;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final markerPct = _positionFor(info.value ?? 18.5);

        return SizedBox(
          height: 64,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (info.value != null)
                Positioned(
                  top: 0,
                  left: (markerPct * (width - 18))
                      .clamp(0.0, width - 18)
                      .toDouble(),
                  child: CustomPaint(
                    size: const Size(18, 12),
                    painter: _BmiMarkerPainter(color: info.color),
                  ),
                ),
              Positioned(
                top: 22,
                left: 0,
                right: 0,
                child: Row(
                  children: [
                    const _BmiScaleSegment(color: Color(0xFFE7F177), flex: 10),
                    const SizedBox(width: _segmentGap),
                    const _BmiScaleSegment(color: Color(0xFFA8DA75), flex: 16),
                    const SizedBox(width: _segmentGap),
                    const _BmiScaleSegment(color: Color(0xFF6FC284), flex: 12),
                    const SizedBox(width: _segmentGap),
                    const _BmiScaleSegment(color: Color(0xFF69A2CF), flex: 16),
                    const SizedBox(width: _segmentGap),
                    const _BmiScaleSegment(color: Color(0xFF3E5D8C), flex: 10),
                  ],
                ),
              ),
              Positioned(
                top: 42,
                left: 0,
                right: 0,
                child: SizedBox(
                  height: 24,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _divisionLabel(width, 0, '18.5'),
                      _divisionLabel(width, 1, '23'),
                      _divisionLabel(width, 2, '25'),
                      _divisionLabel(width, 3, '30'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static double _positionFor(double value) {
    return ((value - _min) / (_max - _min)).clamp(0.0, 1.0).toDouble();
  }

  static Widget _divisionLabel(double width, int divisionIndex, String label) {
    final left = _divisionCenter(width, divisionIndex) - (_labelWidth / 2);
    return Positioned(
      left: left.clamp(0.0, width - _labelWidth).toDouble(),
      top: 0,
      child: SizedBox(
        width: _labelWidth,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: 17 * _labelTextScale,
            fontWeight: AppTypography.medium,
            color: Colors.black,
            height: 1,
          ),
        ),
      ),
    );
  }

  static double _divisionCenter(double width, int divisionIndex) {
    final segmentWidth =
        (width - (_segmentGap * (_segmentFlexes.length - 1))) /
        _segmentFlexes.fold<int>(0, (sum, flex) => sum + flex);

    var cursor = 0.0;
    for (var index = 0; index <= divisionIndex; index += 1) {
      cursor += segmentWidth * _segmentFlexes[index];
      if (index == divisionIndex) return cursor + (_segmentGap / 2);
      cursor += _segmentGap;
    }
    return cursor;
  }
}

class _BmiScaleSegment extends StatelessWidget {
  final Color color;
  final int flex;

  const _BmiScaleSegment({required this.color, required this.flex});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Container(
        height: 10,
        decoration: BoxDecoration(color: color, borderRadius: AppRadius.bFull),
      ),
    );
  }
}

class _BmiMarkerPainter extends CustomPainter {
  final Color color;

  const _BmiMarkerPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BmiMarkerPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

class _BmiFaceBadge extends StatelessWidget {
  final _BmiInfo info;
  final double size;
  final double fontSize;

  const _BmiFaceBadge({
    required this.info,
    required this.size,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFFFE778),
        shape: BoxShape.circle,
      ),
      child: Text(
        info.emoji,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: fontSize,
          height: 1,
        ),
      ),
    );
  }
}

class _BmiInfo {
  final double? value;
  final String label;
  final String emoji;
  final Color color;

  const _BmiInfo({
    required this.value,
    required this.label,
    required this.emoji,
    required this.color,
  });

  String get valueText => value == null ? '--' : value!.toStringAsFixed(1);

  factory _BmiInfo.fromValue(double? value) {
    if (value == null) {
      return const _BmiInfo(
        value: null,
        label: '키/체중 미설정',
        emoji: '🙂',
        color: Color(0xFFA8DA75),
      );
    }

    if (value < 18.5) {
      return _BmiInfo(
        value: value,
        label: '저체중',
        emoji: '😟',
        color: const Color(0xFFE7F177),
      );
    }
    if (value < 23) {
      return _BmiInfo(
        value: value,
        label: '정상 체중',
        emoji: '🙂',
        color: const Color(0xFFA8DA75),
      );
    }
    if (value < 25) {
      return _BmiInfo(
        value: value,
        label: '과체중',
        emoji: '😐',
        color: const Color(0xFF6FC284),
      );
    }
    if (value < 30) {
      return _BmiInfo(
        value: value,
        label: '비만',
        emoji: '😮',
        color: const Color(0xFF69A2CF),
      );
    }
    return _BmiInfo(
      value: value,
      label: '고도 비만',
      emoji: '😣',
      color: const Color(0xFF3E5D8C),
    );
  }
}

class _WeightChartLoading extends StatelessWidget {
  const _WeightChartLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

/// 체중 그래프(Bar/Line)를 그리는 위젯.
class _WeightChart extends StatelessWidget {
  final List<WeightEntry> data;
  final double goalWeight;

  const _WeightChart({required this.data, required this.goalWeight});

  @override
  Widget build(BuildContext context) {
    final recordedData = data
        .asMap()
        .entries
        .where((entry) => entry.value.weight != null)
        .toList();

    if (recordedData.isEmpty) {
      return Center(child: Text('체중 기록이 아직 없어요', style: AppTypography.caption));
    }

    final weights = recordedData.map((entry) => entry.value.weight!);
    final chartWeights = goalWeight > 0
        ? weights.followedBy([goalWeight])
        : weights;
    final minWeight = chartWeights.reduce((a, b) => a < b ? a : b);
    final maxWeight = chartWeights.reduce((a, b) => a > b ? a : b);
    final minY = (minWeight - 2).floorToDouble();
    final maxY = (maxWeight + 2).ceilToDouble();
    final bottomInterval = data.length <= 7
        ? 1.0
        : (data.length / 4).ceilToDouble();

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: (data.length - 1).toDouble(),
        minY: minY,
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (value, _) => Text(
                '${value.toInt()}',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: bottomInterval,
              getTitlesWidget: (value, _) {
                if (value % 1 != 0) return const SizedBox();
                final index = value.toInt();
                if (index < 0 || index >= data.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    data[index].date,
                    style: const TextStyle(
                      fontSize: 10,
                      color: AppColors.textMuted,
                    ),
                  ),
                );
              },
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        extraLinesData: ExtraLinesData(
          horizontalLines: goalWeight > 0
              ? [
                  HorizontalLine(
                    y: goalWeight,
                    color: AppColors.danger,
                    strokeWidth: 1.5,
                    dashArray: [4, 4],
                  ),
                ]
              : const [],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .where((entry) => entry.value.weight != null)
                .map(
                  (entry) => FlSpot(entry.key.toDouble(), entry.value.weight!),
                )
                .toList(),
            isCurved: true,
            color: AppColors.primary,
            barWidth: 3,
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.primary.withValues(alpha: 0.08),
            ),
            dotData: FlDotData(
              getDotPainter: (spot, percent, barData, index) =>
                  FlDotCirclePainter(
                    radius: 4,
                    color: AppColors.primary,
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 일간/월간 전환 토글 버튼 UI.
class _PeriodToggle extends StatelessWidget {
  final bool isDaily;
  final ValueChanged<bool> onChanged;

  const _PeriodToggle({required this.isDaily, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: AppRadius.bFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pill('일간', isDaily, () => onChanged(true)),
          _pill('월간', !isDaily, () => onChanged(false)),
        ],
      ),
    );
  }

  Widget _pill(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.bFull,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.surface : Colors.transparent,
          borderRadius: AppRadius.bFull,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize: AppTypography.sizeSm,
            fontWeight: active ? AppTypography.bold : AppTypography.medium,
            color: active ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

/// 그래프 범례(점 색 + 라벨).
class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}

/// 체중 입력 바텀시트(드럼피커 2개 + 저장 버튼).
class _WeightInputSheet extends StatelessWidget {
  final List<int> intOptions;
  final List<String> decOptions;
  final int intIdx;
  final int decIdx;
  final bool isSaving;
  final ValueChanged<int> onIntChanged;
  final ValueChanged<int> onDecChanged;
  final Future<void> Function() onSave;

  const _WeightInputSheet({
    required this.intOptions,
    required this.decOptions,
    required this.intIdx,
    required this.decIdx,
    required this.isSaving,
    required this.onIntChanged,
    required this.onDecChanged,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.lg,
        AppSpacing.screen,
        AppSpacing.xxl + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: AppRadius.xxl),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderMid,
                borderRadius: AppRadius.bFull,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('오늘 체중 기록', style: AppTypography.title),
          Text('위아래 버튼으로 값을 조정하세요.', style: AppTypography.caption),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _DrumPicker(
                options: intOptions.map((value) => '$value').toList(),
                index: intIdx,
                onChanged: onIntChanged,
                fontSize: 30,
                width: 84,
              ),
              const SizedBox(width: AppSpacing.md),
              _DrumPicker(
                options: decOptions,
                index: decIdx,
                onChanged: onDecChanged,
                fontSize: 26,
                width: 62,
              ),
              const SizedBox(width: AppSpacing.md),
              Text('kg', style: AppTypography.title),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: isSaving ? '저장 중이에요...' : '저장하기',
            fullWidth: true,
            size: ButtonSize.lg,
            enabled: !isSaving,
            onPressed: () {
              onSave();
            },
          ),
        ],
      ),
    );
  }
}

/// 위/아래 버튼으로 숫자를 선택하는 간단 드럼피커 UI.
class _DrumPicker extends StatelessWidget {
  final List<String> options;
  final int index;
  final ValueChanged<int> onChanged;
  final double fontSize;
  final double width;

  const _DrumPicker({
    required this.options,
    required this.index,
    required this.onChanged,
    required this.fontSize,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        children: [
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
            onPressed: () =>
                onChanged((index - 1).clamp(0, options.length - 1)),
          ),
          Container(
            height: 58,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: AppRadius.bLg,
            ),
            child: Text(
              options[index],
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize: fontSize,
                fontWeight: AppTypography.black,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
            onPressed: () =>
                onChanged((index + 1).clamp(0, options.length - 1)),
          ),
        ],
      ),
    );
  }
}
