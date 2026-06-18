// File description: Meal planning screen for diet guidance. It presents recommendation-oriented UI that
// helps the user plan meals around calorie and nutrition goals.

import 'package:flutter/material.dart';

import '../data/food_service.dart';
import '../data/models.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';
import '../tokens/app_typography.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/app_card.dart';
import '../widgets/common/macro_chip.dart';
import '../widgets/common/screen_header.dart';

class MealPlanScreen extends StatefulWidget {
  const MealPlanScreen({super.key});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  late final DateTime _targetDate = _tomorrowInSeoul();
  bool _isLoading = true;
  String? _errorMessage;
  DailyRecommendationGenerationResult? _generationResult;
  DailyRecommendationLookupResult? _lookupResult;
  List<MealRecommendation> _recommendations = const [];
  int _loadRequestId = 0;

  @override
  void initState() {
    super.initState();
    _loadRecommendations();
  }

  Future<void> _loadRecommendations({bool forceGenerate = false}) async {
    final requestId = ++_loadRequestId;
    final previousFingerprint = _recommendationFingerprint(_recommendations);
    debugPrint(
      '[MealRecPage] load start targetDate=${_formatApiDate(_targetDate)} '
      'forceGenerate=$forceGenerate requestId=$requestId '
      'previous=$previousFingerprint',
    );
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      if (forceGenerate) {
        _generationResult = null;
        _lookupResult = null;
        _recommendations = const [];
      }
    });

    DailyRecommendationGenerationResult? parsedGeneration;
    DailyRecommendationLookupResult? lookup;
    List<MealRecommendation> recommendations = const [];
    Map<String, dynamic>? generationResult;
    Map<String, dynamic>? detailResult;

    if (!forceGenerate) {
      detailResult = await FoodService.fetchDailyRecommendations(
        date: _targetDate,
      );
      if (!_isActiveRequest(requestId)) return;

      lookup = _lookupFrom(detailResult);
      recommendations = lookup?.meals ?? const <MealRecommendation>[];
      debugPrint(
        '[MealRecPage] existing detail result '
        'success=${detailResult['success']} status=${lookup?.status} '
        'recommendations=${recommendations.length}',
      );

      if (detailResult['success'] == true && recommendations.isNotEmpty) {
        setState(() {
          _isLoading = false;
          _generationResult = null;
          _lookupResult = lookup;
          _recommendations = recommendations;
          _errorMessage = null;
        });
        debugPrint('[MealRecPage] loaded existing recommendations');
        return;
      }
    }

    final generation = await FoodService.generateDailyRecommendation(
      date: _targetDate,
    );
    if (!_isActiveRequest(requestId)) return;
    generationResult = generation;
    debugPrint(
      '[MealRecPage] generation result '
      'success=${generation['success']} message=${generation['message']}',
    );

    parsedGeneration = _generationFrom(generation);
    debugPrint(
      '[MealRecPage] generation parsed '
      'status=${parsedGeneration?.status} '
      'failure=${parsedGeneration?.failureReason}',
    );

    var detail = await FoodService.fetchDailyRecommendations(
      date: _targetDate,
      bypassCache: forceGenerate,
    );
    if (!_isActiveRequest(requestId)) return;
    detailResult = detail;
    debugPrint(
      '[MealRecPage] detail result '
      'success=${detail['success']} message=${detail['message']}',
    );

    lookup = _lookupFrom(detail);
    recommendations = lookup?.meals ?? const <MealRecommendation>[];
    var currentFingerprint = _recommendationFingerprint(recommendations);
    if (forceGenerate &&
        parsedGeneration?.isGenerated == true &&
        previousFingerprint.isNotEmpty &&
        currentFingerprint == previousFingerprint) {
      debugPrint(
        '[MealRecPage] regenerated detail matched previous menu '
        'fingerprint=$currentFingerprint; retrying detail fetch',
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!_isActiveRequest(requestId)) return;

      detail = await FoodService.fetchDailyRecommendations(
        date: _targetDate,
        bypassCache: true,
      );
      if (!_isActiveRequest(requestId)) return;
      detailResult = detail;
      lookup = _lookupFrom(detail);
      recommendations = lookup?.meals ?? const <MealRecommendation>[];
      currentFingerprint = _recommendationFingerprint(recommendations);
      debugPrint(
        '[MealRecPage] retry detail fingerprint=$currentFingerprint '
        'sameAsPrevious=${currentFingerprint == previousFingerprint}',
      );
    }
    debugPrint(
      '[MealRecPage] detail parsed '
      'id=${lookup?.recommendationId} date=${lookup?.recommendationDate} '
      'status=${lookup?.status} target=${lookup?.targetDailyKcal} '
      'recommendations=${recommendations.length} '
      'fingerprint=$currentFingerprint',
    );
    for (final item in recommendations) {
      debugPrint(
        '[MealRecPage] card macro ${item.mealType} '
        'kcal=${item.kcal} carb=${item.carb} '
        'protein=${item.protein} fat=${item.fat}',
      );
    }

    setState(() {
      _isLoading = false;
      _generationResult = parsedGeneration;
      _lookupResult = lookup;
      _recommendations = recommendations;
      _errorMessage = _errorMessageFor(
        recommendations: recommendations,
        lookup: lookup,
        generationData: parsedGeneration,
        generationResult: generationResult,
        detailResult: detailResult,
      );
    });
    debugPrint(
      '[MealRecPage] load done '
      'cards=${_recommendations.length} error=$_errorMessage',
    );
  }

  Future<void> _regenerateRecommendations() {
    return _loadRecommendations(forceGenerate: true);
  }

  bool _isActiveRequest(int requestId) {
    return mounted && requestId == _loadRequestId;
  }

  String _recommendationFingerprint(List<MealRecommendation> recommendations) {
    return recommendations
        .map(
          (item) =>
              '${item.mealType}:${item.foods.join('+')}:${item.kcal}',
        )
        .join('|');
  }

  DailyRecommendationLookupResult? _lookupFrom(Map<String, dynamic> result) {
    final data = result['data'];
    return data is DailyRecommendationLookupResult ? data : null;
  }

  DailyRecommendationGenerationResult? _generationFrom(
    Map<String, dynamic> result,
  ) {
    final data = result['data'];
    return data is DailyRecommendationGenerationResult ? data : null;
  }

  String? _errorMessageFor({
    required List<MealRecommendation> recommendations,
    required DailyRecommendationLookupResult? lookup,
    required DailyRecommendationGenerationResult? generationData,
    required Map<String, dynamic>? generationResult,
    required Map<String, dynamic>? detailResult,
  }) {
    if (recommendations.isNotEmpty) return null;
    if (lookup?.status == 'FAILED') {
      return lookup?.failureReason ?? '추천 후보가 부족해요.';
    }
    if (generationData?.status == 'FAILED') {
      return generationData?.failureReason ?? '추천 후보가 부족해요.';
    }
    if (generationResult != null && generationResult['success'] != true) {
      return generationResult['message'] as String? ?? '식단 추천을 생성하지 못했어요.';
    }
    if (detailResult != null && detailResult['success'] != true) {
      return detailResult['message'] as String? ?? '추천 식단을 불러오지 못했어요.';
    }
    return '생성된 추천 식단이 아직 없어요.';
  }

  static DateTime _tomorrowInSeoul() {
    final nowInSeoul = DateTime.now().toUtc().add(const Duration(hours: 9));
    return DateTime(nowInSeoul.year, nowInSeoul.month, nowInSeoul.day + 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const ScreenHeader(title: '식단 추천', subtitle: '내일의 식단을 준비해요'),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _loadRecommendations,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.screen),
            children: [
              if (_isLoading)
                const _RecommendationLoadingCard()
              else if (_recommendations.isNotEmpty) ...[
                for (final recommendation in _recommendations) ...[
                  _MealRecommendationCard(
                    recommendation: recommendation,
                    targetKcal: _lookupResult?.targetKcalFor(
                      recommendation.mealType,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                AppButton(
                  label: '다시 생성',
                  icon: const Icon(Icons.refresh_rounded),
                  variant: ButtonVariant.outline,
                  fullWidth: true,
                  onPressed: _regenerateRecommendations,
                ),
              ] else
                _RecommendationErrorCard(
                  message: _errorMessage ?? '식단 추천을 불러오지 못했어요.',
                  status: _generationResult?.status,
                  onRetry: _loadRecommendations,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendationLoadingCard extends StatelessWidget {
  const _RecommendationLoadingCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      variant: CardVariant.tinted,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: AppSpacing.sm),
          const SizedBox(
            width: 42,
            height: 42,
            child: CircularProgressIndicator(
              strokeWidth: 4,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('추천 식단을 만들고 있어요', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '조건에 맞는 후보를 찾는 중이에요.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _MealRecommendationCard extends StatelessWidget {
  final MealRecommendation recommendation;
  final int? targetKcal;

  const _MealRecommendationCard({
    required this.recommendation,
    required this.targetKcal,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(recommendation.color);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  recommendation.emoji,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _mealTypeLabel(recommendation.mealType),
                      style: AppTypography.title,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${recommendation.kcal} kcal',
                      style: AppTypography.bodyMuted,
                    ),
                    if (targetKcal != null) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text('목표 $targetKcal kcal', style: AppTypography.caption),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final food in recommendation.foods)
                _FoodNameChip(label: food),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              MacroChip(
                label: '탄수화물',
                value: recommendation.carb,
                color: AppColors.macroCarb,
              ),
              const SizedBox(width: AppSpacing.sm),
              MacroChip(
                label: '단백질',
                value: recommendation.protein,
                color: AppColors.macroProtein,
              ),
              const SizedBox(width: AppSpacing.sm),
              MacroChip(
                label: '지방',
                value: recommendation.fat,
                color: AppColors.macroFat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FoodNameChip extends StatelessWidget {
  final String label;

  const _FoodNameChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label, style: AppTypography.caption),
    );
  }
}

class _RecommendationErrorCard extends StatelessWidget {
  final String message;
  final String? status;
  final VoidCallback onRetry;

  const _RecommendationErrorCard({
    required this.message,
    required this.status,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: AppColors.warning,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('추천 식단을 만들지 못했어요', style: AppTypography.title),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodyMuted,
          ),
          if (status != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text('상태 $status', style: AppTypography.caption),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: '다시 시도',
            icon: const Icon(Icons.refresh_rounded),
            fullWidth: true,
            onPressed: onRetry,
          ),
        ],
      ),
    );
  }
}

String _formatApiDate(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

String _mealTypeLabel(String mealType) {
  return switch (mealType) {
    'BREAKFAST' => '아침',
    'LUNCH' => '점심',
    'DINNER' => '저녁',
    'SNACK' => '간식',
    _ => mealType,
  };
}
