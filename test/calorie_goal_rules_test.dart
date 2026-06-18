// File description: Tests for calorie goal calculation rules. It checks that different body profiles and
// goals produce expected daily calorie targets.

import 'package:flutter_test/flutter_test.dart';
import 'package:how_many_cals/data/calorie_goal_rules.dart';

void main() {
  test('classifies calorie goal status by progress and goal range', () {
    expect(
      CalorieGoalRules.statusForRatio(0.69, 'BULK'),
      CalorieGoalStatus.danger,
    );
    expect(
      CalorieGoalRules.statusForRatio(0.70, 'BULK'),
      CalorieGoalStatus.low,
    );
    expect(
      CalorieGoalRules.statusForRatio(0.91, 'BULK'),
      CalorieGoalStatus.low,
    );
    expect(
      CalorieGoalRules.statusForRatio(1.0, 'BULK'),
      CalorieGoalStatus.achieved,
    );
    expect(
      CalorieGoalRules.statusForRatio(1.16, 'BULK'),
      CalorieGoalStatus.over,
    );
  });
}
