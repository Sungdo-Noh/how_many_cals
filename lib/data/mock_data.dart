import 'models.dart';
import 'user_data_service.dart';

abstract final class MockData {
  static const UserInfo initialUserInfo = UserInfo(
    nickname: '김민서',
    currentWeight: 65.9,
    goalWeight: 64.5,
    dailyTargetKcal: 2050,
    goal: '촬영 전까지 체지방 1.5kg 감량',
    goalDurationWeeks: 8,
    height: 168,
    activityLevel: '보통 활동',
    gender: '여성',
    age: 24,
    dietInterests: ['고단백 식단', '간편 도시락', '저당 간식'],
    email: 'minseo.kim@example.com',
  );

  static const List<MealRecommendation> recommendations = [
    MealRecommendation(
      id: 1,
      mealType: '아침',
      emoji: '🥣',
      foods: ['그릭 요거트 볼', '블루베리', '아몬드'],
      kcal: 340,
      carb: 32,
      protein: 23,
      fat: 11,
      color: 0xFF4CAF50,
    ),
    MealRecommendation(
      id: 2,
      mealType: '점심',
      emoji: '🍱',
      foods: ['닭가슴살 도시락', '현미밥', '구운 채소'],
      kcal: 540,
      carb: 56,
      protein: 42,
      fat: 12,
      color: 0xFF42A5F5,
    ),
    MealRecommendation(
      id: 3,
      mealType: '저녁',
      emoji: '🥗',
      foods: ['연어 샐러드', '고구마', '발사믹 드레싱'],
      kcal: 470,
      carb: 34,
      protein: 37,
      fat: 19,
      color: 0xFF7E57C2,
    ),
    MealRecommendation(
      id: 4,
      mealType: '간식',
      emoji: '🍊',
      foods: ['프로틴바', '귤 2개'],
      kcal: 210,
      carb: 24,
      protein: 12,
      fat: 8,
      color: 0xFFFF8F00,
    ),
  ];

  static HomeDashboardData homeDashboard([DateTime? selectedDate]) {
    final current = selectedDate ?? DateTime.now();
    final weekDays = _mockWeekDays(current);
    return HomeDashboardData(
      weekDays: weekDays,
      dayData: _mockDayData(),
      macroTargetCarb: 256,
      macroTargetProtein: 103,
      macroTargetFat: 68,
    );
  }

  static WeightDashboardData get weightDashboard {
    const dailyWeights = [
      WeightEntry(date: '05.07', weight: 66.8),
      WeightEntry(date: '05.08', weight: 66.5),
      WeightEntry(date: '05.09', weight: 66.4),
      WeightEntry(date: '05.10', weight: 66.7),
      WeightEntry(date: '05.11', weight: 66.2),
      WeightEntry(date: '05.12', weight: 66.0),
      WeightEntry(date: '05.13', weight: 65.9),
    ];

    const monthlyWeights = [
      WeightEntry(date: '12월', weight: 69.2),
      WeightEntry(date: '01월', weight: 68.5),
      WeightEntry(date: '02월', weight: 67.8),
      WeightEntry(date: '03월', weight: 67.0),
      WeightEntry(date: '04월', weight: 66.4),
      WeightEntry(date: '05월', weight: 65.9),
    ];

    return const WeightDashboardData(
      summary: WeightSummary(
        currentWeight: 65.9,
        goalWeight: 64.5,
        startWeight: 66.8,
      ),
      dailyWeights: dailyWeights,
      monthlyWeights: monthlyWeights,
    );
  }

  static List<WeekDay> _mockWeekDays(DateTime current) {
    final base = DateTime(current.year, current.month, current.day);
    final dates = List.generate(
      7,
      (index) => base.subtract(Duration(days: 6 - index)),
    );
    const labels = ['월', '화', '수', '목', '금', '토', '일'];

    return dates.map((date) {
      final today = date.year == base.year &&
          date.month == base.month &&
          date.day == base.day;
      return WeekDay(
        dayLabel: labels[date.weekday - 1],
        date: date.day,
        isToday: today,
        dateTime: date,
      );
    }).toList();
  }

