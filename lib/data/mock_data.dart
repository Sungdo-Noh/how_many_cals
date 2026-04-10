// ─────────────────────────────────────────────────────────────────────────────
// MockData  ·  Static placeholder data
// ─────────────────────────────────────────────────────────────────────────────
import 'models.dart';

abstract final class MockData {
  // ── WeekDays ──────────────────────────────────────────────────────────────
  static const List<WeekDay> weekDays = [
    WeekDay(dayLabel: '월', date: 17, isToday: false),
    WeekDay(dayLabel: '화', date: 18, isToday: false),
    WeekDay(dayLabel: '수', date: 19, isToday: false),
    WeekDay(dayLabel: '목', date: 20, isToday: false),
    WeekDay(dayLabel: '금', date: 21, isToday: false),
    WeekDay(dayLabel: '토', date: 22, isToday: false),
    WeekDay(dayLabel: '일', date: 23, isToday: true),
  ];

  // ── DayData map (date → data) ─────────────────────────────────────────────
  static const Map<int, DayData> dayData = {
    17: DayData(
      kcal: 135,
      targetKcal: 2263,
      carb: 18,
      protein: 9,
      fat: 4,
      meals: [MealEntry(mealType: '점심', foodName: '샐러드', kcal: 135)],
    ),
    18: DayData(
      kcal: 354,
      targetKcal: 2263,
      carb: 45,
      protein: 22,
      fat: 8,
      meals: [
        MealEntry(mealType: '아침', foodName: '그릭 요거트', kcal: 120),
        MealEntry(mealType: '점심', foodName: '닭가슴살 샐러드', kcal: 234),
      ],
    ),
    19: DayData(
      kcal: 0,
      targetKcal: 2263,
      carb: 0,
      protein: 0,
      fat: 0,
      meals: [],
    ),
    20: DayData(
      kcal: 2390,
      targetKcal: 2263,
      carb: 280,
      protein: 120,
      fat: 85,
      meals: [
        MealEntry(mealType: '아침', foodName: '토스트', kcal: 300),
        MealEntry(mealType: '점심', foodName: '삼겹살 2인분', kcal: 1200),
        MealEntry(mealType: '저녁', foodName: '치킨 반 마리', kcal: 890),
      ],
    ),
    21: DayData(
      kcal: 1980,
      targetKcal: 2263,
      carb: 230,
      protein: 95,
      fat: 72,
      meals: [
        MealEntry(mealType: '아침', foodName: '시리얼', kcal: 380),
        MealEntry(mealType: '점심', foodName: '비빔밥', kcal: 680),
        MealEntry(mealType: '저녁', foodName: '된장찌개 정식', kcal: 920),
      ],
    ),
    22: DayData(
      kcal: 0,
      targetKcal: 2263,
      carb: 0,
      protein: 0,
      fat: 0,
      meals: [],
    ),
    23: DayData(
      kcal: 358,
      targetKcal: 3263,
      carb: 51,
      protein: 13,
      fat: 15,
      meals: [
        MealEntry(mealType: '아침', foodName: '그릭 요거트', kcal: 198),
        MealEntry(mealType: '점심', foodName: '김치볶음밥', kcal: 160),
      ],
    ),
  };

  // ── Macro targets ─────────────────────────────────────────────────────────
  static const int macroTargetCarb = 367;
  static const int macroTargetProtein = 245;
  static const int macroTargetFat = 91;

  // ── Weight data ───────────────────────────────────────────────────────────
  static const List<WeightEntry> dailyWeightData = [
    WeightEntry(date: '03.08', weight: 70.2),
    WeightEntry(date: '03.09', weight: 70.0),
    WeightEntry(date: '03.10', weight: 70.5),
    WeightEntry(date: '03.11', weight: 70.1),
    WeightEntry(date: '03.12', weight: 70.3),
    WeightEntry(date: '03.13', weight: 69.8),
    WeightEntry(date: '03.14', weight: 70.0),
  ];
  static const List<WeightEntry> monthlyWeightData = [
    WeightEntry(date: '10월', weight: 72.8),
    WeightEntry(date: '11월', weight: 72.1),
    WeightEntry(date: '12월', weight: 71.5),
    WeightEntry(date: '01월', weight: 71.0),
    WeightEntry(date: '02월', weight: 70.5),
    WeightEntry(date: '03월', weight: 70.0),
  ];
  static const double goalWeight = 75.0;

