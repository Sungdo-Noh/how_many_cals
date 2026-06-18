// File description: Local storage helper for onboarding state. It remembers whether the user has completed
// first-run setup and stores small onboarding-related values.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class OnboardingProfile {
  final String nickname;
  final String goal;
  final String goalType;
  final double currentWeight;
  final double height;
  final double? targetWeight;
  final int? goalDurationWeeks;
  final String gender;
  final int age;
  final String activityLevel;
  final List<String> dietInterests;
  final String email;

  const OnboardingProfile({
    required this.nickname,
    required this.goal,
    required this.goalType,
    required this.currentWeight,
    required this.height,
    required this.targetWeight,
    required this.goalDurationWeeks,
    required this.gender,
    required this.age,
    required this.activityLevel,
    required this.dietInterests,
    required this.email,
  });

  Map<String, dynamic> toJson() => {
    'nickname': nickname,
    'goal': goal,
    'goalType': goalType,
    'currentWeight': currentWeight,
    'height': height,
    'targetWeight': targetWeight,
    'goalDurationWeeks': goalDurationWeeks,
    'gender': gender,
    'age': age,
    'activityLevel': activityLevel,
    'dietInterests': dietInterests,
    'email': email,
  };

  factory OnboardingProfile.fromJson(Map<String, dynamic> json) {
    return OnboardingProfile(
      nickname: json['nickname'] as String? ?? '',
      goal: json['goal'] as String? ?? '',
      goalType: json['goalType'] as String? ?? _goalTypeFromGoal(json['goal']),
      currentWeight: (json['currentWeight'] as num?)?.toDouble() ?? 0,
      height: (json['height'] as num?)?.toDouble() ?? 0,
      targetWeight: (json['targetWeight'] as num?)?.toDouble(),
      goalDurationWeeks: (json['goalDurationWeeks'] as num?)?.toInt(),
      gender: json['gender'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      activityLevel: json['activityLevel'] as String? ?? '',
      dietInterests: (json['dietInterests'] as List<dynamic>? ?? const [])
          .map((item) => item.toString())
          .toList(),
      email: json['email'] as String? ?? '',
    );
  }
}

String _goalTypeFromGoal(dynamic goal) {
  final value = goal?.toString().trim().toUpperCase() ?? '';
  if (value == 'DIET' || value.contains('감량')) return 'DIET';
  if (value == 'BULK' || value.contains('증량')) return 'BULK';
  if (value == 'MAINTAIN' || value.contains('유지')) return 'MAINTAIN';
  if (value == 'HABIT' || value.contains('습관')) return 'HABIT';
  return 'HABIT';
}

abstract final class OnboardingStorage {
  static const _profileKey = 'ocm_onboarding_profile';
  static const _completedKey = 'ocm_onboarding_completed';

  static Future<void> saveProfile(OnboardingProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileKey, jsonEncode(profile.toJson()));
    await prefs.setBool(_completedKey, true);
  }

  static Future<OnboardingProfile?> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return OnboardingProfile.fromJson(decoded);
      }
    } catch (_) {}

    return null;
  }

  static Future<void> clearProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_profileKey);
    await prefs.remove(_completedKey);
  }
}