  static Map<int, DayData> _mockDayData() {
    return {
      7: const DayData(
        kcal: 1680,
        targetKcal: 2050,
        carb: 162,
        protein: 111,
        fat: 56,
        meals: [
          MealEntry(
            mealType: '아침',
            foodName: '그릭 요거트 볼',
            kcal: 320,
            carb: 28,
            protein: 22,
            fat: 10,
          ),
          MealEntry(
            mealType: '점심',
            foodName: '연어 포케',
            kcal: 610,
            carb: 58,
            protein: 36,
            fat: 23,
          ),
          MealEntry(
            mealType: '저녁',
            foodName: '두부 샐러드',
            kcal: 520,
            carb: 34,
            protein: 40,
            fat: 20,
          ),
          MealEntry(
            mealType: '간식',
            foodName: '카페라떼',
            kcal: 230,
            carb: 42,
            protein: 13,
            fat: 3,
          ),
        ],
      ),
      8: const DayData(
        kcal: 2050,
        targetKcal: 2050,
        carb: 244,
        protein: 118,
        fat: 63,
        meals: [
          MealEntry(
            mealType: '아침',
            foodName: '에그 샌드위치',
            kcal: 430,
            carb: 41,
            protein: 24,
            fat: 18,
          ),
          MealEntry(
            mealType: '점심',
            foodName: '닭가슴살 비빔밥',
            kcal: 690,
            carb: 79,
            protein: 41,
            fat: 21,
          ),
          MealEntry(
            mealType: '저녁',
            foodName: '소고기 숙주볶음',
            kcal: 610,
            carb: 38,
            protein: 43,
            fat: 26,
          ),
          MealEntry(
            mealType: '간식',
            foodName: '프로틴 쿠키',
            kcal: 320,
            carb: 86,
            protein: 10,
            fat: 8,
          ),
        ],
      ),
      9: const DayData(
        kcal: 2480,
        targetKcal: 2050,
        carb: 286,
        protein: 104,
        fat: 103,
        meals: [
          MealEntry(
            mealType: '아침',
            foodName: '아이스 바닐라라떼 + 베이글',
            kcal: 540,
            carb: 76,
            protein: 17,
            fat: 19,
          ),
          MealEntry(
            mealType: '점심',
            foodName: '크림 파스타',
            kcal: 830,
            carb: 92,
            protein: 28,
            fat: 39,
          ),
          MealEntry(
            mealType: '저녁',
            foodName: '반반 치킨',
            kcal: 860,
            carb: 54,
            protein: 45,
            fat: 42,
          ),
          MealEntry(
            mealType: '간식',
            foodName: '아이스크림 컵',
            kcal: 250,
            carb: 64,
            protein: 14,
            fat: 3,
          ),
        ],
      ),
      10: const DayData(
        kcal: 1320,
        targetKcal: 2050,
        carb: 121,
        protein: 92,
        fat: 39,
        meals: [
          MealEntry(
            mealType: '아침',
            foodName: '바나나 1개',
            kcal: 105,
            carb: 27,
            protein: 1,
            fat: 0,
          ),
          MealEntry(
            mealType: '점심',
            foodName: '브런치 샐러드 플레이트',
            kcal: 540,
            carb: 42,
            protein: 31,
            fat: 23,
          ),
          MealEntry(
            mealType: '저녁',
            foodName: '샤브샤브',
            kcal: 520,
            carb: 34,
            protein: 46,
            fat: 14,
          ),
          MealEntry(
            mealType: '간식',
            foodName: '아메리카노',
            kcal: 5,
            carb: 0,
            protein: 0,
            fat: 0,
          ),
          MealEntry(
            mealType: '간식',
            foodName: '구운계란 2개',
            kcal: 150,
            carb: 18,
            protein: 14,
            fat: 2,
          ),
        ],
      ),
      11: const DayData(
        kcal: 0,
        targetKcal: 2050,
        carb: 0,
        protein: 0,
        fat: 0,
        meals: [],
      ),
      12: const DayData(
        kcal: 1895,
        targetKcal: 2050,
        carb: 201,
        protein: 126,
        fat: 57,
        meals: [
          MealEntry(
            mealType: '아침',
            foodName: '오트밀 프로틴죽',
            kcal: 350,
            carb: 44,
            protein: 24,
            fat: 9,
          ),
          MealEntry(
            mealType: '점심',
            foodName: '터키 샌드위치 세트',
            kcal: 575,
            carb: 61,
            protein: 35,
            fat: 17,
          ),
          MealEntry(
            mealType: '저녁',
            foodName: '제육쌈밥',
            kcal: 720,
            carb: 58,
            protein: 46,
            fat: 27,
          ),
          MealEntry(
            mealType: '간식',
            foodName: '단백질 쉐이크',
            kcal: 250,
            carb: 38,
            protein: 21,
            fat: 4,
          ),
        ],
      ),
      13: const DayData(
        kcal: 1540,
        targetKcal: 2050,
        carb: 176,
        protein: 101,
        fat: 46,
        meals: [
          MealEntry(
            mealType: '아침',
            foodName: '사과 + 삶은 달걀 2개',
            kcal: 240,
            carb: 24,
            protein: 14,
            fat: 10,
          ),
          MealEntry(
            mealType: '점심',
            foodName: '불고기 덮밥',
            kcal: 710,
            carb: 78,
            protein: 34,
            fat: 28,
          ),
          MealEntry(
            mealType: '간식',
            foodName: '요거트 스무디',
            kcal: 190,
            carb: 31,
            protein: 8,
            fat: 3,
          ),
          MealEntry(
            mealType: '저녁',
            foodName: '닭가슴살 샐러드',
            kcal: 400,
            carb: 22,
            protein: 45,
            fat: 5,
          ),
        ],
      ),
    };
  }
}
