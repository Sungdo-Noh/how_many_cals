// File description: Tests for authentication service behavior. It verifies login/session/profile handling so
// AuthService remains reliable as the backend contract evolves.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:how_many_cals/core/config/api_config.dart';
import 'package:how_many_cals/core/network/api_client.dart';
import 'package:how_many_cals/data/auth_service.dart';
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
    'social callback stores access token and refresh token cookie',
    () async {
      final result = await AuthService.handleSocialCallback(
        Uri.parse(
          'howmanycals://auth?accessToken=access.jwt&refreshToken=refresh.jwt',
        ),
      );

      expect(result['success'], isTrue);
      expect(await AuthService.getAccessToken(), 'access.jwt');
      expect(await AuthService.getRefreshCookie(), 'refreshToken=refresh.jwt');
    },
  );

  test('social callback requires refresh token from deep link', () async {
    final result = await AuthService.handleSocialCallback(
      Uri.parse('howmanycals://auth?accessToken=access.jwt'),
    );

    expect(result['success'], isFalse);
    expect(
      result['message'],
      'Missing refresh token from social login callback.',
    );
    expect(await AuthService.getAccessToken(), isNull);
    expect(await AuthService.getRefreshCookie(), isNull);
  });

  test('social login uri uses the auth oauth provider endpoint', () {
    expect(
      AuthService.getSocialLoginUri(SocialProvider.naver).toString(),
      'https://howmanycals.online/auth/oauth/naver',
    );
  });

  test('refresh access token posts with cookie and stores new token', () async {
    await AuthService.saveRefreshCookie('refreshToken=refresh.jwt');
    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        client: MockClient((request) async {
          expect(request.method, 'POST');
          expect(request.url.path, '/auth/refresh');
          expect(request.headers['Cookie'], 'refreshToken=refresh.jwt');
          expect(request.bodyBytes, isEmpty);
          expect(request.headers.containsKey('Content-Type'), isFalse);

          return http.Response(
            '{"code":1011,"success":true,"message":"토큰이 갱신되었어요.","data":{"accessToken":"new.access.jwt"}}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final result = await AuthService.refreshAccessToken();

    expect(result['success'], isTrue);
    expect(result['code'], 1011);
    expect(await AuthService.getAccessToken(), 'new.access.jwt');
    expect(await AuthService.getRefreshCookie(), 'refreshToken=refresh.jwt');
  });

  test('refresh access token clears session on expired refresh token', () async {
    await AuthService.saveTokens(accessToken: 'old.access.jwt');
    await AuthService.saveRefreshCookie('refreshToken=expired.refresh.jwt');
    AuthService.setApiClientForTesting(
      ApiClient(
        baseUrl: ApiConfig.baseUrl,
        defaultTimeout: ApiConfig.requestTimeout,
        client: MockClient((request) async {
          return http.Response(
            '{"code":1005,"success":false,"message":"만료된 토큰이에요.","data":null}',
            401,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final result = await AuthService.refreshAccessToken();

    expect(result['success'], isFalse);
    expect(result['code'], 1005);
    expect(await AuthService.getAccessToken(), isNull);
    expect(await AuthService.getRefreshCookie(), isNull);
  });

  test(
    'refresh access token reports missing refresh cookie as code 1002',
    () async {
      final result = await AuthService.refreshAccessToken();

      expect(result['success'], isFalse);
      expect(result['code'], 1002);
      expect(result['data'], isNull);
    },
  );

  test(
    'updateProfile posts calculated goal calories after profile patch',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');
      final requests = <http.Request>[];
      final requestBodies = <Map<String, dynamic>>[];

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            requests.add(request);
            requestBodies.add(jsonDecode(request.body) as Map<String, dynamic>);
            expect(request.headers['Authorization'], 'Bearer access.jwt');

            return http.Response(
              '{"code":7000,"success":true,"message":"ok","data":null}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final result = await AuthService.updateProfile(
        nickname: 'tester',
        gender: 'MALE',
        age: 30,
        height: 170,
        weight: 70,
        goalType: 'MAINTAIN',
        activityLevel: 'MEDIUM',
      );

      expect(result['success'], isTrue);
      expect(requests, hasLength(2));

      expect(requests[0].method, 'PATCH');
      expect(requests[0].url.path, '/user/profile');
      expect(requestBodies[0].containsKey('dailyTargetKcal'), isFalse);
      expect(requestBodies[0].containsKey('daily_target_kcal'), isFalse);
      expect(requestBodies[0].containsKey('goal_calories'), isFalse);

      expect(requests[1].method, 'POST');
      expect(requests[1].url.path, '/goal/calories');
      expect(requestBodies[1], {'goal_calories': 2507.0});
    },
  );

  test(
    'saveGoalCalories posts goal calories as json with bearer token',
    () async {
      await AuthService.saveTokens(accessToken: 'access.jwt');

      AuthService.setApiClientForTesting(
        ApiClient(
          baseUrl: ApiConfig.baseUrl,
          defaultTimeout: ApiConfig.requestTimeout,
          accessTokenProvider: AuthService.getAccessToken,
          client: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/goal/calories');
            expect(request.headers['Content-Type'], 'application/json');
            expect(request.headers['Authorization'], 'Bearer access.jwt');
            expect(jsonDecode(request.body), {'goal_calories': 65.0});

            return http.Response(
              '{"code":6000,"success":true,"message":"목표 체중이 설정되었어요.","data":null}',
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      final result = await AuthService.saveGoalCalories(65.0);

      expect(result['success'], isTrue);
      expect(result['message'], '목표 체중이 설정되었어요.');
    },
  );
}
