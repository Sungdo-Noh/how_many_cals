import 'mock_data.dart';
import 'models.dart';

class HomeDashboardData {
  final List<WeekDay> weekDays;
  final Map<int, DayData> dayData;
  final int macroTargetCarb;
  final int macroTargetProtein;
  final int macroTargetFat;

  const HomeDashboardData({
    required this.weekDays,
    required this.dayData,
    required this.macroTargetCarb,
    required this.macroTargetProtein,
    required this.macroTargetFat,
  });

  factory HomeDashboardData.empty([DateTime? date]) {
    final selectedDate = date ?? DateTime.now();
    return HomeDashboardData(
      weekDays: UserDataService.buildWeekDays(selectedDate),
      dayData: UserDataService.buildEmptyDayData(selectedDate),
      macroTargetCarb: 0,
      macroTargetProtein: 0,
      macroTargetFat: 0,
    );
  }
}

class WeightSummary {
  final double currentWeight;
  final double goalWeight;
  final double startWeight;

  const WeightSummary({
    required this.currentWeight,
    required this.goalWeight,
    required this.startWeight,
  });

  double get progress {
    final total = (goalWeight - startWeight).abs();
    if (total == 0) return 0;
    final moved = (currentWeight - startWeight).abs();
    return (moved / total).clamp(0.0, 1.0);
  }

  double get remainingToGoal => (goalWeight - currentWeight).abs();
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
      ),
      dailyWeights: [],
      monthlyWeights: [],
    );
  }
}

class UserDataService {
  static Future<HomeDashboardData> fetchHomeDashboard(DateTime date) async {
    return MockData.homeDashboard(date);
  }

  static Future<WeightDashboardData> fetchWeightDashboard() async {
    return MockData.weightDashboard;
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
}
