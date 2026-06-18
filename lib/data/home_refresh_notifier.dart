// File description: App-wide notifier for home dashboard refresh events. Other screens use it to tell the
// home screen that meal or profile data changed and should be reloaded.

import 'package:flutter/foundation.dart';

class MealRecordCelebration {
  final String foodName;
  final int kcal;
  final String? sourceType;

  const MealRecordCelebration({
    required this.foodName,
    required this.kcal,
    this.sourceType,
  });
}

class HomeRefreshNotifier {
  HomeRefreshNotifier._();

  static final ValueNotifier<int> signal = ValueNotifier<int>(0);
  static MealRecordCelebration? _pendingCelebration;

  static void notifyFoodRecordChanged({MealRecordCelebration? celebration}) {
    _pendingCelebration = celebration;
    signal.value += 1;
  }

  static MealRecordCelebration? takePendingCelebration() {
    final celebration = _pendingCelebration;
    _pendingCelebration = null;
    return celebration;
  }
}
