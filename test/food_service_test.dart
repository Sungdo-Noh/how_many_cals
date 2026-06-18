// File description: Tests for food service request and parsing behavior. It verifies meal record creation,
// deletion, analysis responses, and dashboard data conversion.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:how_many_cals/core/config/api_config.dart';
import 'package:how_many_cals/core/network/api_client.dart';
import 'package:how_many_cals/data/auth_service.dart';
import 'package:how_many_cals/data/food_service.dart';
import 'package:how_many_cals/data/models.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthService.resetApiClientForTesting();
  });

  tearDown(() {
    AuthService.resetApiClientForTesting();
  });

  test(
    'AiResult uses recognized name before matched food name for display',
    () {
      final result = AiResult.fromJson({
        'ai_model_index': 0,
        'food_id': 123,
        'confidence_score': 0.91,
        'recognized_name': '그릭샐러드',
        'matched_food_name': '감자 샐러드',
        'serving_kcal': 180.0,
        'source_type': 'PACKAGED',
      });

      expect(result.foodName, '그릭샐러드');
      expect(result.recognizedName, '그릭샐러드');
      expect(result.matchedFoodName, '감자 샐러드');
      expect(result.sourceType, 'PACKAGED');
      expect(
        FoodSourceType.kcalLabel(result.kcal ?? 0, result.sourceType),
        '총 180 kcal',
      );
    },
  );

  test('food record request includes source type aliases when present', () {
    final json = FoodRecordRequest(
      foodName: '삼각김밥',
      eatenDate: DateTime(2026, 6, 5),
      mealType: MealType.lunch,
      calories: 245,
      sourceType: 'PACKAGED',
    ).toJson();

    expect(json['source_type'], 'PACKAGED');
    expect(json['sourceType'], 'PACKAGED');
  });

  test('AiResult parses unmatched image analysis candidate fields', () {
    final result = AiResult.fromJson({
      'ai_model_index': 0,
      'food_id': null,
      'confidence_score': 0.0565,
      'recognized_name': '더 건강한 닭가슴살 직화통살구이',
      'matched_food_name': null,
      'serving_kcal': null,
      'carbohydrate': null,
      'protein': null,
      'fat': null,
      'serving_unit_label': null,
      'source_type': 'MEAL',
      'data_source': 'UNMATCHED',
    });

    expect(result.foodName, '더 건강한 닭가슴살 직화통살구이');
    expect(result.foodId, isNull);
    expect(result.kcal, isNull);
    expect(result.sourceType, 'MEAL');
    expect(result.dataSource, 'UNMATCHED');
  });

  test(
    'food record request omits null macros and normalizes whole numbers',
    () {
      final json = FoodRecordRequest(
        foodName: 'kimchi stew',
        eatenDate: DateTime(2026, 5, 21),
        mealType: MealType.lunch,
        calories: 450,
        carbohydrate: null,
        protein: 23.5,
        fat: 12,
      ).toJson();

      expect(json['calories'], isA<int>());
      expect(json['calories'], 450);
      expect(json['serving_kcal'], 450);
      expect(json['servingKcal'], 450);
      expect(json.containsKey('carbohydrate'), isFalse);
      expect(json['protein'], 23.5);
      expect(json['fat'], isA<int>());
      expect(json['fat'], 12);
    },
  );

  test('food record request includes image key aliases when present', () {
    final json = FoodRecordRequest(
      imageKey: 'foods/user-1/abc.webp',
      foodName: 'kimchi stew',
      eatenDate: DateTime(2026, 6, 5),
      mealType: MealType.lunch,
      calories: 245,
    ).toJson();

    expect(json['image_key'], 'foods/user-1/abc.webp');
    expect(json['imageKey'], 'foods/user-1/abc.webp');
  });

  test(
    'saveFoodRecord treats 2xx mutation response without success as saved',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');
      Map<String, dynamic>? requestBody;

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/food/record');
            expect(request.headers['Authorization'], 'Bearer access.jwt');
            requestBody = jsonDecode(request.body) as Map<String, dynamic>;

            return http.Response(
              jsonEncode({
                'message': 'saved',
                'data': {
                  'record_id': 7,
                  'food_name': 'kimchi stew',
                  'eaten_date': '2026-05-21',
                  'meal_type': 'LUNCH',
                  'calories': 450,
                },
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final result = await FoodService.saveFoodRecord(
        FoodRecordRequest(
          foodName: 'kimchi stew',
          eatenDate: DateTime(2026, 5, 21),
          mealType: MealType.lunch,
          calories: 450,
        ),
      );

      expect(result['success'], isTrue);
      expect(result['data'], isA<FoodRecord>());
      expect((result['data'] as FoodRecord).recordId, 7);
      expect(requestBody?['calories'], 450);
      expect(requestBody?['serving_kcal'], 450);
      expect(requestBody?['servingKcal'], 450);
      expect(requestBody?.containsKey('carbohydrate'), isFalse);
    },
  );

  test(
    'uploadFoodImage uses magic bytes for multipart type and filename',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');
      final imageFile = await _writeTempFile('camera-output.heic', [
        0xff,
        0xd8,
        0xff,
        0xe0,
        0x00,
        0x10,
        0x4a,
        0x46,
        0x49,
        0x46,
        0x00,
      ]);

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/food/analyze');
            expect(request.headers['Authorization'], 'Bearer access.jwt');

            final body = utf8.decode(request.bodyBytes, allowMalformed: true);
            expect(body, contains('filename="camera-output.jpg"'));
            expect(body.toLowerCase(), contains('content-type: image/jpeg'));

            return http.Response(
              jsonEncode({
                'success': true,
                'data': {'ai_log_id': 42, 'image_key': 'food-images/42.jpg'},
              }),
              202,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final result = await FoodService.uploadFoodImage(imageFile);

      expect(result['success'], isTrue);
      expect(result['aiLogId'], 42);
      expect(result['imageKey'], 'food-images/42.jpg');
    },
  );

  test(
    'pollAnalysisResult parses updated analysis candidates response',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/food/analyze/42');
            expect(request.headers['Authorization'], 'Bearer access.jwt');

            return http.Response(
              jsonEncode({
                'code': 3008,
                'success': true,
                'message': 'ok',
                'data': {
                  'analysis_status': 'SUCCESS',
                  'model_version': 'v1.0.0',
                  'inference_time_ms': 87,
                  'image_key': 'food-images/42.jpg',
                  'ai_log_id': 42,
                  'candidates': [
                    {
                      'ai_model_index': 7,
                      'confidence_score': 0.9132,
                      'recognized_name': '김치찌개',
                      'matched_food_name': '돼지고기 김치찌개',
                      'serving_kcal': 450.5,
                      'carbohydrate': 18.2,
                      'protein': 25.4,
                      'fat': 21.8,
                      'serving_unit_label': '900g',
                      'source_type': 'MEAL',
                      'data_source': 'DB_FUZZY',
                    },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final results = await FoodService.pollAnalysisResult(42);

      expect(results, isNotNull);
      expect(results, hasLength(1));
      expect(results!.first.id, 7);
      expect(results.first.foodName, '김치찌개');
      expect(results.first.matchedFoodName, '돼지고기 김치찌개');
      expect(results.first.kcal, 451);
      expect(results.first.carbohydrate, 18.2);
      expect(results.first.protein, 25.4);
      expect(results.first.fat, 21.8);
      expect(results.first.servingUnitLabel, '900g');
      expect(results.first.sourceType, 'MEAL');
      expect(results.first.dataSource, 'DB_FUZZY');
    },
  );

  test(
    'uploadFoodImage rejects unsupported magic bytes before request',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');
      final imageFile = await _writeTempFile(
        'not-an-image.jpg',
        utf8.encode('no'),
      );
      var requested = false;

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            requested = true;
            return http.Response('{}', 500);
          }),
        ),
      );

      final result = await FoodService.uploadFoodImage(imageFile);

      expect(result['success'], isFalse);
      expect(requested, isFalse);
    },
  );

  test('uploadFoodImage returns image key from analysis response', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');
    final imageFile = await _writeTempFile('camera-output.jpg', [
      0xff,
      0xd8,
      0xff,
      0xe0,
      0x00,
      0x10,
      0x4a,
      0x46,
      0x49,
      0x46,
      0x00,
    ]);

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'ai_log_id': 42, 'image_key': 'food/images/42.jpg'},
            }),
            202,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final result = await FoodService.uploadFoodImage(imageFile);

    expect(result['success'], isTrue);
    expect(result['aiLogId'], 42);
    expect(result['imageKey'], 'food/images/42.jpg');
  });

  test('food image URI encodes key and uses bearer headers', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');

    final uri = FoodService.foodImageUri('food images/a+b.webp');
    final headers = await FoodService.foodImageHeaders();

    expect(uri.toString(), contains('/food/images/food%20images%2Fa%2Bb.webp'));
    expect(headers['Authorization'], 'Bearer access.jwt');
  });

  test('fetchFoodImage requests authorized binary image bytes', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(
            request.url.toString(),
            contains('/food/images/food%20images%2Fa%2Bb.webp'),
          );
          expect(request.headers['Authorization'], 'Bearer access.jwt');

          return http.Response.bytes(
            [0x52, 0x49, 0x46, 0x46],
            200,
            headers: {'content-type': 'image/webp'},
          );
        }),
      ),
    );

    final image = await FoodService.fetchFoodImage('food images/a+b.webp');

    expect(image, isNotNull);
    expect(image?.contentType, 'image/webp');
    expect(image?.bytes, [0x52, 0x49, 0x46, 0x46]);
  });

  test(
    'searchManualFoods calls query endpoint and parses food search items',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/food/search');
            expect(request.url.queryParameters['query'], '김치찌개');
            expect(request.url.queryParameters.containsKey('keyword'), isFalse);
            expect(request.headers['Authorization'], 'Bearer access.jwt');
            expect(request.bodyBytes, isEmpty);

            return http.Response(
              jsonEncode({
                'code': 4005,
                'success': true,
                'message': 'ok',
                'data': {
                  'query': '김치찌개',
                  'items': [
                    {
                      'food_id': 42,
                      'food_name': '김치찌개',
                      'serving_kcal': 150.0,
                      'carbohydrate': 10.2,
                      'protein': 8.5,
                      'fat': 6.1,
                      'serving_unit_label': '100g',
                      'source_type': 'MEAL',
                      'data_source': 'DB_EXACT',
                    },
                    {
                      'food_id': null,
                      'food_name': '참치김치찌개',
                      'serving_kcal': 180.0,
                      'carbohydrate': 7.8,
                      'protein': 12.4,
                      'fat': 9.7,
                      'serving_unit_label': '100g',
                      'source_type': 'PACKAGED',
                      'data_source': 'DB_FUZZY',
                    },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final result = await FoodService.searchManualFoods('김치찌개');
      final foods = List<ManualFood>.from(result['data'] as List);

      expect(result['success'], isTrue);
      expect(foods, hasLength(2));
      expect(foods.first.foodId, 42);
      expect(foods.first.kcal, 150);
      expect(foods.first.carb, 10);
      expect(foods.first.unit, '100g');
      expect(foods.first.sourceType, 'MEAL');
      expect(foods.first.dataSource, 'DB_EXACT');
      expect(foods.last.foodId, isNull);
      expect(foods.last.id, isNot(0));
      expect(foods.last.sourceType, 'PACKAGED');
      expect(foods.last.dataSource, 'DB_FUZZY');
    },
  );

  test(
    'searchManualFoods skips normalized queries shorter than two chars',
    () async {
      var requested = false;

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            requested = true;
            return http.Response('{}', 500);
          }),
        ),
      );

      final result = await FoodService.searchManualFoods(' _ 김');

      expect(result['success'], isTrue);
      expect(result['data'], isEmpty);
      expect(requested, isFalse);
    },
  );

  test('fetchMonthlyCalories calls monthly calendar endpoint', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/food/record/monthly');
          expect(request.url.queryParameters['year'], '2026');
          expect(request.url.queryParameters['month'], '5');
          expect(request.headers['Authorization'], 'Bearer access.jwt');
          expect(request.bodyBytes, isEmpty);

          return http.Response(
            jsonEncode({
              'code': 4002,
              'success': true,
              'message': 'ok',
              'data': {
                'year': 2026,
                'month': 5,
                'daily_calories': {'2026-05-13': 650.0, '2026-05-14': 675.0},
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final result = await FoodService.fetchMonthlyCalories(year: 2026, month: 5);

    expect(result?['year'], 2026);
    expect(result?['month'], 5);
    expect(result?['daily_calories'], {
      '2026-05-13': 650.0,
      '2026-05-14': 675.0,
    });
  });

  test('fetchMonthlyCalories rejects months outside 1 through 12', () async {
    var requested = false;

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          requested = true;
          return http.Response('{}', 500);
        }),
      ),
    );

    final result = await FoodService.fetchMonthlyCalories(
      year: 2026,
      month: 13,
    );

    expect(result, isNull);
    expect(requested, isFalse);
  });

  test('fetchDietLogStats calls stats endpoint with bearer token', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/dietlog/stats');
          expect(request.headers['Authorization'], 'Bearer access.jwt');
          expect(request.bodyBytes, isEmpty);

          return http.Response(
            jsonEncode({
              'code': 7000,
              'success': true,
              'message': 'ok',
              'data': {
                'record_days': 24,
                'goal_achieved_days': 16,
                'current_streak_days': 3,
                'max_streak_days': 7,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final stats = await FoodService.fetchDietLogStats();

    expect(stats?.recordDays, 24);
    expect(stats?.goalAchievedDays, 16);
    expect(stats?.currentStreakDays, 3);
    expect(stats?.maxStreakDays, 7);
  });

  test('DietLogStats parses goal streak aliases', () {
    final stats = DietLogStats.fromJson({
      'recordDays': 24,
      'goalAchievedDays': 16,
      'current_goal_streak_days': 4,
      'max_goal_streak_days': 9,
    });

    expect(stats.recordDays, 24);
    expect(stats.goalAchievedDays, 16);
    expect(stats.currentStreakDays, 4);
    expect(stats.maxStreakDays, 9);
  });

  test(
    'generateDailyRecommendation posts date query without request body',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/recommendations/daily/generate');
            expect(request.url.queryParameters['date'], '2026-06-03');
            expect(request.headers['Authorization'], 'Bearer access.jwt');
            expect(request.headers.containsKey('Content-Type'), isFalse);
            expect(request.bodyBytes, isEmpty);

            return http.Response(
              jsonEncode({
                'code': 8001,
                'success': true,
                'message': 'generated',
                'data': {
                  'user_id': 1,
                  'status': 'SUCCESS',
                  'failure_reason': null,
                  'elapsed_millis': 143,
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final result = await FoodService.generateDailyRecommendation(
        date: DateTime(2026, 6, 3),
      );
      final data = result['data'] as DailyRecommendationGenerationResult;

      expect(result['success'], isTrue);
      expect(data.userId, 1);
      expect(data.status, 'SUCCESS');
      expect(data.failureReason, isNull);
      expect(data.elapsedMillis, 143);
      expect(data.isGenerated, isTrue);
    },
  );

  test(
    'generateDailyRecommendation keeps failed status with required date query',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/recommendations/daily/generate');
            expect(request.url.queryParameters['date'], '2026-06-04');
            expect(request.headers['Authorization'], 'Bearer access.jwt');
            expect(request.headers.containsKey('Content-Type'), isFalse);
            expect(request.bodyBytes, isEmpty);

            return http.Response(
              jsonEncode({
                'code': 8001,
                'success': true,
                'message': 'generated',
                'data': {
                  'user_id': 1,
                  'status': 'FAILED',
                  'failure_reason': 'No valid meal candidate for BREAKFAST',
                  'elapsed_millis': 52,
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final result = await FoodService.generateDailyRecommendation(
        date: DateTime(2026, 6, 4),
      );
      final data = result['data'] as DailyRecommendationGenerationResult;

      expect(result['success'], isTrue);
      expect(data.status, 'FAILED');
      expect(data.failureReason, 'No valid meal candidate for BREAKFAST');
      expect(data.elapsedMillis, 52);
      expect(data.isGenerated, isFalse);
    },
  );

  test('fetchDailyRecommendations parses meal recommendation cards', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          if (request.url.path == '/food/search') {
            final query = request.url.queryParameters['query'] ?? '';
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'food_name': query,
                      'serving_kcal': 250,
                      'carbohydrate': 30,
                      'protein': 10,
                      'fat': 5,
                    },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(request.url.path, '/recommendations/daily');
          expect(request.url.queryParameters['date'], '2026-06-05');
          expect(request.headers['Authorization'], 'Bearer access.jwt');
          expect(request.bodyBytes, isEmpty);

          return http.Response(
            jsonEncode({
              'code': 8002,
              'success': true,
              'message': 'ok',
              'data': {
                'recommendations': [
                  {
                    'meal_type': 'BREAKFAST',
                    'items': [
                      {
                        'food_name': 'Greek yogurt',
                        'servingKcal': 120,
                        'carbohydrate': 8,
                        'protein': 15,
                        'fat': 3,
                      },
                      {
                        'food_name': 'Apple',
                        'serving_kcal': 80,
                        'carbohydrate': 21,
                      },
                    ],
                  },
                  {
                    'mealType': 'LUNCH',
                    'foodName': 'Chicken salad',
                    'serving_kcal': 330,
                    'carb': 18,
                    'protein': 31,
                    'fat': 12,
                  },
                ],
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final result = await FoodService.fetchDailyRecommendations(
      date: DateTime(2026, 6, 5),
    );
    final lookup = result['data'] as DailyRecommendationLookupResult;
    final recommendations = lookup.meals;

    expect(result['success'], isTrue);
    expect(recommendations, hasLength(2));
    expect(recommendations.first.mealType, 'BREAKFAST');
    expect(recommendations.first.foods, ['Greek yogurt', 'Apple']);
    expect(recommendations.first.kcal, 200);
    expect(recommendations.first.carb, 29);
    expect(recommendations.first.protein, 15);
    expect(recommendations.last.foods, ['Chicken salad']);
    expect(recommendations.last.kcal, 330);
  });

  test('fetchDailyRecommendations can bypass cache for regenerated detail', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          final headers = {
            for (final entry in request.headers.entries)
              entry.key.toLowerCase(): entry.value,
          };
          expect(request.method, 'GET');
          expect(request.url.path, '/recommendations/daily');
          expect(request.url.queryParameters['date'], '2026-06-07');
          expect(request.url.queryParameters['_ts'], isNotNull);
          expect(headers['authorization'], 'Bearer access.jwt');
          expect(headers['cache-control'], contains('no-cache'));
          expect(headers['pragma'], 'no-cache');

          return http.Response(
            jsonEncode({
              'code': 8000,
              'success': true,
              'message': 'ok',
              'data': {
                'recommendation_id': 44,
                'recommendation_date': '2026-06-07',
                'status': 'SUCCESS',
                'target_daily_kcal': 2100,
                'failure_reason': null,
                'meals': {},
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final result = await FoodService.fetchDailyRecommendations(
      date: DateTime(2026, 6, 7),
      bypassCache: true,
    );
    final lookup = result['data'] as DailyRecommendationLookupResult;

    expect(result['success'], isTrue);
    expect(lookup.recommendationId, 44);
    expect(lookup.recommendationDate, '2026-06-07');
  });

  test('fetchDailyRecommendations parses keyed meals map response', () async {
    await AuthService.saveTokens(accessToken: 'access.jwt');

    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        accessTokenProvider: AuthService.getAccessToken,
        client: MockClient((request) async {
          expect(request.method, 'GET');
          if (request.url.path == '/food/search') {
            final query = request.url.queryParameters['query'] ?? '';
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'items': [
                    {
                      'food_name': query,
                      'serving_kcal': 250,
                      'carbohydrate': 30,
                      'protein': 10,
                      'fat': 5,
                    },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(request.url.path, '/recommendations/daily');
          expect(request.url.queryParameters['date'], '2026-06-06');

          return http.Response(
            jsonEncode({
              'code': 8000,
              'success': true,
              'message': 'ok',
              'data': {
                'recommendation_id': 31,
                'recommendation_date': '2026-06-06',
                'status': 'SUCCESS',
                'target_daily_kcal': 2964,
                'breakfast_target_kcal': 889,
                'lunch_target_kcal': 1037,
                'dinner_target_kcal': 1038,
                'failure_reason': null,
                'meals': {
                  'BREAKFAST': [
                    {
                      'calories': 428,
                      'food_name': '잡밥',
                      'group_name': '잡밥',
                      'carb_g': 86,
                      'protein_g': 8,
                      'fat_g': 1,
                    },
                    {
                      'calories': 408,
                      'food_name': '돼지고기 오겹살구이',
                      'group_name': '오겹살구이',
                      'carbs_g': 2,
                      'protein': 25,
                      'fat_g': 31,
                    },
                    {
                      'calories': 53,
                      'food_name': '오이 도라지 생채',
                      'group_name': '오이 도라지 생채',
                      'carbohydrate_g': 11,
                      'protein_g': 1,
                      'fat_g': 0,
                    },
                  ],
                  'LUNCH': [
                    {
                      'calories': 1042,
                      'carbohydrate': '88.4g',
                      'protein': '38.6g',
                      'fat': '29.3g',
                      'food_name': '간편조리식 돼지고기 덮밥',
                      'group_name': '덮밥',
                    },
                  ],
                  'DINNER': [
                    {'calories': 509, 'food_name': '육수수밥'},
                    {'calories': 520, 'food_name': '생선구이'},
                  ],
                },
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final result = await FoodService.fetchDailyRecommendations(
      date: DateTime(2026, 6, 6),
    );
    final lookup = result['data'] as DailyRecommendationLookupResult;
    final recommendations = lookup.meals;

    expect(result['success'], isTrue);
    expect(lookup.recommendationId, 31);
    expect(lookup.recommendationDate, '2026-06-06');
    expect(lookup.status, 'SUCCESS');
    expect(lookup.targetDailyKcal, 2964);
    expect(lookup.breakfastTargetKcal, 889);
    expect(lookup.lunchTargetKcal, 1037);
    expect(lookup.dinnerTargetKcal, 1038);
    expect(recommendations, hasLength(3));
    expect(recommendations.first.mealType, 'BREAKFAST');
    expect(recommendations.first.foods, ['잡밥', '돼지고기 오겹살구이', '오이 도라지 생채']);
    expect(recommendations.first.kcal, 889);
    expect(recommendations.first.carb, 99);
    expect(recommendations.first.protein, 34);
    expect(recommendations.first.fat, 32);
    expect(recommendations[1].mealType, 'LUNCH');
    expect(recommendations[1].kcal, 1042);
    expect(recommendations[1].carb, 88);
    expect(recommendations[1].protein, 39);
    expect(recommendations[1].fat, 29);
    expect(recommendations[2].mealType, 'DINNER');
    expect(recommendations[2].kcal, 1029);
    expect(recommendations[2].carb, 60);
    expect(recommendations[2].protein, 20);
    expect(recommendations[2].fat, 10);
  });
}

Future<File> _writeTempFile(String filename, List<int> bytes) async {
  final directory = await Directory.systemTemp.createTemp('food_service_test_');
  addTearDown(() async {
    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }
  });

  final file = File('${directory.path}${Platform.pathSeparator}$filename');
  await file.writeAsBytes(bytes);
  return file;
}
