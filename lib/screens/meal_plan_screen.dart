// ─────────────────────────────────────────────────────────────────────────────
// MealPlanScreen
// Frame: "MealPlan" — independent screen frame
// Layers: Header / CalorieBanner / MealCardList
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/macro_chip.dart';
import '../widgets/common/section_label.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  final Set<int> _addedIds = {};

  static const int _remainingKcal = 3263 - 358;
  static final int _totalRecommended = MockData.recommendations.fold(0, (s, r) => s + r.kcal);

  void _toggle(int id) =>
      setState(() => _addedIds.contains(id) ? _addedIds.remove(id) : _addedIds.add(id));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceAlt,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ─────────────────────────────────────────────────────
            Container(
              height:     56,
              padding:    const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                boxShadow: [BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2))],
              ),
              child: Row(
                children: [
                  const Text(
                    '식단 추천',
                    style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeH2, fontWeight: AppTypography.bold, color: AppColors.textPrimary),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(color: const Color(0xFFF0F4FF), borderRadius: AppRadius.bFull),
                    child: const Row(
                      children: [
                        Icon(Icons.refresh, size: 13, color: AppColors.indigo),
                        SizedBox(width: 6),
                        Text('새로 받기', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, fontWeight: AppTypography.semibold, color: AppColors.indigo)),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ── Content ────────────────────────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  // CalorieBanner
                  _CalorieBanner(remaining: _remainingKcal, total: _totalRecommended),
                  const SizedBox(height: AppSpacing.lg),
                  const SectionLabel(label: '오늘의 추천 식단'),
                  const SizedBox(height: AppSpacing.sm),
                  ...MockData.recommendations.map((meal) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                    child: _MealCard(
                      meal:     meal,
                      added:    _addedIds.contains(meal.id),
                      onToggle: () => _toggle(meal.id),
                    ),
                  )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── CalorieBanner ─────────────────────────────────────────────────────────────
class _CalorieBanner extends StatelessWidget {
  final int remaining;
  final int total;

  const _CalorieBanner({required this.remaining, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryBanner],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.bXl,
        boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('오늘 남은 섭취 가능 칼로리', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: Color(0xCCFFFFFF))),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('$remaining', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: 36, fontWeight: AppTypography.black, color: Colors.white)),
              const SizedBox(width: 8),
              const Text('kcal', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd + 3, color: Color(0xCCFFFFFF))),
            ],
          ),
          const Divider(color: Color(0x40FFFFFF), height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('추천 식단 합계', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: Color(0xB3FFFFFF))),
              Text('$total kcal', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBody, fontWeight: AppTypography.bold, color: Colors.white)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── MealCard ──────────────────────────────────────────────────────────────────
class _MealCard extends StatelessWidget {
  final MealRecommendation meal;
  final bool added;
  final VoidCallback onToggle;

  const _MealCard({required this.meal, required this.added, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final mealColor = Color(meal.color);
    return AppCard(
      child: Column(
        children: [
          // Top row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Emoji
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color:        mealColor.withValues(alpha: 0.10),
                  borderRadius: AppRadius.bLg,
                ),
                child: Center(child: Text(meal.emoji, style: const TextStyle(fontSize: 22))),
              ),
              const SizedBox(width: AppSpacing.md),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(color: mealColor, borderRadius: AppRadius.bFull),
                      child: Text(meal.mealType, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeSm, fontWeight: AppTypography.bold, color: Colors.white)),
                    ),
                    const SizedBox(height: 4),
                    ...meal.foods.map((f) => Text(f, style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeBase, color: AppColors.textSecondary))),
                  ],
                ),
              ),
              // Kcal
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(text: '${meal.kcal}', style: const TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeH3, fontWeight: AppTypography.black, color: AppColors.textPrimary)),
                    const TextSpan(text: ' kcal', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeXs, color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),

          // Macro row
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: AppSpacing.md),
            child: Row(
              children: [
                MacroChip(label: '탄수화물', value: meal.carb,    color: AppColors.macroCarb),
                const SizedBox(width: 8),
                MacroChip(label: '단백질',   value: meal.protein, color: AppColors.macroProtein),
                const SizedBox(width: 8),
                MacroChip(label: '지방',     value: meal.fat,     color: AppColors.macroFat),
              ],
            ),
          ),

          // Add button
          GestureDetector(
            onTap: onToggle,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width:   double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color:        added ? AppColors.primaryLight : AppColors.surfaceAlt,
                borderRadius: AppRadius.bLg,
                border:       Border.all(
                  color: added ? AppColors.primary : AppColors.primaryLight,
                  width: 1.5,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (added) ...[
                    const Icon(Icons.check, size: 14, color: AppColors.primary),
                    const SizedBox(width: 6),
                    const Text('추가됨', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, fontWeight: AppTypography.semibold, color: AppColors.primary)),
                  ] else
                    const Text('+ 식단에 추가하기', style: TextStyle(fontFamily: AppTypography.fontFamily, fontSize: AppTypography.sizeMd, fontWeight: AppTypography.semibold, color: AppColors.primary)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
