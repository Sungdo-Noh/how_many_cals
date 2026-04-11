// ─────────────────────────────────────────────────────────────────────────────
// StatsScreen
// Frame: "Stats" — independent screen frame
// Layers: Header / StatGrid / CalorieChartCard / MacroSummaryCard
// Requires: fl_chart package
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../data/mock_data.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/screen_header.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      appBar: ScreenHeader(
        title: '통계',
        leading: GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.arrow_back_ios_new, size: 20, color: AppColors.textPrimary),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // ── StatGrid 2×2 ────────────────────────────────────────────────
          Row(
            children: [
              _StatTile(label: '칼로리 추적 일수', value: '3',    dark: true),
              const SizedBox(width: AppSpacing.md),
              _StatTile(label: '목표 달성 일수',   value: '0 🏆', dark: true),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _StatTile(label: '현재 연속 기록', value: '3', dark: false),
              const SizedBox(width: AppSpacing.md),
              _StatTile(label: '최대 연속 기록', value: '3', dark: false),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── CalorieChartCard ─────────────────────────────────────────────
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('일일 칼로리 섭취량', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeSub, fontWeight: AppTypography.semibold, color: AppColors.textPrimary)),
                const SizedBox(height: 4),
                Text('목표: ${MockData.dailyGoalKcal.toString()} kcal/일', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted)),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 200,
                  child: BarChart(
                    BarChartData(
                      maxY: 3200,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final date = MockData.calorieStats[group.x]['date'] as String;
                            final kcal = rod.toY.toInt();
                            return BarTooltipItem(
                              '$date\n$kcal kcal',
                              const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textPrimary, fontWeight: AppTypography.bold),
                            );
                          },
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles:   AxisTitles(sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 36,
                          interval: 600,
                          getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)),
                        )),
                        bottomTitles: AxisTitles(sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= MockData.calorieStats.length) return const SizedBox();
                            return Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(MockData.calorieStats[i]['date'] as String, style: const TextStyle(fontSize: 9, color: AppColors.textMuted)),
                            );
                          },
                        )),
                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        topTitles:   AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFF5F5F5), strokeWidth: 1),
                      ),
                      borderData: FlBorderData(show: false),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: MockData.dailyGoalKcal.toDouble(),
                            color: AppColors.danger,
                            strokeWidth: 1.5,
                            dashArray: [4, 4],
                            label: HorizontalLineLabel(
                              show: true,
                              alignment: Alignment.topRight,
                              labelResolver: (_) => '목표',
                              style: const TextStyle(fontSize: 10, color: AppColors.danger, fontFamily: AppTypography.fontFamily),
                            ),
                          ),
                        ],
                      ),
                      barGroups: MockData.calorieStats.asMap().entries.map((e) {
                        final kcal = (e.value['kcal'] as int).toDouble();
                        final color = kcal > MockData.dailyGoalKcal
                            ? AppColors.danger
                            : kcal == 0
                            ? AppColors.border
                            : AppColors.macroProtein;
                        return BarChartGroupData(
                          x: e.key,
                          barRods: [BarChartRodData(toY: kcal, color: color, width: 22, borderRadius: const BorderRadius.vertical(top: AppRadius.sm))],
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Legend
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _LegendItem(color: AppColors.macroProtein, label: '정상'),
                    const SizedBox(width: AppSpacing.xl),
                    _LegendItem(color: AppColors.danger, label: '목표 초과'),
                    const SizedBox(width: AppSpacing.xl),
                    Container(width: 16, height: 2, color: AppColors.danger),
                    const SizedBox(width: 6),
                    const Text('목표선', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeXs, color: AppColors.textMuted)),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // ── MacroSummaryCard ──────────────────────────────────────────────
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('영양소 평균 (최근 7일)', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeSub, fontWeight: AppTypography.semibold, color: AppColors.textPrimary)),
                const SizedBox(height: AppSpacing.lg),
                _MacroProgressRow(label: '탄수화물', avg: 142, target: 367, color: AppColors.macroCarb),
                const SizedBox(height: AppSpacing.md),
                _MacroProgressRow(label: '단백질',   avg: 55,  target: 245, color: AppColors.macroProtein),
                const SizedBox(height: AppSpacing.md),
                _MacroProgressRow(label: '지방',     avg: 38,  target: 91,  color: AppColors.macroFat),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final bool dark;

  const _StatTile({required this.label, required this.value, required this.dark});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AppCard(
        variant: dark ? CardVariant.dark : CardVariant.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, fontWeight: AppTypography.medium, color: AppColors.textMuted)),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: 32, fontWeight: AppTypography.bold, color: dark ? Colors.white : AppColors.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroProgressRow extends StatelessWidget {
  final String label;
  final int avg;
  final int target;
  final Color color;

  const _MacroProgressRow({required this.label, required this.avg, required this.target, required this.color});

  @override
  Widget build(BuildContext context) {
    final pct = (avg / target).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, fontWeight: AppTypography.medium, color: AppColors.textPrimary)),
            RichText(
              text: TextSpan(children: [
                TextSpan(text: '$avg', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, fontWeight: AppTypography.bold, color: AppColors.textPrimary)),
                TextSpan(text: '/${target}g', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted)),
              ]),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: AppRadius.bFull,
          child: LinearProgressIndicator(
            value:           pct,
            minHeight:       6,
            backgroundColor: AppColors.border,
            valueColor:      AlwaysStoppedAnimation<Color>(color),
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
        Container(width: 12, height: 10, decoration: BoxDecoration(color: color, borderRadius: AppRadius.bSm)),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeXs, color: AppColors.textMuted)),
      ],
    );
  }
}
