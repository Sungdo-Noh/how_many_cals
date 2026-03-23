// ─────────────────────────────────────────────────────────────────────────────
// Models  ·  Data layer
// ─────────────────────────────────────────────────────────────────────────────

class MealEntry {
  final String mealType; // 아침 / 점심 / 저녁 / 간식
  final String foodName;
  final int kcal;

  const MealEntry({
    required this.mealType,
    required this.foodName,
    required this.kcal,
  });
}

class DayData {
  final int kcal;
  final int targetKcal;
  final int carb;
  final int protein;
  final int fat;
  final List<MealEntry> meals;

  const DayData({
    required this.kcal,
    required this.targetKcal,
    required this.carb,
    required this.protein,
    required this.fat,
    required this.meals,
  });
}

class WeekDay {
  final String dayLabel;
  final int date;
  final bool isToday;

  const WeekDay({
    required this.dayLabel,
    required this.date,
    required this.isToday,
  });
}

class WeightEntry {
  final String date;
  final double weight;

  const WeightEntry({required this.date, required this.weight});
}

class MealRecommendation {
  final int id;
  final String mealType;
  final String emoji;
  final List<String> foods;
  final int kcal;
  final int carb;
  final int protein;
  final int fat;
  final int color; // 0xFFRRGGBB

  const MealRecommendation({
    required this.id,
    required this.mealType,
    required this.emoji,
    required this.foods,
    required this.kcal,
    required this.carb,
    required this.protein,
    required this.fat,
    required this.color,
  });
}

class AiResult {
  final int id;
  final String foodName;
  final int? confidence;
  final String? serving;
  final int? kcal;
  final bool isTopResult;

  const AiResult({
    required this.id,
    required this.foodName,
    this.confidence,
    this.serving,
    this.kcal,
    required this.isTopResult,
  });
}

class ManualFood {
  final int id;
  final String name;
  final int kcal;
  final int carb;
  final int protein;
  final int fat;
  final String unit;

  const ManualFood({
    required this.id,
    required this.name,
    required this.kcal,
    required this.carb,
    required this.protein,
    required this.fat,
    required this.unit,
  });
}

class UserInfo {
  final String nickname;
  final double currentWeight;
  final double goalWeight;
  final int dailyTargetKcal;
  final double height;
  final String activityLevel;
  final String gender;
  final String email;

  const UserInfo({
    required this.nickname,
    required this.currentWeight,
    required this.goalWeight,
    required this.dailyTargetKcal,
    required this.height,
    required this.activityLevel,
    required this.gender,
    required this.email,
  });

  UserInfo copyWith({
    String? nickname,
    double? currentWeight,
    double? goalWeight,
    int? dailyTargetKcal,
    double? height,
    String? activityLevel,
    String? gender,
    String? email,
  }) {
    return UserInfo(
      nickname:        nickname        ?? this.nickname,
      currentWeight:   currentWeight   ?? this.currentWeight,
      goalWeight:      goalWeight      ?? this.goalWeight,
      dailyTargetKcal: dailyTargetKcal ?? this.dailyTargetKcal,
      height:          height          ?? this.height,
      activityLevel:   activityLevel   ?? this.activityLevel,
      gender:          gender          ?? this.gender,
      email:           email           ?? this.email,
    );
  }
}
