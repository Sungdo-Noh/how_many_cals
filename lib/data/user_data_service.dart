// File description: Service layer for user profile and goal data. It loads and updates personal information
// used by onboarding, profile, calorie goal, and dashboard screens.

import 'package:flutter/foundation.dart';

import 'auth_service.dart';
import 'calorie_goal_rules.dart';
import 'food_service.dart';
import 'models.dart';
import 'weight_service.dart';

class HomeDashboardData {
  final List<WeekDay> weekDays;
  final Map<int, DayData> dayData;
  final int macroTargetCarb;
  final int macroTargetProtein;
  final int macroTargetFat;
  final int totalRecordDays;
  final int totalGoalAchievedDays;
  final int? currentGoalStreakDays;
  final int? maxGoalStreakDays;
  final String goalType;

  const HomeDashboardData({
    required this.weekDays,
    required this.dayData,
    required this.macroTargetCarb,
    required this.macroTargetProtein,
    required this.macroTargetFat,
    this.totalRecordDays = 0,
    this.totalGoalAchievedDays = 0,
    this.currentGoalStreakDays,
    this.maxGoalStreakDays,
    this.goalType = 'HABIT',
  });

  factory HomeDashboardData.empty([DateTime? date]) {
    final selectedDate = date ?? DateTime.now();
    return HomeDashboardData(
      weekDays: UserDataService.buildWeekDays(selectedDate),
      dayData: UserDataService.buildEmptyDayData(selectedDate),
      macroTargetCarb: 0,
      macroTargetProtein: 0,
      macroTargetFat: 0,
      totalRecordDays: 0,
      totalGoalAchievedDays: 0,
      currentGoalStreakDays: null,
      maxGoalStreakDays: null,
      goalType: 'HABIT',
    );
  }

  int displayCurrentGoalStreak({required DateTime today}) {
    if (!_isTodayGoalAchieved(today: today)) return 0;

    final localStreak = localCurrentGoalStreak(today: today);
    final serverStreak = currentGoalStreakDays ?? 0;
    return localStreak > serverStreak ? localStreak : serverStreak;
  }

  int displayTotalGoalAchievedDays() {
    final localDays = localGoalAchievedDays();
    return localDays > totalGoalAchievedDays
        ? localDays
        : totalGoalAchievedDays;
  }

  int displayMaxGoalStreakDays() {
    final localStreak = localMaxGoalStreakDays();
    final serverStreak = maxGoalStreakDays ?? 0;
    return localStreak > serverStreak ? localStreak : serverStreak;
  }

  int localGoalAchievedDays() {
    var days = 0;
    for (final day in weekDays) {
      final data = dayData[day.date];
      if (CalorieGoalRules.isAchieved(
        kcal: data?.kcal ?? 0,
        targetKcal: data?.targetKcal ?? 0,
        goalType: goalType,
      )) {
        days++;
      }
    }
    return days;
  }

  int localCurrentGoalStreak({required DateTime today}) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final todayIndex = weekDays.indexWhere((day) {
      final date = day.dateTime;
      if (date == null) return day.isToday;
      return _isSameDate(date, normalizedToday);
    });
    if (todayIndex == -1) return 0;

    var streak = 0;
    for (var index = todayIndex; index >= 0; index--) {
      final day = weekDays[index];
      final data = dayData[day.date];
      if (!CalorieGoalRules.isAchieved(
        kcal: data?.kcal ?? 0,
        targetKcal: data?.targetKcal ?? 0,
        goalType: goalType,
      )) {
        break;
      }
      streak++;
    }

    return streak;
  }

  bool _isTodayGoalAchieved({required DateTime today}) {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    WeekDay? todayDay;
    for (final day in weekDays) {
      final date = day.dateTime;
      final isToday = date == null
          ? day.isToday
          : _isSameDate(date, normalizedToday);
      if (isToday) {
        todayDay = day;
        break;
      }
    }
    if (todayDay == null) return false;

    final data = dayData[todayDay.date];
    return CalorieGoalRules.isAchieved(
      kcal: data?.kcal ?? 0,
      targetKcal: data?.targetKcal ?? 0,
      goalType: goalType,
    );
  }

  int localMaxGoalStreakDays() {
    var maxStreak = 0;
    var currentStreak = 0;

    for (final day in weekDays) {
      final data = dayData[day.date];
      if (CalorieGoalRules.isAchieved(
        kcal: data?.kcal ?? 0,
        targetKcal: data?.targetKcal ?? 0,
        goalType: goalType,
      )) {
        currentStreak++;
        if (currentStreak > maxStreak) maxStreak = currentStreak;
      } else {
        currentStreak = 0;
      }
    }

    return maxStreak;
  }

  static bool _isSameDate(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }
}

