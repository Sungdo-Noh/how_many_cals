/*
  체중 기록 화면입니다.

  - 일간/월간 체중 변화 그래프를 보여줍니다.
  - 바텀시트에서 오늘 체중을 입력하는 UI를 제공합니다.

  현재는 `MockData` 기반이며, 백엔드 연동 시:
  - GET/POST 체중 API를 이 화면에 연결하게 됩니다.
*/

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/user_data_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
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
  int _intIdx = 2;
  int _decIdx = 0;
  WeightDashboardData _weightData = WeightDashboardData.fallback();
  late List<int> _intOptions;
  final _decOptions = ['.0', '.1', '.2', '.3', '.4', '.5'];

  List<WeightEntry> get _chartData =>
      _isDaily ? _weightData.dailyWeights : _weightData.monthlyWeights;

  @override
  void initState() {
    super.initState();
    _intOptions = _buildWeightIntOptions(_weightData.summary.currentWeight);
    _loadWeightData();
  }

  Future<void> _loadWeightData() async {
    final data = await UserDataService.fetchWeightDashboard();
    if (!mounted) return;
    setState(() {
      _weightData = data;
      _intOptions = _buildWeightIntOptions(data.summary.currentWeight);
      _syncWeightPicker(data.summary.currentWeight);
    });
  }

  List<int> _buildWeightIntOptions(double weight) {
    final base = weight > 0 ? weight.floor() : 70;
    return [for (int value = base - 2; value <= base + 2; value += 1) value];
  }

  void _syncWeightPicker(double weight) {
    final safeWeight = weight > 0 ? weight : 70.0;
    final integer = safeWeight.floor();
    final decimal = ((safeWeight - integer) * 10).round().clamp(0, 5);
    _intIdx = _intOptions
        .indexOf(integer)
        .clamp(0, _intOptions.length - 1)
        .toInt();
    _decIdx = decimal.toInt();
  }

  void _showWeightModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModal) => _WeightInputSheet(
          intOptions: _intOptions,
          decOptions: _decOptions,
          intIdx: _intIdx,
          decIdx: _decIdx,
          onIntChanged: (i) => setModal(() => _intIdx = i),
          onDecChanged: (i) => setModal(() => _decIdx = i),
          onSave: () => Navigator.pop(ctx),
        ),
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
                    _PeriodToggle(
                      isDaily: _isDaily,
                      onChanged: (value) => setState(() => _isDaily = value),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 210,
                  child: _WeightChart(
                    data: _chartData,
                    goalWeight: _weightData.summary.goalWeight,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const _Legend(color: AppColors.primary, label: '기록'),
                    const SizedBox(width: AppSpacing.xl),
                    Container(width: 18, height: 2, color: AppColors.danger),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '목표 ${_weightData.summary.goalWeight.toStringAsFixed(1)}kg',
                      style: AppTypography.caption,
                    ),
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

/// 상단 요약 카드(현재/목표 체중 등).
class _SummaryCard extends StatelessWidget {
  final WeightSummary summary;

  const _SummaryCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    final current = summary.currentWeight;
    final goal = summary.goalWeight;
    final progress = summary.progress;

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
                  value: '${current.toStringAsFixed(1)} kg',
                  large: true,
                ),
              ),
              _SummaryMetric(
                label: '목표 체중',
                value: '${goal.toStringAsFixed(1)} kg',
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            '목표까지 ${summary.remainingToGoal.toStringAsFixed(1)} kg 남았어요',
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

/// 체중 그래프(Bar/Line)를 그리는 위젯.
class _WeightChart extends StatelessWidget {
  final List<WeightEntry> data;
  final double goalWeight;

  const _WeightChart({
    required this.data,
    required this.goalWeight,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return Center(
        child: Text('체중 기록이 아직 없어요', style: AppTypography.caption),
      );
    }

    final weights = data.map((entry) => entry.weight);
    final minWeight = weights
        .followedBy([goalWeight])
        .reduce((a, b) => a < b ? a : b);
    final maxWeight = weights
        .followedBy([goalWeight])
        .reduce((a, b) => a > b ? a : b);
    final minY = (minWeight - 2).floorToDouble();
    final maxY = (maxWeight + 2).ceilToDouble();

    return LineChart(
      LineChartData(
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
              getTitlesWidget: (value, _) {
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
          horizontalLines: [
            HorizontalLine(
              y: goalWeight,
              color: AppColors.danger,
              strokeWidth: 1.5,
              dashArray: [4, 4],
            ),
          ],
        ),
        lineBarsData: [
          LineChartBarData(
            spots: data
                .asMap()
                .entries
                .map(
                  (entry) => FlSpot(entry.key.toDouble(), entry.value.weight),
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
  final ValueChanged<int> onIntChanged;
  final ValueChanged<int> onDecChanged;
  final VoidCallback onSave;

  const _WeightInputSheet({
    required this.intOptions,
    required this.decOptions,
    required this.intIdx,
    required this.decIdx,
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
            label: '저장하기',
            fullWidth: true,
            size: ButtonSize.lg,
            onPressed: onSave,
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
