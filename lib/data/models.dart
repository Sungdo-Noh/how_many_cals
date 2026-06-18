// File description: Shared data model definitions for the app. It converts backend responses into Dart
// objects for profiles, meals, nutrients, weekly days, and home dashboard summaries.

/*
  앱에서 사용하는 "데이터 모델(타입)" 모음입니다.

  - 화면(UI)과 API 응답을 연결할 때 기준이 되는 구조체들입니다.
  - 화면 UI와 API 응답 사이에서 공통으로 사용하는 모델들입니다.
*/

class FoodSourceType {
  static const meal = 'MEAL';
  static const packaged = 'PACKAGED';

  const FoodSourceType._();

  static String normalize(String? value) {
    final normalized = value?.trim().toUpperCase();
    return normalized == packaged ? packaged : meal;
  }

  static bool isPackaged(String? value) => normalize(value) == packaged;

  static String servingBasisLabel(String? value) {
    return isPackaged(value) ? '총 제공량' : '1인분 기준';
  }

  static String quantityUnitLabel(String? value) {
    return isPackaged(value) ? '개' : '인분';
  }

  static String quantityLabel(double value, String? sourceType) {
    final amount = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    return '$amount${quantityUnitLabel(sourceType)}';
  }

  static String kcalLabel(
    num kcal,
    String? sourceType, {
    bool approximate = false,
  }) {
    final rounded = kcal.round();
    if (isPackaged(sourceType)) return '총 $rounded kcal';
    return approximate ? '약 $rounded kcal' : '$rounded kcal';
  }
}

/// 식단(한 끼) 기록 1개를 표현하는 모델.
class MealEntry {
  final int? recordId;
  final String mealType;
  final String foodName;
  final String? imageKey;
  final int kcal;
  final double carb;
  final double protein;
  final double fat;
  final String? sourceType;

  const MealEntry({
    this.recordId,
    required this.mealType,
    required this.foodName,
    this.imageKey,
    required this.kcal,
    this.carb = 0,
    this.protein = 0,
    this.fat = 0,
    this.sourceType,
  });
}

/// 특정 날짜의 요약 데이터(총 칼로리/목표/탄단지/식단 리스트).
class DayData {
  final int kcal;
  final int targetKcal;
  final double carb;
  final double protein;
  final double fat;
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
  final double? weight;
  final DateTime? recordedDate;

  const WeightEntry({
    required this.date,
    required this.weight,
    this.recordedDate,
  });
}

/// 식단 추천 카드에서 사용하는 "추천 식단" 모델.
class MealRecommendation {
  static const _kcalKeys = [
    'servingKcal',
    'serving_kcal',
    'total_kcal',
    'totalKcal',
    'kcal',
    'calories',
    'calorie',
    'calorie_kcal',
    'energy_kcal',
  ];
  static const _carbKeys = [
    'carbohydrate',
    'carbohydrates',
    'carb',
    'carbs',
    'carbohydrate_g',
    'carbohydrates_g',
    'carb_g',
    'carbs_g',
    'total_carbohydrate',
    'totalCarbohydrate',
    'total_carbs',
    'totalCarbs',
  ];
  static const _proteinKeys = [
    'protein',
    'protein_g',
    'total_protein',
    'totalProtein',
  ];
  static const _fatKeys = ['fat', 'fat_g', 'total_fat', 'totalFat'];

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

  MealRecommendation copyWith({
    int? kcal,
    int? carb,
    int? protein,
    int? fat,
  }) {
    return MealRecommendation(
      id: id,
      mealType: mealType,
      emoji: emoji,
      foods: foods,
      kcal: kcal ?? this.kcal,
      carb: carb ?? this.carb,
      protein: protein ?? this.protein,
      fat: fat ?? this.fat,
      color: color,
    );
  }

  bool get hasMacroNutrients => carb > 0 || protein > 0 || fat > 0;

  factory MealRecommendation.fromJson(Map<String, dynamic> json) {
    final mealType = _readString(json, [
      'meal_type',
      'mealType',
      'type',
      'meal',
    ]);
    final normalizedMealType = _normalizeMealType(mealType);
    final foods = _readFoods(json);
    final kcal =
        _readDouble(json, _kcalKeys)?.round() ??
        _sumFoodNumbers(json, _kcalKeys).round();

    return MealRecommendation(
      id:
          _readInt(json, [
            'recommendation_id',
            'recommendationId',
            'id',
            'food_id',
            'foodId',
          ]) ??
          json.hashCode,
      mealType: normalizedMealType,
      emoji: _emojiForMealType(normalizedMealType),
      foods: foods,
      kcal: kcal,
      carb:
          _readDouble(json, _carbKeys)?.round() ??
          _sumFoodNumbers(json, _carbKeys).round(),
      protein:
          _readDouble(json, _proteinKeys)?.round() ??
          _sumFoodNumbers(json, _proteinKeys).round(),
      fat:
          _readDouble(json, _fatKeys)?.round() ??
          _sumFoodNumbers(json, _fatKeys).round(),
      color: _colorForMealType(normalizedMealType),
    );
  }