class WeightSummary {
  final double currentWeight;
  final double goalWeight;
  final double startWeight;
  final double heightCm;

  const WeightSummary({
    required this.currentWeight,
    required this.goalWeight,
    required this.startWeight,
    required this.heightCm,
  });

  double get progress {
    if (currentWeight <= 0 || goalWeight <= 0) return 0;
    final total = (goalWeight - startWeight).abs();
    if (total == 0) return 0;
    final moved = (currentWeight - startWeight).abs();
    return (moved / total).clamp(0.0, 1.0);
  }

  double get remainingToGoal {
    if (currentWeight <= 0 || goalWeight <= 0) return 0;
    return (goalWeight - currentWeight).abs();
  }

  double? get bmi {
    if (currentWeight <= 0 || heightCm <= 0) return null;
    final heightM = heightCm / 100;
    if (heightM <= 0) return null;
    return currentWeight / (heightM * heightM);
  }
}

class WeightDashboardData {
  final WeightSummary summary;
  final List<WeightEntry> dailyWeights;
  final List<WeightEntry> monthlyWeights;

  const WeightDashboardData({
    required this.summary,
    required this.dailyWeights,
    required this.monthlyWeights,
  });

  factory WeightDashboardData.fallback() {
    return const WeightDashboardData(
      summary: WeightSummary(
        currentWeight: 0,
        goalWeight: 0,
        startWeight: 0,
        heightCm: 0,
      ),
      dailyWeights: [],
      monthlyWeights: [],
    );
  }
}

class UserDataService {
  static Future<HomeDashboardData> fetchHomeDashboard(DateTime date) async {
    try {
      final weekDays = buildWeekDays(date);
      final dayData = buildEmptyDayData(date);
      final profile = await AuthService.fetchProfile();
      final dietLogStats = await FoodService.fetchDietLogStats();
      final targetKcal = _resolveTargetKcal(profile);
      final goalType = _goalApiValue(profile?.goal ?? '');

      final monthly = await FoodService.fetchMonthlyCalories(
        year: date.year,
        month: date.month,
      );
      final dailyCalories =
          monthly?['daily_calories'] as Map<String, dynamic>? ??
          <String, dynamic>{};

      for (final day in weekDays) {
        final dayDate = day.dateTime;
        if (dayDate == null) continue;
        final kcal =
            _readDouble(dailyCalories, [_formatDate(dayDate)])?.round() ?? 0;
        dayData[day.date] = DayData(
          kcal: kcal,
          targetKcal: targetKcal,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: const [],
        );
      }

      await _hydrateWeekDailyRecords(
        weekDays: weekDays,
        dayData: dayData,
        targetKcal: targetKcal,
        today: DateTime.now(),
      );

      return HomeDashboardData(
        weekDays: weekDays,
        dayData: dayData,
        macroTargetCarb: targetKcal == 0 ? 0 : (targetKcal * 0.5 / 4).round(),
        macroTargetProtein: targetKcal == 0
            ? 0
            : (targetKcal * 0.2 / 4).round(),
        macroTargetFat: targetKcal == 0 ? 0 : (targetKcal * 0.3 / 9).round(),
        totalRecordDays:
            dietLogStats?.recordDays ?? profile?.totalRecordDays ?? 0,
        totalGoalAchievedDays:
            dietLogStats?.goalAchievedDays ??
            profile?.totalGoalAchievedDays ??
            0,
        currentGoalStreakDays:
            dietLogStats?.currentStreakDays ?? profile?.currentGoalStreakDays,
        maxGoalStreakDays:
            dietLogStats?.maxStreakDays ?? profile?.maxGoalStreakDays,
        goalType: goalType,
      );
    } catch (error) {
      debugPrint('[UserDataService] fetchHomeDashboard error=$error');
      return HomeDashboardData.empty(date);
    }
  }

  static Future<WeightDashboardData> fetchWeightDashboard() async {
    try {
      final summary = await WeightService.fetchSummary();
      final fetchedDaily = await WeightService.fetchDailyRecords();
      final profile = await AuthService.fetchProfile();
      final current =
          summary?.currentWeight ??
          (fetchedDaily.isNotEmpty ? fetchedDaily.last.weight ?? 0.0 : 0.0);
      final goal = summary?.targetWeight ?? 0.0;
      final daily = _buildSevenDayWeightEntries(
        dailyRecords: fetchedDaily,
        currentWeight: current,
      );

      return WeightDashboardData(
        summary: WeightSummary(
          currentWeight: current,
          goalWeight: goal,
          startWeight: daily.isNotEmpty
              ? daily.first.weight ?? current
              : current,
          heightCm: profile?.height ?? 0,
        ),
        dailyWeights: daily,
        monthlyWeights: const [],
      );
    } catch (error) {
      debugPrint('[UserDataService] fetchWeightDashboard error=$error');
      return WeightDashboardData.fallback();
    }
  }

