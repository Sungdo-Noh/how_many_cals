// File description: Central list of backend API endpoint paths. It groups authentication, user, food, and
// weight routes to prevent duplicated URL strings across services.

class ApiEndpoints {
  static const String authOauthBase = '/auth/oauth';
  static const String authRefresh = '/auth/refresh';

  static const String userSignUp = '/user/signup';
  static const String userSignIn = '/user/signin';
  static const String userProfile = '/user/profile';
  static const String userWeights = '/user/weights';

  static const String foodAnalyze = '/food/analyze';
  static const String foodRecord = '/food/record';
  static const String dietLogStats = '/dietlog/stats';
  static const String dailyRecommendation = '/recommendations/daily';
  static const String dailyRecommendationGenerate =
      '/recommendations/daily/generate';

  static const String weightRecord = '/weight/record';
  static const String weightSummary = '/weight/summary';
  static const String weightRecordsDaily = '/weight/records/daily';
  static const String weightRecordsMonthly = '/weight/records/monthly';
  static const String goalWeight = '/goal/weight';
  static const String goalCalories = '/goal/calories';

  static String authOauth(String provider) => '$authOauthBase/$provider';

  static String foodAnalyzeResult(int aiLogId) => '$foodAnalyze/$aiLogId';

  static String foodImage(String imageKey) {
    return '/food/images/${Uri.encodeComponent(imageKey)}';
  }

  static String foodAnalyzeSubscribe(int aiLogId) {
    return '$foodAnalyze/$aiLogId/subscribe';
  }

  static String foodSearch(String encodedQuery) {
    return '/food/search?query=$encodedQuery';
  }

  static String foodRecordDaily(String ymd) {
    return '$foodRecord/daily?date=$ymd';
  }

  static String foodRecordMonthly({required int year, required int month}) {
    return '$foodRecord/monthly?year=$year&month=$month';
  }

  static String dailyRecommendationGenerateByDate(String ymd) {
    return '$dailyRecommendationGenerate?date=$ymd';
  }

  static String dailyRecommendationByDate(String ymd) {
    return '$dailyRecommendation?date=$ymd';
  }

  static String weightRecordsMonthlyByMonth({
    required int year,
    required int month,
  }) {
    return '$weightRecordsMonthly?year=$year&month=$month';
  }

  static String foodRecordById(int recordId) => '$foodRecord/$recordId';

  static String userWeightsByPeriod(String period) {
    return '$userWeights?period=$period';
  }

  const ApiEndpoints._();
}
