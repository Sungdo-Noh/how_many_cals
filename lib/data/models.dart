/*
  앱에서 사용하는 "데이터 모델(타입)" 모음입니다.

  - 화면(UI)과 API 응답을 연결할 때 기준이 되는 구조체들입니다.
  - 지금은 MockData에서도 이 모델들을 사용합니다.
*/

/// 식단(한 끼) 기록 1개를 표현하는 모델.
class MealEntry {
  final String mealType;
  final String foodName;
  final int kcal;
  final int carb;
  final int protein;
  final int fat;

  const MealEntry({
    required this.mealType,
    required this.foodName,
    required this.kcal,
    this.carb = 0,
    this.protein = 0,
    this.fat = 0,
  });
}

/// 특정 날짜의 요약 데이터(총 칼로리/목표/탄단지/식단 리스트).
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

/// 홈의 주간 캘린더에서 사용하는 날짜 표시 모델.
class WeekDay {
  final String dayLabel;
  final int date;
  final bool isToday;
  final DateTime? dateTime;

  const WeekDay({
    required this.dayLabel,
    required this.date,
    required this.isToday,
    this.dateTime,
  });
}

/// 체중 그래프에 표시되는 날짜-체중 데이터 1개.
class WeightEntry {
  final String date;
  final double weight;

  const WeightEntry({required this.date, required this.weight});
}

/// 식단 추천 카드에서 사용하는 "추천 식단" 모델.
class MealRecommendation {
  final int id;
  final String mealType;
  final String emoji;
  final List<String> foods;
  final int kcal;
  final int carb;
  final int protein;
  final int fat;
  final int color;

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

/// AI가 분석한 음식 후보 1개(이름/신뢰도/서빙/칼로리 등).
class AiResult {
  final int id;
  final int? foodId;
  final String foodName;
  final double? confidence;
  final String? serving;
  final String? servingUnit;
  final String? servingUnitLabel;
  final int? kcal;
  final double? carbohydrate;
  final double? protein;
  final double? fat;
  final bool isTopResult;

  const AiResult({
    required this.id,
    this.foodId,
    required this.foodName,
    this.confidence,
    this.serving,
    this.servingUnit,
    this.servingUnitLabel,
    this.kcal,
    this.carbohydrate,
    this.protein,
    this.fat,
    required this.isTopResult,
  });

  String get servingDisplay {
    final label = servingUnitLabel ?? '1';
    return switch (servingUnit) {
      'BOWL' => '$label공기',
      'SERVING' => '$label인분',
      'PORTION' => '$label포션',
      'HAND_PORTION' => '한 줌',
      'PIECE' => '$label개',
      'SLICE' => '$label조각',
      'CUP' => '$label컵',
      'DISH' => '$label접시',
      'WHOLE' => '전체',
      'SIDE_DISH_BOWL' => '$label찬기',
      'SLAB' => '$label덩어리',
      'CHUNK' => '$label조각',
      'PACK' => '$label팩',
      _ => serving ?? '1인분',
    };
  }

  int? get confidencePct =>
      confidence != null ? (confidence! * 100).round() : null;

  factory AiResult.fromJson(Map<String, dynamic> json) {
    final score = (json['confidence_score'] as num?)?.toDouble();
    return AiResult(
      id: (json['ai_model_index'] as num?)?.toInt() ?? 0,
      foodId: (json['food_id'] as num?)?.toInt(),
      foodName: json['food_name'] as String? ?? '',
      confidence: score,
      servingUnit: json['serving_unit'] as String?,
      servingUnitLabel: json['serving_unit_label'] as String?,
      kcal: (json['kcal'] as num?)?.toInt() ??
          (json['calories'] as num?)?.toInt(),
      carbohydrate:
          (json['carbohydrate'] as num?)?.toDouble() ??
              (json['carb'] as num?)?.toDouble() ??
              (json['carbs'] as num?)?.toDouble(),
      protein: (json['protein'] as num?)?.toDouble(),
      fat: (json['fat'] as num?)?.toDouble(),
      isTopResult: score != null && score >= 0.9,
    );
  }
}

/// 수동 검색/선택으로 추가하는 음식 모델(직접 입력/DB 검색용).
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

enum MealType {
  breakfast('BREAKFAST'),
  lunch('LUNCH'),
  dinner('DINNER'),
  snack('SNACK');