  static Future<List<WeightEntry>> fetchMonthlyWeightChart({
    List<WeightEntry> fallbackRecords = const [],
    double currentWeight = 0,
  }) async {
    try {
      final fetchStartMonth = _resolveMonthlyFetchStartMonth(fallbackRecords);
      final monthly = await _fetchSevenMonthRecords(fetchStartMonth);
      return _buildSevenMonthWeightEntries(
        monthly.isNotEmpty ? monthly : fallbackRecords,
        fallbackWeight: currentWeight,
      );
    } catch (error) {
      debugPrint('[UserDataService] fetchMonthlyWeightChart error=$error');
      return _buildSevenMonthWeightEntries(
        fallbackRecords,
        fallbackWeight: currentWeight,
      );
    }
  }

  static Future<List<WeightEntry>> _fetchSevenMonthRecords(
    DateTime firstMonth,
  ) async {
    final result = <WeightEntry>[];

    for (var index = 0; index < 7; index += 1) {
      final month = _addMonths(firstMonth, index);
      final records = await WeightService.fetchMonthlyRecords(
        year: month.year,
        month: month.month,
      );
      result.addAll(records);
    }

    return result;
  }

  static DateTime _resolveMonthlyFetchStartMonth(
    List<WeightEntry> fallbackRecords,
  ) {
    final now = DateTime.now();
    final recentWindowStart = DateTime(now.year, now.month - 6);
    final datedRecords =
        fallbackRecords.where((entry) => entry.recordedDate != null).toList()
          ..sort((a, b) => a.recordedDate!.compareTo(b.recordedDate!));

    if (datedRecords.isNotEmpty) {
      final firstDate = datedRecords.first.recordedDate!;
      final firstFallbackMonth = DateTime(firstDate.year, firstDate.month);
      return firstFallbackMonth.isBefore(recentWindowStart)
          ? firstFallbackMonth
          : recentWindowStart;
    }

    return recentWindowStart;
  }

  static List<WeightEntry> _buildSevenDayWeightEntries({
    required List<WeightEntry> dailyRecords,
    required double currentWeight,
  }) {
    final today = _dateOnly(DateTime.now());
    final start = today.subtract(const Duration(days: 6));
    final knownByDate = <String, double>{};

    for (final entry in dailyRecords) {
      final date = entry.recordedDate;
      if (date == null) continue;
      final weight = entry.weight;
      if (weight == null) continue;
      final day = _dateOnly(date);
      if (day.isAfter(today)) continue;
      knownByDate[_formatDate(day)] = weight;
    }

    if (knownByDate.isEmpty && currentWeight <= 0) {
      return const [];
    }

    final sortedDates = knownByDate.keys.map(DateTime.parse).toList()..sort();
    double? carriedWeight;
    for (final date in sortedDates) {
      if (date.isBefore(start) || _isSameDate(date, start)) {
        carriedWeight = knownByDate[_formatDate(date)];
      } else {
        break;
      }
    }

    carriedWeight ??= sortedDates.isNotEmpty
        ? knownByDate[_formatDate(sortedDates.first)]
        : currentWeight;
    if (carriedWeight == null || carriedWeight <= 0) {
      return const [];
    }

    return List.generate(7, (index) {
      final date = start.add(Duration(days: index));
      carriedWeight = knownByDate[_formatDate(date)] ?? carriedWeight;
      return WeightEntry(
        date: _formatChartDate(date),
        weight: carriedWeight!,
        recordedDate: date,
      );
    });
  }

