// ─────────────────────────────────────────────────────────────────────────────
// WeightScreen
// Frame: "Weight" — independent screen frame
// Layers: Header / SummaryCard / ChartCard / RecordFAB / WeightModal
// Requires: fl_chart package
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../data/mock_data.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/screen_header.dart';

class WeightScreen extends StatefulWidget {
  const WeightScreen({super.key});

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  bool   _isDaily  = true;
  int    _intIdx   = 2; // default 70
  int    _decIdx   = 0; // default .0

  final _intOptions = [68, 69, 70, 71, 72];
  final _decOptions = ['.0', '.1', '.2', '.3', '.4', '.5'];

  List<WeightEntry> get _chartData =>
      _isDaily ? MockData.dailyWeightData : MockData.monthlyWeightData;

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
      backgroundColor: AppColors.surfaceAlt,
      appBar: ScreenHeader(
        title: '체중',
        actions: GestureDetector(
          onTap: () => context.go('/'),
          child: Container(
            width: 36, height: 36,
            decoration: const BoxDecoration(
              color: AppColors.surfaceChip, shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            // ── SummaryCard ───────────────────────────────────────────────
            AppCard(
              variant: CardVariant.dark,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('증가한 체중', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted, fontWeight: AppTypography.medium)),
                          const SizedBox(height: 4),
                          const Text('0 kg', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: 32, fontWeight: AppTypography.bold, color: AppColors.indigo)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('현재 체중', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted, fontWeight: AppTypography.medium)),
                          const SizedBox(height: 4),
                          const Text('70 kg', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: 40, fontWeight: AppTypography.bold, color: Colors.white)),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(color: AppColors.darkAlt, thickness: 1),
                  const SizedBox(height: AppSpacing.md),
                  const Text('목표 0% 달성', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted)),
                  const SizedBox(height: 8),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.darkAlt,
                      borderRadius: AppRadius.bFull,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('70 kg', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted)),
                      Text('→ 75 kg', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // ── ChartCard ─────────────────────────────────────────────────
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('체중 변화 (kg)', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeSub, fontWeight: AppTypography.semibold, color: AppColors.textPrimary)),
                      _PeriodToggle(isDaily: _isDaily, onChanged: (v) => setState(() => _isDaily = v)),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    height: 180,
                    child: LineChart(
                      LineChartData(
                        minY: 68, maxY: 76,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFF5F5F5), strokeWidth: 1),
                        ),
                        borderData:  FlBorderData(show: false),
                        titlesData:  FlTitlesData(
                          leftTitles:   AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 32, getTitlesWidget: (v, _) => Text('${v.toInt()}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)))),
                          bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) {
                            final i = v.toInt();
                            if (i < 0 || i >= _chartData.length) return const SizedBox();
                            return Padding(padding: const EdgeInsets.only(top: 4), child: Text(_chartData[i].date, style: const TextStyle(fontSize: 9, color: AppColors.textMuted)));
                          })),
                          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles:   AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                        extraLinesData: ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: MockData.goalWeight,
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
                        lineBarsData: [
                          LineChartBarData(
                            spots: _chartData.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.weight)).toList(),
                            isCurved:       true,
                            color:          AppColors.indigo,
                            barWidth:       2.5,
                            dotData:        FlDotData(getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(radius: 4, color: AppColors.indigo, strokeWidth: 0, strokeColor: Colors.transparent)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Legend
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.indigo, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(_isDaily ? '일별 체중' : '월별 체중', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeXs, color: AppColors.textMuted)),
                      const SizedBox(width: AppSpacing.lg),
                      Container(width: 16, height: 2, color: AppColors.danger),
                      const SizedBox(width: 6),
                      const Text('체중 목표 (75kg)', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeXs, color: AppColors.textMuted)),
                    ],
                  ),
                  // Monthly stats
                  if (!_isDaily) ...[
                    const SizedBox(height: AppSpacing.md),
                    const Divider(color: AppColors.borderMid),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        _StatChip(label: '6개월 전', value: '72.8 kg', color: AppColors.textMuted),
                        const SizedBox(width: 10),
                        _StatChip(label: '3개월 전', value: '71.0 kg', color: AppColors.indigo),
                        const SizedBox(width: 10),
                        _StatChip(label: '변화량', value: '−2.8 kg', color: AppColors.success),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.xxl),

            // ── RecordFAB ─────────────────────────────────────────────────
            AppButton(
              label:     '+ 체중 기록',
              variant:   ButtonVariant.secondary,
              onPressed: _showWeightModal,
            ),

            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _PeriodToggle extends StatelessWidget {
  final bool isDaily;
  final ValueChanged<bool> onChanged;

  const _PeriodToggle({required this.isDaily, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppColors.surfaceChip, borderRadius: AppRadius.bFull),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _pill('일',   isDaily,  () => onChanged(true)),
          _pill('개월', !isDaily, () => onChanged(false)),
        ],
      ),
    );
  }

  Widget _pill(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color:        active ? AppColors.surface : Colors.transparent,
          borderRadius: AppRadius.bFull,
          boxShadow: active ? [const BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 1))] : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: AppTypography.fontFamily,
            fontSize:   AppTypography.sizeBase,
            fontWeight: active ? AppTypography.semibold : AppTypography.regular,
            color:      active ? AppColors.textPrimary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: AppRadius.bMd),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBody, fontWeight: AppTypography.bold, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeXs, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}

// ── WeightInputSheet ──────────────────────────────────────────────────────────
class _WeightInputSheet extends StatelessWidget {
  final List<int>    intOptions;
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
          const Text('체중 추적기', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeTitle, fontWeight: AppTypography.bold, color: AppColors.textPrimary)),
          const SizedBox(height: AppSpacing.md),
          const Text('📅 오늘', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBody, fontWeight: AppTypography.semibold, color: AppColors.warning)),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _DrumPicker(
                options:    intOptions.map((e) => '$e').toList(),
                index:      intIdx,
                onChanged:  onIntChanged,
                fontSize:   28,
                width:      80,
              ),
              const SizedBox(width: AppSpacing.md),
              _DrumPicker(
                options:    decOptions,
                index:      decIdx,
                onChanged:  onDecChanged,
                fontSize:   24,
                width:      56,
              ),
              const SizedBox(width: AppSpacing.md),
              const Text('kg', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeH3, fontWeight: AppTypography.semibold, color: AppColors.textMuted)),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          AppButton(label: '저장', variant: ButtonVariant.secondary, fullWidth: true, onPressed: onSave),
        ],
      ),
    );
  }
}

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
            icon: const Icon(Icons.keyboard_arrow_up, color: AppColors.textMuted),
            onPressed: () => onChanged((index - 1).clamp(0, options.length - 1)),
          ),
          SizedBox(
            height: 120,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final offset = i - 2;
                final idx    = index + offset;
                if (idx < 0 || idx >= options.length) return const SizedBox(height: 36);
                final isCenter = offset == 0;
                return Container(
                  height: 36,
                  width:  width,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color:        isCenter ? AppColors.surfaceChip : Colors.transparent,
                    borderRadius: AppRadius.bSm,
                  ),
                  child: Opacity(
                    opacity: isCenter ? 1.0 : (offset.abs() == 1 ? 0.4 : 0.15),
                    child: Text(
                      options[idx],
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize:   isCenter ? fontSize : fontSize * 0.65,
                        fontWeight: isCenter ? AppTypography.bold : AppTypography.regular,
                        color:      isCenter ? AppColors.textPrimary : AppColors.textMuted,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textMuted),
            onPressed: () => onChanged((index + 1).clamp(0, options.length - 1)),
          ),
        ],
      ),
    );
  }
}
