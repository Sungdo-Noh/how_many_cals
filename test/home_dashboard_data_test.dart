// File description: Tests for home dashboard model calculations. It checks weekly data, goal progress,
// streak logic, and display values used by the home screen.

import 'package:flutter_test/flutter_test.dart';
import 'package:how_many_cals/data/models.dart';
import 'package:how_many_cals/data/user_data_service.dart';

void main() {
  test('current goal streak starts from today and ignores future days', () {
    final days = List.generate(7, (index) {
      final date = DateTime(2026, 5, 25 + index);
      return WeekDay(
        dayLabel: '',
        date: date.day,
        isToday: date.day == 29,
        dateTime: date,
      );
    });

    final data = HomeDashboardData(
      weekDays: days,
      dayData: {
        25: const DayData(
          kcal: 0,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        26: const DayData(
          kcal: 3095,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        27: const DayData(
          kcal: 2739,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        28: const DayData(
          kcal: 3000,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        29: const DayData(
          kcal: 2992,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        30: const DayData(
          kcal: 0,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        31: const DayData(
          kcal: 0,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
      },
      macroTargetCarb: 0,
      macroTargetProtein: 0,
      macroTargetFat: 0,
      goalType: 'MAINTAIN',
    );

    expect(data.displayCurrentGoalStreak(today: DateTime(2026, 5, 29)), 4);
  });

  test(
    'current goal streak keeps larger server streak across week boundary',
    () {
      final today = DateTime(2026, 5, 29);
      final data = HomeDashboardData(
        weekDays: [
          WeekDay(
            dayLabel: '',
            date: today.day,
            isToday: true,
            dateTime: today,
          ),
        ],
        dayData: {
          today.day: const DayData(
            kcal: 3000,
            targetKcal: 3000,
            carb: 0,
            protein: 0,
            fat: 0,
            meals: [],
          ),
        },
        macroTargetCarb: 0,
        macroTargetProtein: 0,
        macroTargetFat: 0,
        currentGoalStreakDays: 6,
        goalType: 'MAINTAIN',
      );

      expect(data.displayCurrentGoalStreak(today: today), 6);
    },
  );

  test('current goal streak ignores stale server streak when today missed', () {
    final today = DateTime(2026, 6, 8);
    final data = HomeDashboardData(
      weekDays: [
        WeekDay(dayLabel: '', date: today.day, isToday: true, dateTime: today),
      ],
      dayData: {
        today.day: const DayData(
          kcal: 500,
          targetKcal: 3000,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
      },
      macroTargetCarb: 0,
      macroTargetProtein: 0,
      macroTargetFat: 0,
      currentGoalStreakDays: 2,
      goalType: 'MAINTAIN',
    );

    expect(data.displayCurrentGoalStreak(today: today), 0);
  });

  test('stats display uses local achieved days when server stats lag', () {
    final days = List.generate(7, (index) {
      final date = DateTime(2026, 6, 1 + index);
      return WeekDay(
        dayLabel: '',
        date: date.day,
        isToday: date.day == 4,
        dateTime: date,
      );
    });

    final data = HomeDashboardData(
      weekDays: days,
      dayData: {
        1: const DayData(
          kcal: 2700,
          targetKcal: 2700,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        2: const DayData(
          kcal: 2700,
          targetKcal: 2700,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        3: const DayData(
          kcal: 2700,
          targetKcal: 2700,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
        4: const DayData(
          kcal: 2700,
          targetKcal: 2700,
          carb: 0,
          protein: 0,
          fat: 0,
          meals: [],
        ),
      },
      macroTargetCarb: 0,
      macroTargetProtein: 0,
      macroTargetFat: 0,
      totalRecordDays: 9,
      totalGoalAchievedDays: 0,
      currentGoalStreakDays: 0,
      maxGoalStreakDays: 0,
      goalType: 'MAINTAIN',
    );

    expect(data.displayTotalGoalAchievedDays(), 4);
    expect(data.displayCurrentGoalStreak(today: DateTime(2026, 6, 4)), 4);
    expect(data.displayMaxGoalStreakDays(), 4);
  });
}