  static List<String> _readFoods(Map<String, dynamic> json) {
    final foodName = _readString(json, [
      'food_name',
      'foodName',
      'name',
      'menu_name',
      'menuName',
    ]);
    if (foodName != null) return [foodName];

    for (final key in const [
      'foods',
      'food_items',
      'foodItems',
      'items',
      'menus',
      'recommendations',
    ]) {
      final value = json[key];
      if (value is List<dynamic>) {
        final foods = value
            .map((item) {
              if (item is String) return item.trim();
              if (item is Map<String, dynamic>) {
                return _readString(item, [
                  'food_name',
                  'foodName',
                  'name',
                  'menu_name',
                  'menuName',
                ]);
              }
              return null;
            })
            .whereType<String>()
            .where((name) => name.isNotEmpty)
            .toList();
        if (foods.isNotEmpty) return foods;
      }
    }

    return const [];
  }

  static double _sumFoodNumbers(Map<String, dynamic> json, List<String> keys) {
    var total = 0.0;
    for (final key in const [
      'foods',
      'food_items',
      'foodItems',
      'items',
      'menus',
      'recommendations',
    ]) {
      final value = json[key];
      if (value is! List<dynamic>) continue;
      for (final item in value.whereType<Map<String, dynamic>>()) {
        total += _readDouble(item, keys) ?? 0;
      }
    }
    return total;
  }

  static String _normalizeMealType(String? value) {
    return switch (value?.trim().toUpperCase()) {
      'BREAKFAST' => 'BREAKFAST',
      'LUNCH' => 'LUNCH',
      'DINNER' => 'DINNER',
      'SNACK' => 'SNACK',
      _ => value?.trim().isNotEmpty == true ? value!.trim() : 'MEAL',
    };
  }

  static String _emojiForMealType(String mealType) {
    return switch (mealType) {
      'BREAKFAST' => '🍳',
      'LUNCH' => '🍱',
      'DINNER' => '🍽️',
      'SNACK' => '🍎',
      _ => '🥗',
    };
  }

  static int _colorForMealType(String mealType) {
    return switch (mealType) {
      'BREAKFAST' => 0xFFFFB66A,
      'LUNCH' => 0xFF4EAC43,
      'DINNER' => 0xFF5C6BC0,
      'SNACK' => 0xFFF47FB7,
      _ => 0xFF3D7CC9,
    };
  }

  static String? _readString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static int? _readInt(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static double? _readDouble(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final normalized = value.trim().replaceAll(',', '');
        final parsed =
            double.tryParse(normalized) ??
            double.tryParse(
              RegExp(r'-?\d+(?:\.\d+)?').stringMatch(normalized) ?? '',
            );
        if (parsed != null) return parsed;
      }
    }
    return null;
  }
}

/// AI가 분석한 음식 후보 1개(이름/신뢰도/서빙/칼로리 등).
class AiResult {
  final int id;
  final int? foodId;
  final String foodName;
  final String? recognizedName;
  final String? matchedFoodName;
  final double? confidence;
  final String? serving;
  final String? servingUnit;
  final String? servingUnitLabel;
  final int? kcal;
  final double? carbohydrate;
  final double? protein;
  final double? fat;
  final String? dataSource;
  final String? sourceType;
  final String? imageKey;
  final bool isTopResult;

  const AiResult({
    required this.id,
    this.foodId,
    required this.foodName,
    this.recognizedName,
    this.matchedFoodName,
    this.confidence,
    this.serving,
    this.servingUnit,
    this.servingUnitLabel,
    this.kcal,
    this.carbohydrate,
    this.protein,
    this.fat,
    this.dataSource,
    this.sourceType,
    this.imageKey,
    required this.isTopResult,
  });