  static List<WeightEntry> _buildSevenMonthWeightEntries(
    List<WeightEntry> records, {
    double fallbackWeight = 0,
  }) {
    final datedRecords =
        records
            .where(
              (entry) => entry.recordedDate != null && entry.weight != null,
            )
            .toList()
          ..sort((a, b) => a.recordedDate!.compareTo(b.recordedDate!));

    if (datedRecords.isEmpty) {
      if (fallbackWeight <= 0) return const [];
      final currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
      return _buildSevenMonthAxis(
        firstMonth: currentMonth,
        latestByMonth: {
          _formatMonthKey(currentMonth): WeightEntry(
            date: '${currentMonth.month}월',
            weight: fallbackWeight,
            recordedDate: currentMonth,
          ),
        },
      );
    }

    final firstDate = datedRecords.first.recordedDate!;
    final firstMonth = DateTime(firstDate.year, firstDate.month);
    final latestByMonth = <String, WeightEntry>{};

    for (final entry in datedRecords) {
      final date = entry.recordedDate;
      if (date == null) continue;
      final month = DateTime(date.year, date.month);
      if (month.isBefore(firstMonth)) continue;
      if (month.isAfter(_addMonths(firstMonth, 6))) continue;
      latestByMonth[_formatMonthKey(month)] = entry;
    }

    return _buildSevenMonthAxis(
      firstMonth: firstMonth,
      latestByMonth: latestByMonth,
    );
  }

  static List<WeightEntry> _buildSevenMonthAxis({
    required DateTime firstMonth,
    required Map<String, WeightEntry> latestByMonth,
  }) {
    return List.generate(7, (index) {
      final month = _addMonths(firstMonth, index);
      final entry = latestByMonth[_formatMonthKey(month)];
      return WeightEntry(
        date: '${month.month}월',
        weight: entry?.weight,
        recordedDate: month,
      );
    });
  }

  static DateTime _dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  static DateTime _addMonths(DateTime date, int months) {
    return DateTime(date.year, date.month + months);
  }

  static String _formatMonthKey(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
  }

  static bool _isSameDate(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  static List<WeekDay> buildWeekDays(DateTime selectedDate) {
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );
    final today = DateTime.now();
    const labels = ['월', '화', '수', '목', '금', '토', '일'];

    return List.generate(7, (index) {
      final date = monday.add(Duration(days: index));
      return WeekDay(
        dayLabel: labels[date.weekday - 1],
        date: date.day,
        dateTime: date,
        isToday:
            date.year == today.year &&
            date.month == today.month &&
            date.day == today.day,
      );
    });
  }

  static Map<int, DayData> buildEmptyDayData(DateTime selectedDate) {
    final monday = selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );
    final result = <int, DayData>{};

    for (var index = 0; index < 7; index += 1) {
      final date = monday.add(Duration(days: index));
      result[date.day] = const DayData(
        kcal: 0,
        targetKcal: 0,
        carb: 0,
        protein: 0,
        fat: 0,
        meals: [],
      );
    }

