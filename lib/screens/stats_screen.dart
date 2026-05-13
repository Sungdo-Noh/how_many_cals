import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/user_data_service.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/screen_header.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  HomeDashboardData _data = HomeDashboardData.empty(DateTime.now());
  bool _isLoading = true;

  List<_DayStat> get _days => _data.weekDays.map((day) {
    final value = _data.dayData[day.date];
    return _DayStat(
      label: '${day.date}',
      kcal: value?.kcal ?? 0,
      targetKcal: value?.targetKcal ?? 0,
      carb: value?.carb ?? 0,
      protein: value?.protein ?? 0,
      fat: value?.fat ?? 0,
    );
  }).toList();

  int get _recordDays => _days.where((day) => day.kcal > 0).length;
  int get _goalAchievedDays =>
      _days.where((day) => day.targetKcal > 0 && day.kcal >= day.targetKcal).length;
  int get _currentStreak {
    var streak = 0;
    for (final day in _days.reversed) {
      if (day.targetKcal <= 0 || day.kcal < day.targetKcal) break;
      streak++;
    }
    return streak;
  }

  int get _maxStreak {
    var max = 0;
    var current = 0;
    for (final day in _days) {
      if (day.targetKcal > 0 && day.kcal >= day.targetKcal) {
        current++;
        if (current > max) max = current;
      } else {
        current = 0;
      }
    }
    return max;
  }

  int get _avgCarb {
    final recorded = _days.where((day) => day.kcal > 0).toList();
    if (recorded.isEmpty) return 0;
    final total = recorded.fold<int>(0, (sum, day) => sum + day.carb);
    return (total / recorded.length).round();
  }

  int get _avgProtein {
    final recorded = _days.where((day) => day.kcal > 0).toList();
    if (recorded.isEmpty) return 0;
    final total = recorded.fold<int>(0, (sum, day) => sum + day.protein);
    return (total / recorded.length).round();
  }

  int get _avgFat {
    final recorded = _days.where((day) => day.kcal > 0).toList();
    if (recorded.isEmpty) return 0;
    final total = recorded.fold<int>(0, (sum, day) => sum + day.fat);
    return (total / recorded.length).round();
  }

  int get _goalKcal {
    for (final day in _days) {
      if (day.targetKcal > 0) return day.targetKcal;
    }
    return 0;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await UserDataService.fetchHomeDashboard(DateTime.now());
    if (!mounted) return;
    setState(() {
      _data = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ScreenHeader(
        title: '통계',
        subtitle: '실제 기록 기준으로 보여드려요',
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: '뒤로 가기',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          Row(
            children: [
              _StatTile(
                label: '기록 일수',
                value: _isLoading ? '-' : '$_recordDays일',
                icon: Icons.edit_note_rounded,
              ),
              const SizedBox(width: AppSpacing.md),
              _StatTile(
                label: '목표 달성',
                value: _isLoading ? '-' : '$_goalAchievedDays일',
                icon: Icons.flag_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _StatTile(
                label: '현재 연속',
                value: _isLoading ? '-' : '$_currentStreak일',
                icon: Icons.local_fire_department_rounded,
              ),
              const SizedBox(width: AppSpacing.md),
              _StatTile(
                label: '최대 연속',
                value: _isLoading ? '-' : '$_maxStreak일',
                icon: Icons.workspace_premium_rounded,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('일일 칼로리', style: AppTypography.title),
                Text(
                  _goalKcal > 0 ? '목표 $_goalKcal kcal 기준' : '아직 목표 칼로리 데이터가 없어요',
                  style: AppTypography.caption,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 220,
                  child: _isLoading ? const _ChartLoading() : _CalorieChart(days: _days),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    _LegendItem(color: AppColors.primary, label: '기록'),
                    SizedBox(width: AppSpacing.xl),
                    _LegendItem(color: AppColors.danger, label: '초과'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('영양소 평균', style: AppTypography.title),
                const SizedBox(height: AppSpacing.lg),
                _MacroProgressRow(
                  label: '탄수화물',
                  avg: _avgCarb,
                  target: _data.macroTargetCarb,
                  color: AppColors.macroCarb,
                ),
                const SizedBox(height: AppSpacing.md),
                _MacroProgressRow(
                  label: '단백질',
                  avg: _avgProtein,
                  target: _data.macroTargetProtein,
                  color: AppColors.macroProtein,
                ),
                const SizedBox(height: AppSpacing.md),
                _MacroProgressRow(
                  label: '지방',
                  avg: _avgFat,
                  target: _data.macroTargetFat,
                  color: AppColors.macroFat,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DayStat {
  final String label;
  final int kcal;
  final int targetKcal;
  final int carb;
  final int protein;
  final int fat;

  const _DayStat({
    required this.label,
    required this.kcal,
    required this.targetKcal,
    required this.carb,
    required this.protein,
    required this.fat,
  });
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        shadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(height: AppSpacing.md),
            Text(value, style: AppTypography.h2),
            Text(label, style: AppTypography.caption),
          ],
        ),
      ),
    );
  }
}

class _ChartLoading extends StatelessWidget {
  const _ChartLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(color: AppColors.primary));
  }
}

class _CalorieChart extends StatelessWidget {
  final List<_DayStat> days;

  const _CalorieChart({required this.days});

  @override
  Widget build(BuildContext context) {
    final maxTarget = days.fold<int>(0, (max, day) {
      final current = day.kcal > day.targetKcal ? day.kcal : day.targetKcal;
      return current > max ? current : max;
    });
    final double maxY = maxTarget > 0 ? (maxTarget + 300).toDouble() : 1000.0;

    return BarChart(
      BarChartData(
        maxY: maxY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = days[group.x];
              return BarTooltipItem(
                '${day.label}일\n${rod.toY.toInt()} kcal',
                AppTypography.caption.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: AppTypography.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 36,
              interval: maxY / 4,
              getTitlesWidget: (value, _) => Text(
                '${value.toInt()}',
                style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, _) {
                final index = value.toInt();
                if (index < 0 || index >= days.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    days[index].label,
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
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: AppColors.border, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: days.any((day) => day.targetKcal > 0)
              ? [
                  HorizontalLine(
                    y: days.firstWhere((day) => day.targetKcal > 0).targetKcal
                        .toDouble(),
                    color: AppColors.danger,
                    strokeWidth: 1.5,
                    dashArray: [4, 4],
                  ),
                ]
              : const [],
        ),
        barGroups: days.asMap().entries.map((entry) {
          final day = entry.value;
          final kcal = day.kcal.toDouble();
          final color = day.targetKcal > 0 && day.kcal > day.targetKcal
              ? AppColors.danger
              : kcal == 0
              ? AppColors.borderMid
              : AppColors.primary;
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: kcal,
                color: color,
                width: 22,
                borderRadius: const BorderRadius.vertical(top: AppRadius.sm),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MacroProgressRow extends StatelessWidget {
  final String label;
  final int avg;
  final int target;
  final Color color;

  const _MacroProgressRow({
    required this.label,
    required this.avg,
    required this.target,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final double pct = target == 0
        ? 0.0
        : (avg / target).clamp(0.0, 1.0).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: AppTypography.body)),
            Text(
              target > 0 ? '$avg/${target}g' : '$avg g',
              style: AppTypography.caption,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: AppRadius.bFull,
          child: LinearProgressIndicator(
            value: pct,
            minHeight: 8,
            backgroundColor: AppColors.surfaceChip,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, borderRadius: AppRadius.bSm),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(label, style: AppTypography.caption),
      ],
    );
  }
}