  String get servingDisplay {
    if (servingUnitLabel != null && servingUnitLabel!.trim().isNotEmpty) {
      return servingUnitLabel!;
    }

    const label = '1';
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
    final score =
        (json['confidence_score'] as num?)?.toDouble() ??
        (json['confidence'] as num?)?.toDouble();
    final recognizedName = _readString(json, [
      'recognized_name',
      'recognizedName',
      'recognizd_name',
    ]);
    final matchedFoodName = _readString(json, [
      'matched_food_name',
      'matchedFoodName',
    ]);
    final displayName =
        recognizedName ??
        matchedFoodName ??
        _readString(json, ['food_name', 'foodName', 'name']) ??
        '';
    return AiResult(
      id:
          (json['ai_model_index'] as num?)?.toInt() ??
          (json['food_id'] as num?)?.toInt() ??
          (json['foodId'] as num?)?.toInt() ??
          (json['id'] as num?)?.toInt() ??
          0,
      foodId:
          (json['food_id'] as num?)?.toInt() ??
          (json['foodId'] as num?)?.toInt(),
      foodName: displayName,
      recognizedName: recognizedName,
      matchedFoodName: matchedFoodName,
      confidence: score,
      serving: json['serving'] as String?,
      servingUnit:
          json['serving_unit'] as String? ?? json['servingUnit'] as String?,
      servingUnitLabel:
          json['serving_unit_label'] as String? ??
          json['servingUnitLabel'] as String?,
      kcal:
          _readDouble(json, ['servingKcal', 'serving_kcal'])?.round() ??
          _readDouble(json, ['kcal', 'calories', 'calorie'])?.round(),
      carbohydrate: _readDouble(json, ['carbohydrate', 'carb', 'carbs']),
      protein: _readDouble(json, ['protein']),
      fat: _readDouble(json, ['fat']),
      dataSource: _readString(json, ['data_source', 'dataSource']),
      sourceType: _readString(json, ['source_type', 'sourceType']),
      imageKey: _readString(json, ['image_key', 'imageKey']),
      isTopResult: score != null && score >= 0.9,
    );
  }

  static double? _readDouble(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static String? _readString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}

/// 수동 검색/선택으로 추가하는 음식 모델.
class ManualFood {
  final int id;
  final int? foodId;
  final String name;
  final int kcal;
  final int carb;
  final int protein;
  final int fat;
  final String unit;
  final String? dataSource;
  final String? sourceType;

  const ManualFood({
    required this.id,
    this.foodId,
    required this.name,
    required this.kcal,
    required this.carb,
    required this.protein,
    required this.fat,
    required this.unit,
    this.dataSource,
    this.sourceType,
  });

  factory ManualFood.fromJson(Map<String, dynamic> json) {
    final foodId = _readInt(json, ['food_id', 'foodId', 'id']);
    return ManualFood(
      id: foodId ?? json.hashCode,
      foodId: foodId,
      name:
          _readString(json, [
            'matched_food_name',
            'matchedFoodName',
            'recognized_name',
            'recognizedName',
            'food_name',
            'foodName',
            'name',
            'menuName',
          ]) ??
          '',
      kcal:
          _readDouble(json, [
            'serving_kcal',
            'servingKcal',
            'kcal',
            'calories',
            'calorie',
            'energy',
          ])?.round() ??
          0,
      carb: _readDouble(json, ['carbohydrate', 'carb', 'carbs'])?.round() ?? 0,
      protein: _readDouble(json, ['protein'])?.round() ?? 0,
      fat: _readDouble(json, ['fat'])?.round() ?? 0,
      dataSource: _readString(json, ['data_source', 'dataSource']),
      sourceType: _readString(json, ['source_type', 'sourceType']),
      unit:
          _readString(json, [
            'serving_unit_label',
            'servingUnitLabel',
            'unit',
            'serving',
          ]) ??
          '1인분',
    );
  }