  // ── Meal recommendations ──────────────────────────────────────────────────
  static const List<MealRecommendation> recommendations = [
    MealRecommendation(
      id: 1,
      mealType: '아침',
      emoji: '🥗',
      foods: ['그릭 요거트 150g', '바나나 1개', '견과류 한 줌'],
      kcal: 340,
      carb: 38,
      protein: 18,
      fat: 12,
      color: 0xFF4CAF50,
    ),
    MealRecommendation(
      id: 2,
      mealType: '점심',
      emoji: '🍱',
      foods: ['닭가슴살 200g', '현미밥 150g', '샐러드'],
      kcal: 520,
      carb: 55,
      protein: 45,
      fat: 8,
      color: 0xFF42A5F5,
    ),
    MealRecommendation(
      id: 3,
      mealType: '저녁',
      emoji: '🐟',
      foods: ['연어 스테이크 150g', '브로콜리 200g', '고구마 100g'],
      kcal: 480,
      carb: 35,
      protein: 38,
      fat: 18,
      color: 0xFF7E57C2,
    ),
    MealRecommendation(
      id: 4,
      mealType: '간식',
      emoji: '🍎',
      foods: ['아몬드 20g', '사과 1/2개'],
      kcal: 195,
      carb: 18,
      protein: 5,
      fat: 10,
      color: 0xFFFF8F00,
    ),
  ];

  // ── Camera AI results ─────────────────────────────────────────────────────
  static const List<AiResult> aiResults = [
    AiResult(
      id: 1,
      foodName: '김치볶음밥',
      confidence: 93,
      serving: '1공기',
      kcal: 520,
      isTopResult: true,
    ),
    AiResult(
      id: 2,
      foodName: '오므라이스',
      confidence: 4,
      serving: '1인분',
      kcal: 480,
      isTopResult: false,
    ),
    AiResult(
      id: 3,
      foodName: '볶음밥',
      confidence: 2,
      serving: '1인분',
      kcal: 465,
      isTopResult: false,
    ),
    AiResult(id: 4, foodName: '직접 입력', isTopResult: false),
  ];

  // ── Manual food list ──────────────────────────────────────────────────────
  static const List<ManualFood> manualFoods = [
    ManualFood(
      id: 1,
      name: '김치볶음밥',
      kcal: 520,
      carb: 70,
      protein: 15,
      fat: 18,
      unit: '1공기',
    ),
    ManualFood(
      id: 2,
      name: '비빔밥',
      kcal: 490,
      carb: 75,
      protein: 18,
      fat: 12,
      unit: '1인분',
    ),
    ManualFood(
      id: 3,
      name: '된장찌개',
      kcal: 180,
      carb: 12,
      protein: 14,
      fat: 7,
      unit: '1그릇',
    ),
    ManualFood(
      id: 4,
      name: '삼겹살',
      kcal: 395,
      carb: 0,
      protein: 17,
      fat: 35,
      unit: '100g',
    ),
    ManualFood(
      id: 5,
      name: '닭가슴살',
      kcal: 165,
      carb: 0,
      protein: 31,
      fat: 3,
      unit: '100g',
    ),
    ManualFood(
      id: 6,
      name: '바나나',
      kcal: 89,
      carb: 23,
      protein: 1,
      fat: 0,
      unit: '1개',
    ),
    ManualFood(
      id: 7,
      name: '그릭 요거트',
      kcal: 130,
      carb: 8,
      protein: 15,
      fat: 4,
      unit: '150g',
    ),
    ManualFood(
      id: 8,
      name: '현미밥',
      kcal: 310,
      carb: 66,
      protein: 6,
      fat: 2,
      unit: '200g',
    ),
    ManualFood(
      id: 9,
      name: '샐러드',
      kcal: 95,
      carb: 8,
      protein: 4,
      fat: 5,
      unit: '1인분',
    ),
    ManualFood(
      id: 10,
      name: '달걀 프라이',
      kcal: 90,
      carb: 0,
      protein: 6,
      fat: 7,
      unit: '1개',
    ),
  ];

  // ── Calorie stats (for StatsScreen) ──────────────────────────────────────
  static const List<Map<String, dynamic>> calorieStats = [
    {'date': '03.08', 'kcal': 135},
    {'date': '03.09', 'kcal': 354},
    {'date': '03.10', 'kcal': 0},
    {'date': '03.11', 'kcal': 2390},
    {'date': '03.12', 'kcal': 1980},
    {'date': '03.13', 'kcal': 0},
    {'date': '03.14', 'kcal': 358},
  ];
  static const int dailyGoalKcal = 2263;

  // ── Initial user info ─────────────────────────────────────────────────────
  static const UserInfo initialUserInfo = UserInfo(
    nickname: '노동도',
    currentWeight: 70.0,
    goalWeight: 75.0,
    dailyTargetKcal: 2263,
    height: 175.0,
    activityLevel: '3단계 (보통)',
    gender: '남성',
    email: 'user@email.com',
  );

  static const List<String> quickCategories = [
    '자주 먹는 음식',
    '아침 식사',
    '점심 식사',
    '저녁 식사',
  ];

  static const List<double> servingOptions = [0.5, 1.0, 1.5, 2.0];
}