  final String apiValue;

  const MealType(this.apiValue);
}

class FoodRecordRequest {
  final int? aiLogId;
  final int? foodId;
  final String foodName;
  final DateTime eatenDate;
  final MealType mealType;
  final double? amountG;
  final double calories;
  final double? carbohydrate;
  final double? protein;
  final double? fat;

  const FoodRecordRequest({
    this.aiLogId,
    this.foodId,
    required this.foodName,
    required this.eatenDate,
    required this.mealType,
    this.amountG,
    required this.calories,
    this.carbohydrate,
    this.protein,
    this.fat,
  });

  Map<String, dynamic> toJson() {
    return {
      if (aiLogId != null) 'ai_log_id': aiLogId,
      if (foodId != null) 'food_id': foodId,
      'food_name': foodName,
      'eaten_date': _formatDate(eatenDate),
      'meal_type': mealType.apiValue,
      'amount_g': amountG,
      'calories': calories,
      'carbohydrate': carbohydrate,
      'protein': protein,
      'fat': fat,
    };
  }

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}

class FoodRecord {
  final int recordId;
  final int? foodId;
  final int? aiLogId;
  final String foodName;
  final String eatenDate;
  final String mealType;
  final double? amountG;
  final double calories;
  final double? carbohydrate;
  final double? protein;
  final double? fat;

  const FoodRecord({
    required this.recordId,
    this.foodId,
    this.aiLogId,
    required this.foodName,
    required this.eatenDate,
    required this.mealType,
    this.amountG,
    required this.calories,
    this.carbohydrate,
    this.protein,
    this.fat,
  });

  factory FoodRecord.fromJson(Map<String, dynamic> json) {
    return FoodRecord(
      recordId: (json['record_id'] as num?)?.toInt() ?? 0,
      foodId: (json['food_id'] as num?)?.toInt(),
      aiLogId: (json['ai_log_id'] as num?)?.toInt(),
      foodName: json['food_name'] as String? ?? '',
      eatenDate: json['eaten_date'] as String? ?? '',
      mealType: json['meal_type'] as String? ?? '',
      amountG: (json['amount_g'] as num?)?.toDouble(),
      calories: (json['calories'] as num?)?.toDouble() ?? 0,
      carbohydrate: (json['carbohydrate'] as num?)?.toDouble(),
      protein: (json['protein'] as num?)?.toDouble(),
      fat: (json['fat'] as num?)?.toDouble(),
    );
  }
}

/// 사용자 프로필 정보 모델(프로필 화면에서 보여주는 값들).
class UserInfo {
  final String nickname;
  final double currentWeight;
  final double goalWeight;
  final int dailyTargetKcal;
  final String goal;
  final int? goalDurationWeeks;
  final double height;
  final String activityLevel;
  final String gender;
  final int age;
  final List<String> dietInterests;
  final String email;

  const UserInfo({
    required this.nickname,
    required this.currentWeight,
    required this.goalWeight,
    required this.dailyTargetKcal,
    required this.goal,
    required this.goalDurationWeeks,
    required this.height,
    required this.activityLevel,
    required this.gender,
    required this.age,
    required this.dietInterests,
    required this.email,
  });

  UserInfo copyWith({
    String? nickname,
    double? currentWeight,
    double? goalWeight,
    int? dailyTargetKcal,
    String? goal,
    int? goalDurationWeeks,
    double? height,
    String? activityLevel,
    String? gender,
    int? age,
    List<String>? dietInterests,
    String? email,
  }) {
    return UserInfo(
      nickname: nickname ?? this.nickname,
      currentWeight: currentWeight ?? this.currentWeight,
      goalWeight: goalWeight ?? this.goalWeight,
      dailyTargetKcal: dailyTargetKcal ?? this.dailyTargetKcal,
      goal: goal ?? this.goal,
      goalDurationWeeks: goalDurationWeeks ?? this.goalDurationWeeks,
      height: height ?? this.height,
      activityLevel: activityLevel ?? this.activityLevel,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      dietInterests: dietInterests ?? this.dietInterests,
      email: email ?? this.email,
    );
  }
}