    return result;
  }

  static Future<void> _hydrateWeekDailyRecords({
    required List<WeekDay> weekDays,
    required Map<int, DayData> dayData,
    required int targetKcal,
    required DateTime today,
  }) async {
    final normalizedToday = DateTime(today.year, today.month, today.day);
    final fetchableDays = weekDays.where((day) {
      final date = day.dateTime;
      if (date == null) return false;
      final normalizedDate = DateTime(date.year, date.month, date.day);
      return !normalizedDate.isAfter(normalizedToday);
    }).toList();

    final dailyRecords = await Future.wait(
      fetchableDays.map((day) async {
        final date = day.dateTime;
        if (date == null) return null;
        final daily = await FoodService.fetchDailyRecords(date);
        return daily == null ? null : MapEntry(day.date, daily);
      }),
    );

    for (final entry
        in dailyRecords.whereType<MapEntry<int, Map<String, dynamic>>>()) {
      dayData[entry.key] = _parseDayData(entry.value, targetKcal: targetKcal);
    }
  }

  static DayData _parseDayData(
    Map<String, dynamic> item, {
    int targetKcal = 0,
  }) {
    final mealRecords = <Map<String, dynamic>>[];
    final mealsSource = item['meals'];
    if (mealsSource is Map<String, dynamic>) {
      for (final entry in mealsSource.entries) {
        final records = entry.value;
        if (records is List) {
          mealRecords.addAll(
            records.whereType<Map<String, dynamic>>().map(
              (record) => {
                if (record['meal_type'] == null && record['mealType'] == null)
                  'meal_type': entry.key,
                ...record,
              },
            ),
          );
        }
      }
    } else {
      mealRecords.addAll(
        _readList(item, [
          'meals',
          'mealRecords',
          'foodRecords',
        ]).whereType<Map<String, dynamic>>(),
      );
    }

    final meals = mealRecords
        .map(_parseMealEntry)
        .whereType<MealEntry>()
        .toList();
    final carb = meals.fold<double>(0, (sum, meal) => sum + meal.carb);
    final protein = meals.fold<double>(0, (sum, meal) => sum + meal.protein);
    final fat = meals.fold<double>(0, (sum, meal) => sum + meal.fat);

    return DayData(
      kcal:
          _readInt(item, [
            'kcal',
            'totalKcal',
            'total_kcal',
            'totalCalories',
            'total_calories',
            'calories',
            'calorie',
          ]) ??
          0,
      targetKcal:
          _readInt(item, [
            'targetKcal',
            'target_kcal',
            'dailyTargetKcal',
            'daily_target_kcal',
            'dailyCalories',
            'daily_calories',
            'targetCalories',
            'target_calories',
          ]) ??
          targetKcal,
      carb: _readDouble(item, ['carb', 'carbs', 'carbohydrate']) ?? carb,
      protein: _readDouble(item, ['protein']) ?? protein,
      fat: _readDouble(item, ['fat']) ?? fat,
      meals: meals,
    );
  }

  static MealEntry? _parseMealEntry(Map<String, dynamic> item) {
    final name = _readString(item, [
      'recognizedName',
      'recognized_name',
      'matchedFoodName',
      'matched_food_name',
      'foodName',
      'food_name',
      'name',
      'menuName',
    ]);
    if (name == null || name.isEmpty) return null;

    return MealEntry(
      recordId: _readInt(item, ['record_id', 'recordId']),
      mealType: _mealTypeLabel(
        _readString(item, ['mealType', 'meal_type', 'type']) ?? 'SNACK',
      ),
      foodName: name,
      imageKey: _readString(item, ['image_key', 'imageKey']),
      kcal:
          _readDouble(item, [
            'kcal',
            'calories',
            'calorie',
            'servingKcal',
            'serving_kcal',
          ])?.round() ??
          0,
      carb: _readDouble(item, ['carb', 'carbs', 'carbohydrate']) ?? 0,
      protein: _readDouble(item, ['protein']) ?? 0,
      fat: _readDouble(item, ['fat']) ?? 0,
      sourceType: _readString(item, ['source_type', 'sourceType']),
    );
  }

  static List<dynamic> _readList(dynamic source, List<String> keys) {
    if (source is! Map<String, dynamic>) return const [];
    for (final key in keys) {
      final value = source[key];
      if (value is List) return value;
    }
    return const [];
  }

  static String? _readString(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
    }
    return null;
  }

  static int? _readInt(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static int _resolveTargetKcal(UserInfo? profile) {
    if (profile == null) return 0;
    if (profile.dailyTargetKcal > 0) return profile.dailyTargetKcal;

    final weight = profile.currentWeight;
    final height = profile.height;
    final age = profile.age;
    if (weight <= 0 || height <= 0 || age <= 0) return 0;

    final isFemale =
        profile.gender.toUpperCase() == 'FEMALE' ||
        profile.gender.contains('여');
    final bmr = 10 * weight + 6.25 * height - 5 * age + (isFemale ? -161 : 5);
    final tdee = bmr * _activityMultiplier(profile.activityLevel);
    final adjusted = switch (_goalApiValue(profile.goal)) {
      'DIET' => tdee - 400,
      'BULK' => tdee + 300,
      _ => tdee,
    };

    return adjusted.clamp(1200, 5000).round();
  }

  static double _activityMultiplier(String raw) {
    final normalized = raw.trim().toUpperCase();
    return switch (normalized) {
      'MIN' => 1.2,
      'LOW' => 1.375,
      'MEDIUM' => 1.55,
      'HIGH' => 1.725,
      'MAX' => 1.9,
      _ when raw.contains('거의') => 1.2,
      _ when raw.contains('가벼') => 1.375,
      _ when raw.contains('보통') => 1.55,
      _ when raw.contains('많') => 1.725,
      _ when raw.contains('매우') => 1.9,
      _ => 1.55,
    };
  }

  static String _goalApiValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    return switch (normalized) {
      'DIET' => 'DIET',
      'MAINTAIN' => 'MAINTAIN',
      'BULK' => 'BULK',
      'HABIT' => 'HABIT',
      _ when raw.contains('감량') => 'DIET',
      _ when raw.contains('유지') => 'MAINTAIN',
      _ when raw.contains('증량') => 'BULK',
      _ => 'HABIT',
    };
  }

  static double? _readDouble(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static String _formatChartDate(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}.'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static String _mealTypeLabel(String raw) {
    return switch (raw.toUpperCase()) {
      'BREAKFAST' => '아침',
      'LUNCH' => '점심',
      'DINNER' => '저녁',
      'SNACK' => '간식',
      _ => raw,
    };
  }
}
