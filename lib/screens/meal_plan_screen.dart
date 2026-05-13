import 'package:flutter/material.dart';

import '../data/mock_data.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_radius.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/macro_chip.dart';
import '../widgets/common/screen_header.dart';
import '../widgets/common/section_label.dart';

/// 식단 추천 화면.
class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  static const int _remainingKcal = 3263 - 358;
  static final int _totalRecommended = MockData.recommendations.fold(
    0,
    (sum, meal) => sum + meal.kcal,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ScreenHeader(
        title: '식단 추천',
        subtitle: '남은 칼로리에 맞춘 오늘의 추천 식단',
        actions: IconButton(
          onPressed: () {},
          icon: const Icon(Icons.refresh_rounded),
          tooltip: '새로 고침',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.screen),
        children: [
          _CalorieBanner(
            remaining: _remainingKcal,
            total: _totalRecommended,
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionLabel(label: '오늘 추천 식단'),
          const SizedBox(height: AppSpacing.sm),
          ...MockData.recommendations.map(
            (meal) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _MealCard(meal: meal),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalorieBanner extends StatelessWidget {
  final int remaining;
  final int total;

  const _CalorieBanner({
    required this.remaining,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      variant: CardVariant.tinted,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '오늘 더 먹을 수 있는 칼로리',
            style: AppTypography.bodyMuted.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$remaining',
                style: AppTypography.display.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  'kcal',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.bLg,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '추천 합계',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Text(
                  '$total kcal',
                  style: AppTypography.body.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  final MealRecommendation meal;

  const _MealCard({
    required this.meal,
  });

  @override
  Widget build(BuildContext context) {
    final mealColor = Color(meal.color);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: mealColor.withValues(alpha: 0.12),
                  borderRadius: AppRadius.bLg,
                ),
                alignment: Alignment.center,
                child: Text(meal.emoji, style: const TextStyle(fontSize: 25)),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      meal.mealType,
                      style: AppTypography.caption.copyWith(
                        color: mealColor,
                        fontWeight: AppTypography.bold,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(meal.foods.join(' · '), style: AppTypography.body),
                  ],
                ),
              ),
              Text('${meal.kcal}', style: AppTypography.h2),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              MacroChip(
                label: '탄수',
                value: meal.carb,
                color: AppColors.macroCarb,
              ),
              const SizedBox(width: AppSpacing.sm),
              MacroChip(
                label: '단백질',
                value: meal.protein,
                color: AppColors.macroProtein,
              ),
              const SizedBox(width: AppSpacing.sm),
              MacroChip(
                label: '지방',
                value: meal.fat,
                color: AppColors.macroFat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
