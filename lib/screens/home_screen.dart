// ─────────────────────────────────────────────────────────────────────────────
// HomeScreen
// Frame: "Home" — independent screen frame
// Layers: Header / WeeklyCalendar / CalorieGauge / CalorieDisplay / MacroRow / RecordButton
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/calorie_gauge.dart';
import '../widgets/common/macro_bar.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedDate = 23;

  DayData get _data => MockData.dayData[_selectedDate]!;
  WeekDay get _selDay => MockData.weekDays.firstWhere((d) => d.date == _selectedDate);

  int get _pctOfGoal =>
      _data.targetKcal > 0 ? ((_data.kcal / _data.targetKcal) * 100).round() : 0;

  // ── Bottom sheet ──────────────────────────────────────────────────────────
  void _showFoodList() {
    if (_data.meals.isEmpty) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _FoodListSheet(
        date: _selectedDate,
        dayLabel: _selDay.dayLabel,
        data: _data,
        pctOfGoal: _pctOfGoal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // ── Layer: Header ──────────────────────────────────────────────
          _Header(selectedDate: _selectedDate, dayLabel: _selDay.dayLabel),

          // ── Layer: WeeklyCalendar ──────────────────────────────────────
          _WeeklyCalendar(
            selected: _selectedDate,
            onSelect: (d) => setState(() => _selectedDate = d),
          ),

          // ── Layer: CalorieGauge ────────────────────────────────────────
          Expanded(
            child: Center(
              child: CalorieGauge(
                kcal:   _data.kcal,
                target: _data.targetKcal,
              ),
            ),
          ),

          // ── Layer: CalorieDisplay ──────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${_data.kcal}',
                  style: const TextStyle(
                    fontFamily:     AppTypography.fontFamily,
                    fontSize:       40,
                    fontWeight:     AppTypography.black,
                    color:          AppColors.textPrimary,
                    letterSpacing:  -1.5,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '/ ${_data.targetKcal.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} kcal',
                  style: const TextStyle(
                    fontFamily: AppTypography.fontFamily,
                    fontSize:   AppTypography.sizeH3,
                    fontWeight: AppTypography.regular,
                    color:      AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),

          // ── Layer: MacroRow ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
            child: Row(
              children: [
                MacroBar(label: '탄수화물', cur: _data.carb,    total: MockData.macroTargetCarb,    color: AppColors.macroCarb),
                const SizedBox(width: AppSpacing.md),
                MacroBar(label: '단백질',   cur: _data.protein, total: MockData.macroTargetProtein, color: AppColors.macroProtein),
                const SizedBox(width: AppSpacing.md),
                MacroBar(label: '지방',     cur: _data.fat,     total: MockData.macroTargetFat,     color: AppColors.macroFat),
              ],
            ),
          ),

          // ── Layer: RecordButton ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: _RecordButton(
              mealCount: _data.meals.length,
              pct:       _pctOfGoal,
              onTap:     _showFoodList,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final int selectedDate;
  final String dayLabel;

  const _Header({required this.selectedDate, required this.dayLabel});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 14, AppSpacing.xl, 8),
      child: Row(
        children: [
          Image.asset('assets/logo/logo.png', width: 24, height: 24),
          const SizedBox(width: 8),
          const Text(
            '오칼몇',
            style: TextStyle(
              fontFamily:    AppTypography.fontFamily,
              fontSize:      21,
              fontWeight:    AppTypography.black,
              color:         AppColors.textPrimary, // Changed from primary to textPrimary for better harmony
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          Text(
            '3월 $selectedDate일 ($dayLabel)',
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize:   AppTypography.sizeMd,
              fontWeight: AppTypography.medium,
              color:      AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ── WeeklyCalendar ────────────────────────────────────────────────────────────
class _WeeklyCalendar extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;

  const _WeeklyCalendar({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        children: [
          Row(
            children: MockData.weekDays.map((d) {
              final isSelected = selected == d.date;
              final dayKcal    = MockData.dayData[d.date]?.kcal ?? 0;
              return Expanded(
                child: GestureDetector(
                  onTap: () => onSelect(d.date),
                  child: Column(
                    children: [
                      Text(
                        d.dayLabel,
                        style: const TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize:   AppTypography.sizeXs,
                          color:      AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        width: 30, height: 30,
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.bSm,
                          color: isSelected
                              ? AppColors.primary
                              : d.isToday ? AppColors.primaryLight : Colors.transparent,
                        ),
                        child: Center(
                          child: Text(
                            '${d.date}',
                            style: TextStyle(
                              fontFamily: AppTypography.fontFamily,
                              fontSize:   16,
                              fontWeight: (d.isToday || isSelected) ? AppTypography.black : AppTypography.medium,
                              color: isSelected ? Colors.white
                                  : d.isToday ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dayKcal > 0 ? '$dayKcal' : '',
                        style: TextStyle(
                          fontFamily: AppTypography.fontFamily,
                          fontSize:   AppTypography.sizeXs,
                          color:      isSelected ? AppColors.primary : AppColors.textHint,
                          fontWeight: isSelected ? AppTypography.bold : AppTypography.regular,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
        ],
      ),
    );
  }
}

// ── RecordButton ──────────────────────────────────────────────────────────────
class _RecordButton extends StatelessWidget {
  final int mealCount;
  final int pct;
  final VoidCallback onTap;

  const _RecordButton({
    required this.mealCount,
    required this.pct,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasMeals = mealCount > 0;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxxl, vertical: 13),
        decoration: BoxDecoration(
          color:        hasMeals ? AppColors.textPrimary : AppColors.surface,
          borderRadius: AppRadius.bFull,
          border:       Border.all(color: AppColors.textPrimary, width: 2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '기록됨: $mealCount',
              style: TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize:   AppTypography.sizeBody,
                fontWeight: AppTypography.semibold,
                color:      hasMeals ? Colors.white : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── FoodListSheet ─────────────────────────────────────────────────────────────
class _FoodListSheet extends StatelessWidget {
  final int date;
  final String dayLabel;
  final DayData data;
  final int pctOfGoal;

  const _FoodListSheet({
    required this.date,
    required this.dayLabel,
    required this.data,
    required this.pctOfGoal,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color:        AppColors.surface,
        borderRadius: BorderRadius.vertical(top: AppRadius.xxl),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color:        AppColors.border,
                borderRadius: AppRadius.bFull,
              ),
            ),
          ),
          // Title row
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '3월 $date일 식사 기록',
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize:   AppTypography.sizeTitle,
                      fontWeight: AppTypography.bold,
                      color:      AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    '총 ${data.kcal} kcal',
                    style: const TextStyle(
                      fontFamily: AppTypography.fontFamily,
                      fontSize:   AppTypography.sizeMd,
                      color:      AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Progress bar
          Container(
            padding:      const EdgeInsets.all(14),
            decoration:   BoxDecoration(
              color:        AppColors.surfaceAlt,
              borderRadius: AppRadius.bLg,
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('목표 대비', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textMuted)),
                    Text(
                      '$pctOfGoal%',
                      style: TextStyle(
                        fontFamily: AppTypography.fontFamily,
                        fontSize:   AppTypography.sizeBase,
                        fontWeight: AppTypography.bold,
                        color:      pctOfGoal > 100 ? AppColors.danger : AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: AppRadius.bFull,
                  child: LinearProgressIndicator(
                    value:           (pctOfGoal / 100).clamp(0.0, 1.0),
                    minHeight:       6,
                    backgroundColor: AppColors.border,
                    valueColor:      AlwaysStoppedAnimation<Color>(
                      pctOfGoal > 100 ? AppColors.danger : AppColors.success,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Meal list
          ...data.meals.map((m) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _MealListItem(entry: m),
          )),
        ],
      ),
    );
  }
}

class _MealListItem extends StatelessWidget {
  final MealEntry entry;
  const _MealListItem({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:        AppColors.surfaceAlt,
        borderRadius: AppRadius.bMd,
      ),
      child: Row(
        children: [
          Container(
            padding:    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color:        AppColors.primary,
              borderRadius: AppRadius.bFull,
            ),
            child: Text(
              entry.mealType,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize:   AppTypography.sizeXs,
                fontWeight: AppTypography.bold,
                color:      Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              entry.foodName,
              style: const TextStyle(
                fontFamily: AppTypography.fontFamily,
                fontSize:   AppTypography.sizeBody,
                fontWeight: AppTypography.medium,
                color:      AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            '${entry.kcal} kcal',
            style: const TextStyle(
              fontFamily: AppTypography.fontFamily,
              fontSize:   AppTypography.sizeBody,
              fontWeight: AppTypography.bold,
              color:      AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
