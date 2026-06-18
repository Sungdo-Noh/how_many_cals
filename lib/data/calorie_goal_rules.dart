// File description: Business rules for calculating recommended calorie goals. It estimates daily targets
// from user body information, activity level, and diet objective.

class CalorieGoalRange {
  final double minRatio;
  final double maxRatio;

  const CalorieGoalRange({required this.minRatio, required this.maxRatio});

  bool contains(double ratio) => ratio >= minRatio && ratio <= maxRatio;
}

enum CalorieGoalStatus { danger, low, achieved, over }

class CalorieGoalRules {
  static CalorieGoalRange rangeFor(String goalType) {
    return switch (goalType.trim().toUpperCase()) {
      'DIET' => const CalorieGoalRange(minRatio: 0.85, maxRatio: 1.05),
      'MAINTAIN' => const CalorieGoalRange(minRatio: 0.90, maxRatio: 1.10),
      'BULK' => const CalorieGoalRange(minRatio: 0.95, maxRatio: 1.15),
      'HABIT' => const CalorieGoalRange(minRatio: 0.80, maxRatio: 1.20),
      _ => const CalorieGoalRange(minRatio: 0.90, maxRatio: 1.10),
    };
  }

  static bool isAchieved({
    required int kcal,
    required int targetKcal,
    required String goalType,
  }) {
    if (kcal <= 0 || targetKcal <= 0) return false;
    return statusFor(kcal: kcal, targetKcal: targetKcal, goalType: goalType) ==
        CalorieGoalStatus.achieved;
  }

  static CalorieGoalStatus statusFor({
    required int kcal,
    required int targetKcal,
    required String goalType,
  }) {
    if (kcal <= 0 || targetKcal <= 0) return CalorieGoalStatus.danger;
    return statusForRatio(kcal / targetKcal, goalType);
  }

  static CalorieGoalStatus statusForRatio(double ratio, String goalType) {
    if (ratio < 0.70) return CalorieGoalStatus.danger;

    final range = rangeFor(goalType);
    if (range.contains(ratio)) return CalorieGoalStatus.achieved;
    if (ratio < range.minRatio) return CalorieGoalStatus.low;
    return CalorieGoalStatus.over;
  }
}
