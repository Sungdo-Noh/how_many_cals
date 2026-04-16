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
  final int id; // ai_model_index (or 0 for '직접 입력')
  final String foodName;
  final double? confidence; // confidence_score (0.0 ~ 1.0)
  final String? serving; // 화면 표시용 포맷팅 문자열
  final String? servingUnit; // BOWL, SERVING 등
  final String? servingUnitLabel; // "1", "0.5" 등 수량
  final int? kcal;
  final bool isTopResult;

  const AiResult({
    required this.id,
    required this.foodName,
    this.confidence,
    this.serving,
    this.servingUnit,
    this.servingUnitLabel,
    this.kcal,
    required this.isTopResult,
  });

  /// 제공 단위 enum 기반으로 화면 표시만들기
  String get servingDisplay {
    final label = servingUnitLabel ?? '1';
    switch (servingUnit) {
      case 'BOWL': return '$label공기';
      case 'SERVING': return '$label인분';
      case 'PORTION': return '$label포션';
      case 'HAND_PORTION': return '한 줌';
      case 'PIECE': return '$label개';
      case 'SLICE': return '$label조각';
      case 'CUP': return '$label콵';
      case 'DISH': return '$label접시';
      case 'WHOLE': return '통';
      case 'SIDE_DISH_BOWL': return '$label취';
      case 'SLAB': return '$label덮어리';
      case 'CHUNK': return '$label덩어리';
      case 'PACK': return '$label팩';
      default: return serving ?? '1인분';
    }
  }

  /// 백엔드 confidence_score (0.0~1.0) → 퍼센트 정수 (%)
  int? get confidencePct =>
      confidence != null ? (confidence! * 100).round() : null;

  factory AiResult.fromJson(Map<String, dynamic> json) {
    final score = (json['confidence_score'] as num?)?.toDouble();
    return AiResult(
      id: (json['ai_model_index'] as num?)?.toInt() ?? 0,
      foodName: json['food_name'] as String? ?? '',
      confidence: score,
      servingUnit: json['serving_unit'] as String?,
      servingUnitLabel: json['serving_unit_label'] as String?,
      kcal: null, // �재 서버 응답에 kcal 포함 안 됨
      isTopResult: score != null && score >= 0.9,
    );
  }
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