  static String? _readString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static int? _readInt(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static double? _readDouble(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }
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
  final String? imageKey;
  final int? foodId;
  final String foodName;
  final DateTime eatenDate;
  final MealType mealType;
  final double calories;
  final double? carbohydrate;
  final double? protein;
  final double? fat;
  final String? sourceType;

  const FoodRecordRequest({
    this.aiLogId,
    this.imageKey,
    this.foodId,
    required this.foodName,
    required this.eatenDate,
    required this.mealType,
    required this.calories,
    this.carbohydrate,
    this.protein,
    this.fat,
    this.sourceType,
  });

  Map<String, dynamic> toJson() {
    final caloriesValue = _jsonNumber(calories);
    final carbohydrateValue = carbohydrate?._jsonNumberOrNull();
    final proteinValue = protein?._jsonNumberOrNull();
    final fatValue = fat?._jsonNumberOrNull();

    final json = <String, dynamic>{
      if (aiLogId != null) ...{'ai_log_id': aiLogId, 'aiLogId': aiLogId},
      if (imageKey != null) ...{'image_key': imageKey, 'imageKey': imageKey},
      if (foodId != null) ...{'food_id': foodId, 'foodId': foodId},
      'food_name': foodName,
      'foodName': foodName,
      'eaten_date': _formatDate(eatenDate),
      'eatenDate': _formatDate(eatenDate),
      'meal_type': mealType.apiValue,
      'mealType': mealType.apiValue,
      'calories': caloriesValue,
      'kcal': caloriesValue,
      'serving_kcal': caloriesValue,
      'servingKcal': caloriesValue,
      if (sourceType != null) ...{
        'source_type': FoodSourceType.normalize(sourceType),
        'sourceType': FoodSourceType.normalize(sourceType),
      },
      if (carbohydrateValue != null) ...{
        'carbohydrate': carbohydrateValue,
        'carb': carbohydrateValue,
      },
    };
    if (proteinValue != null) json['protein'] = proteinValue;
    if (fatValue != null) json['fat'] = fatValue;
    return json;
  }

  num _jsonNumber(double value) {
    return value == value.roundToDouble() ? value.toInt() : value;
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
  final String? imageKey;
  final String foodName;
  final String eatenDate;
  final String mealType;
  final double calories;
  final double? carbohydrate;
  final double? protein;
  final double? fat;
  final String? sourceType;

  const FoodRecord({
    required this.recordId,
    this.foodId,
    this.aiLogId,
    this.imageKey,
    required this.foodName,
    required this.eatenDate,
    required this.mealType,
    required this.calories,
    this.carbohydrate,
    this.protein,
    this.fat,
    this.sourceType,
  });

  factory FoodRecord.fromJson(Map<String, dynamic> json) {
    return FoodRecord(
      recordId:
          (json['record_id'] as num?)?.toInt() ??
          (json['recordId'] as num?)?.toInt() ??
          0,
      foodId:
          (json['food_id'] as num?)?.toInt() ??
          (json['foodId'] as num?)?.toInt(),
      aiLogId:
          (json['ai_log_id'] as num?)?.toInt() ??
          (json['aiLogId'] as num?)?.toInt(),
      imageKey: _readString(json, ['image_key', 'imageKey']),
      foodName:
          _readString(json, [
            'recognized_name',
            'recognizedName',
            'matched_food_name',
            'matchedFoodName',
            'food_name',
            'foodName',
          ]) ??
          '',
      eatenDate:
          json['eaten_date'] as String? ?? json['eatenDate'] as String? ?? '',
      mealType:
          json['meal_type'] as String? ?? json['mealType'] as String? ?? '',
      calories:
          _readDouble(json, [
            'calories',
            'kcal',
            'calorie',
            'servingKcal',
            'serving_kcal',
          ]) ??
          0,
      carbohydrate: _readDouble(json, ['carbohydrate', 'carb', 'carbs']),
      protein: _readDouble(json, ['protein']),
      fat: _readDouble(json, ['fat']),
      sourceType: _readString(json, ['source_type', 'sourceType']),
    );
  }

  static double? _readDouble(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static String? _readString(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}

class DietLogStats {
  final int recordDays;
  final int goalAchievedDays;
  final int currentStreakDays;
  final int maxStreakDays;

  const DietLogStats({
    required this.recordDays,
    required this.goalAchievedDays,
    required this.currentStreakDays,
    required this.maxStreakDays,
  });

  const DietLogStats.empty()
    : recordDays = 0,
      goalAchievedDays = 0,
      currentStreakDays = 0,
      maxStreakDays = 0;

  factory DietLogStats.fromJson(Map<String, dynamic> json) {
    return DietLogStats(
      recordDays: _readInt(json, ['record_days', 'recordDays']) ?? 0,
      goalAchievedDays:
          _readInt(json, ['goal_achieved_days', 'goalAchievedDays']) ?? 0,
      currentStreakDays:
          _readInt(json, [
            'current_goal_streak_days',
            'currentGoalStreakDays',
            'current_streak_days',
            'currentStreakDays',
            'goal_streak_days',
            'goalStreakDays',
          ]) ??
          0,
      maxStreakDays:
          _readInt(json, [
            'max_goal_streak_days',
            'maxGoalStreakDays',
            'max_streak_days',
            'maxStreakDays',
            'longest_goal_streak_days',
            'longestGoalStreakDays',
          ]) ??
          0,
    );
  }

  static int? _readInt(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }
}

extension _NullableJsonNumber on double {
  num _jsonNumberOrNull() {
    return this == roundToDouble() ? toInt() : this;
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
  final int totalRecordDays;
  final int totalGoalAchievedDays;
  final int? currentGoalStreakDays;
  final int? maxGoalStreakDays;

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
    this.totalRecordDays = 0,
    this.totalGoalAchievedDays = 0,
    this.currentGoalStreakDays,
    this.maxGoalStreakDays,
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
    int? totalRecordDays,
    int? totalGoalAchievedDays,
    int? currentGoalStreakDays,
    int? maxGoalStreakDays,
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
      totalRecordDays: totalRecordDays ?? this.totalRecordDays,
      totalGoalAchievedDays:
          totalGoalAchievedDays ?? this.totalGoalAchievedDays,
      currentGoalStreakDays:
          currentGoalStreakDays ?? this.currentGoalStreakDays,
      maxGoalStreakDays: maxGoalStreakDays ?? this.maxGoalStreakDays,
    );
  }
}
