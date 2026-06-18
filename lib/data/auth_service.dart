// File description: Service layer for authentication and profile session work. It handles login, signup,
// token storage, session restoration, profile loading, and logout behavior.

/*
  Auth API and token persistence helpers.

  - Email signup/signin: `/user/signup`, `/user/signin`
  - Profile update: `/user/profile`
  - Social login:
    1) Open `/auth/oauth/{provider}` in the browser
    2) Server redirects back to `howmanycals://auth?...`
    3) App stores the access and refresh tokens from the deep link

  Access tokens are stored in `shared_preferences`.
  Refresh uses the backend's cookie contract. Email login can persist the
  backend's `Set-Cookie`, and social login stores the deep-link refresh token
  as the same cookie pair used by `/auth/refresh`.
*/

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_config.dart';
import '../core/config/api_endpoints.dart';
import '../core/network/api_client.dart';
import 'models.dart';

enum SocialProvider {
  kakao('kakao', 'Kakao'),
  google('google', 'Google'),
  naver('naver', 'Naver');

  final String value;
  final String label;

  const SocialProvider(this.value, this.label);
}

class AuthService {
  static const String baseUrl = ApiConfig.baseUrl;
  static const String oauthBasePath = ApiEndpoints.authOauthBase;
  static const String refreshPath = ApiEndpoints.authRefresh;
  static const Duration _requestTimeout = ApiConfig.requestTimeout;
  static const String _deepLinkScheme = 'howmanycals';
  static const String _deepLinkHost = 'auth';
  static const String _tokenKey = 'ocm_access_token';
  static const String _refreshCookieKey = 'ocm_refresh_cookie';
  static const String _refreshCookieName = 'refreshToken';
  static const String _handledAuthCallbacksKey = 'ocm_handled_auth_callbacks';
  static const String _signedOutAccessTokensKey =
      'ocm_signed_out_access_tokens';
  static const int _maxRememberedCallbackFingerprints = 8;

  static ApiClient _apiClient = _createApiClient();

  static ApiClient _createApiClient() {
    return ApiClient(
      baseUrl: baseUrl,
      defaultTimeout: _requestTimeout,
      accessTokenProvider: getAccessToken,
      refreshSession: () async =>
          (await refreshAccessToken())['success'] == true,
    );
  }

  @visibleForTesting
  static void setApiClientForTesting(ApiClient apiClient) {
    _apiClient = apiClient;
  }

  @visibleForTesting
  static void resetApiClientForTesting() {
    _apiClient = _createApiClient();
  }

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  static Future<String?> getRefreshCookie() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_refreshCookieKey);
  }

  static Future<void> saveTokens({required String accessToken}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, accessToken);
  }

  static Future<void> saveRefreshCookie(String cookie) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_refreshCookieKey, cookie);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final accessToken = prefs.getString(_tokenKey);
    if (accessToken != null && accessToken.isNotEmpty) {
      await _rememberFingerprint(
        prefs,
        _signedOutAccessTokensKey,
        _fingerprint(accessToken),
      );
    }
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshCookieKey);
  }

  static Uri getSocialLoginUri(SocialProvider provider) {
    return _apiClient.resolve(ApiEndpoints.authOauth(provider.value));
  }

  static Uri resolveApiUri(String path) {
    return _apiClient.resolve(path);
  }

  static bool isAuthCallback(Uri uri) {
    return uri.scheme == _deepLinkScheme && uri.host == _deepLinkHost;
  }

  static Future<Map<String, dynamic>> handleSocialCallback(
    Uri uri, {
    bool fromInitialLink = false,
  }) async {
    if (!isAuthCallback(uri)) {
      return {'success': false, 'message': 'Unsupported auth callback.'};
    }

    final accessToken = uri.queryParameters['accessToken'];
    final refreshToken = uri.queryParameters['refreshToken'];

    if (accessToken == null || accessToken.isEmpty) {
      return {
        'success': false,
        'message': 'Missing access token from social login callback.',
      };
    }
    if (refreshToken == null || refreshToken.isEmpty) {
      return {
        'success': false,
        'message': 'Missing refresh token from social login callback.',
      };
    }

    final prefs = await SharedPreferences.getInstance();
    final callbackFingerprint = _authCallbackFingerprint(
      accessToken,
      refreshToken,
    );
    if (_wasFingerprintRemembered(
      prefs,
      _handledAuthCallbacksKey,
      callbackFingerprint,
    )) {
      return {
        'success': false,
        'code': 'duplicate_callback',
        'message': 'This auth callback was already handled.',
      };
    }

    if (fromInitialLink &&
        _wasFingerprintRemembered(
          prefs,
          _signedOutAccessTokensKey,
          _fingerprint(accessToken),
        )) {
      return {
        'success': false,
        'code': 'signed_out_callback',
        'message': 'Ignoring an old auth callback from a signed-out session.',
      };
    }

    await saveTokens(accessToken: accessToken);
    await saveRefreshCookie('$_refreshCookieName=$refreshToken');
    await _rememberFingerprint(
      prefs,
      _handledAuthCallbacksKey,
      callbackFingerprint,
    );

    return {'success': true, 'message': 'Social login completed.'};
  }

  static bool hasCompletedProfile(UserInfo? profile) {
    if (profile == null) {
      return false;
    }

    return profile.nickname.trim().isNotEmpty &&
        profile.nickname != '사용자' &&
        profile.currentWeight > 0 &&
        profile.height > 0 &&
        profile.age > 0 &&
        profile.goal.trim().isNotEmpty &&
        profile.gender != '미설정' &&
        profile.activityLevel != '미설정';
  }

  static Future<bool> restoreSession() async {
    final accessToken = await getAccessToken();
    if (accessToken != null && accessToken.isNotEmpty) {
      return true;
    }

    final refreshCookie = await getRefreshCookie();
    if (refreshCookie == null || refreshCookie.isEmpty) {
      return false;
    }

    final result = await refreshAccessToken();
    return result['success'] == true;
  }

  static Future<Map<String, dynamic>> refreshAccessToken() async {
    final refreshCookie = await getRefreshCookie();
    if (refreshCookie == null || refreshCookie.isEmpty) {
      await logout();
      return {
        'success': false,
        'code': 1002,
        'message': 'No refresh session available.',
        'data': null,
      };
    }

    try {
      debugPrint('[AuthService] POST $baseUrl$refreshPath');
      final response = await _apiClient.post(
        ApiEndpoints.authRefresh,
        headers: {'Cookie': refreshCookie},
      );

      await _storeRefreshCookieFromHeaders(response.headers);

      final decoded = _tryDecodeBody(response.body);
      final data = decoded?['data'];
      final accessToken = data is Map<String, dynamic>
          ? data['accessToken'] as String?
          : null;

      if (decoded?['success'] == true &&
          accessToken != null &&
          accessToken.isNotEmpty) {
        await saveTokens(accessToken: accessToken);
        return {
          'success': true,
          'code': decoded?['code'] ?? response.statusCode,
          'message': decoded?['message'] ?? 'Token refreshed.',
          'data': decoded?['data'],
        };
      }

      final code = decoded?['code'];
      if (code == 1004 || code == 1005) {
        await logout();
      }

      return {
        'success': false,
        'code': code ?? response.statusCode,
        'message': decoded?['message'] ?? 'Failed to refresh access token.',
        'data': decoded?['data'],
      };
    } catch (error) {
      return _networkFailure('refreshAccessToken', error);
    }
  }

  static Future<http.Response> authorizedGet(String path) {
    return _apiClient.get(path, authorized: true);
  }

  static Future<http.Response> authorizedPostJson({
    required String path,
    required Map<String, dynamic> body,
  }) {
    return _apiClient.postJson(path, body: body, authorized: true);
  }

  static Future<http.Response> authorizedPatchJson({
    required String path,
    required Map<String, dynamic> body,
  }) {
    return _apiClient.patchJson(path, body: body, authorized: true);
  }

  static Future<http.Response> authorizedDelete(String path) {
    return _apiClient.delete(path, authorized: true);
  }

  static Future<http.StreamedResponse> authorizedMultipart({
    required String path,
    required Future<http.MultipartRequest> Function(
      Uri uri,
      Map<String, String> headers,
    )
    createRequest,
    Duration? timeout,
  }) {
    return _apiClient.sendMultipart(
      path,
      createRequest: createRequest,
      authorized: true,
      timeout: timeout,
    );
  }

  static Future<http.StreamedResponse> authorizedRequest({
    required String path,
    required Future<http.Request> Function(Uri uri, Map<String, String> headers)
    createRequest,
    http.Client? client,
    Duration? timeout,
  }) {
    return _apiClient.sendRequest(
      path,
      createRequest: createRequest,
      client: client,
      authorized: true,
      timeout: timeout,
    );
  }

  static Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint(
        '[AuthService] POST $baseUrl${ApiEndpoints.userSignUp} email=$email',
      );
      final response = await _apiClient.postJson(
        ApiEndpoints.userSignUp,
        body: {'email': email, 'password': password},
      );
      return _handleResponse(response);
    } catch (error) {
      return _networkFailure('signUp', error);
    }
  }

  static Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      debugPrint(
        '[AuthService] POST $baseUrl${ApiEndpoints.userSignIn} email=$email',
      );
      final response = await _apiClient.postJson(
        ApiEndpoints.userSignIn,
        body: {'email': email, 'password': password},
      );
      return _handleResponse(response);
    } catch (error) {
      return _networkFailure('signIn', error);
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String nickname,
    required String gender,
    required int age,
    required int height,
    required int weight,
    required String goalType,
    required String activityLevel,
  }) async {
    final trimmedNickname = nickname.trim();
    if (trimmedNickname.length < 2 || trimmedNickname.length > 12) {
      return {'success': false, 'message': '닉네임은 2~12자로 입력해주세요.'};
    }
    if (height < 50 || height > 230) {
      return {'success': false, 'message': '키는 50~230cm로 입력해주세요.'};
    }
    if (weight < 20 || weight > 300) {
      return {'success': false, 'message': '체중은 20~300kg로 입력해주세요.'};
    }
    if (age < 1 || age > 120) {
      return {'success': false, 'message': '나이는 1~120세로 입력해주세요.'};
    }

    final normalizedGoalType = _goalTypeApiValue(goalType);
    if (normalizedGoalType.isEmpty) {
      return {'success': false, 'message': '목표를 선택해주세요.'};
    }

    final dailyTargetKcal = _calculateDailyTargetKcal(
      gender: gender,
      age: age,
      height: height,
      weight: weight,
      goalType: normalizedGoalType,
      activityLevel: activityLevel,
    );

    try {
      final response = await authorizedPatchJson(
        path: ApiEndpoints.userProfile,
        body: {
          'nickname': trimmedNickname,
          'gender': gender,
          'age': age,
          'height': height,
          'weight': weight,
          'goalType': normalizedGoalType,
          'activityLevel': activityLevel,
        },
      );
      final profileResult = await _handleResponse(response);
      if (profileResult['success'] != true) return profileResult;

      final caloriesResult = await saveGoalCalories(dailyTargetKcal);
      if (caloriesResult['success'] != true) return caloriesResult;

      return profileResult;
    } catch (error) {
      return _networkFailure('updateProfile', error);
    }
  }

  static Future<Map<String, dynamic>> saveGoalCalories(num goalCalories) async {
    if (goalCalories <= 0) {
      return {'success': false, 'message': '목표 칼로리를 입력해주세요.'};
    }

    try {
      final response = await authorizedPostJson(
        path: ApiEndpoints.goalCalories,
        body: {'goal_calories': goalCalories.toDouble()},
      ).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (error) {
      return _networkFailure('saveGoalCalories', error);
    }
  }

  static Future<UserInfo?> fetchProfile() async {
    try {
      final response = await authorizedGet(ApiEndpoints.userProfile);
      debugPrint(
        '[AuthService] fetchProfile statusCode=${response.statusCode}',
      );
      debugPrint('[AuthService] fetchProfile body=${response.body}');

      final decoded = _tryDecodeBody(response.body);
      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded?['success'] == false) {
        return null;
      }

      final data = decoded?['data'];
      final payload = data is Map<String, dynamic> ? data : decoded;
      if (payload is! Map<String, dynamic>) {
        return null;
      }
      if (!_hasAnyProfileField(payload)) {
        return null;
      }

      return UserInfo(
        nickname: (payload['nickname'] as String?)?.trim().isNotEmpty == true
            ? (payload['nickname'] as String).trim()
            : '사용자',
        currentWeight:
            _readDouble(payload, [
              'weight',
              'currentWeight',
              'current_weight',
            ]) ??
            0,
        goalWeight:
            _readDouble(payload, [
              'goalWeight',
              'goal_weight',
              'targetWeight',
              'target_weight',
            ]) ??
            0,
        dailyTargetKcal:
            _readInt(payload, [
              'dailyTargetKcal',
              'daily_target_kcal',
              'targetKcal',
              'target_kcal',
              'dailyKcal',
            ]) ??
            0,
        goal: _goalLabel(
          _readString(payload, ['goalType', 'goal_type', 'goal']) ?? '',
        ),
        goalDurationWeeks: _readInt(payload, [
          'goalDurationWeeks',
          'goal_duration_weeks',
        ]),
        height: _readDouble(payload, ['height']) ?? 0,
        activityLevel: _activityLabel(
          _readString(payload, ['activityLevel', 'activity_level']) ?? '',
        ),
        gender: _genderLabel(_readString(payload, ['gender']) ?? ''),
        age: _readInt(payload, ['age']) ?? 0,
        dietInterests: _readStringList(payload, [
          'dietInterests',
          'diet_interests',
          'interests',
        ]),
        email: _readString(payload, ['email']) ?? '',
        totalRecordDays:
            _readInt(payload, [
              'totalRecordDays',
              'total_record_days',
              'recordDays',
              'record_days',
            ]) ??
            0,
        totalGoalAchievedDays:
            _readInt(payload, [
              'totalGoalAchievedDays',
              'total_goal_achieved_days',
              'goalAchievedDays',
              'goal_achieved_days',
            ]) ??
            0,
        currentGoalStreakDays: _readInt(payload, [
          'currentGoalStreakDays',
          'current_goal_streak_days',
          'currentStreakDays',
          'current_streak_days',
          'goalStreakDays',
          'goal_streak_days',
        ]),
        maxGoalStreakDays: _readInt(payload, [
          'maxGoalStreakDays',
          'max_goal_streak_days',
          'maxStreakDays',
          'max_streak_days',
          'longestGoalStreakDays',
          'longest_goal_streak_days',
        ]),
      );
    } catch (error) {
      debugPrint('[AuthService] fetchProfile error=$error');
      return null;
    }
  }

  static Future<Map<String, dynamic>> _handleResponse(
    http.Response response,
  ) async {
    await _storeRefreshCookieFromHeaders(response.headers);
    debugPrint('[AuthService] statusCode=${response.statusCode}');
    debugPrint('[AuthService] responseBody=${response.body}');
    final decoded = _tryDecodeBody(response.body);
    if (decoded == null) {
      return {
        'success': false,
        'code': 'invalid_response',
        'message': 'Server returned an invalid response.',
      };
    }

    if (decoded['success'] == true) {
      final data = decoded['data'];
      if (data is Map<String, dynamic> && data['accessToken'] is String) {
        await saveTokens(accessToken: data['accessToken'] as String);
      }
      debugPrint(
        '[AuthService] success message=${decoded['message'] ?? '요청이 완료되었어요.'}',
      );
      return {'success': true, 'message': decoded['message'] ?? '요청이 완료되었어요.'};
    }

    debugPrint(
      '[AuthService] failure message=${decoded['message'] ?? '요청을 처리하지 못했어요.'}',
    );
    return {
      'success': false,
      'code': decoded['code'] ?? response.statusCode,
      'message': decoded['message'] ?? '요청을 처리하지 못했어요.',
    };
  }

  static Map<String, dynamic> _networkFailure(String action, Object error) {
    debugPrint('[AuthService] $action network error=$error');
    return {
      'success': false,
      'code': 'network_error',
      'message':
          'Server connection failed. Please check whether the backend is reachable.',
    };
  }

  static Future<void> _storeRefreshCookieFromHeaders(
    Map<String, String> headers,
  ) async {
    final rawCookie = headers['set-cookie'];
    if (rawCookie == null || rawCookie.isEmpty) {
      return;
    }

    final cookie = _extractCookiePair(rawCookie);
    if (cookie != null && _isRefreshCookie(cookie)) {
      await saveRefreshCookie(cookie);
    }
  }

  static String? _extractCookiePair(String headerValue) {
    final firstPart = headerValue.split(';').first.trim();
    if (!firstPart.contains('=')) {
      return null;
    }
    return firstPart;
  }

  static bool _isRefreshCookie(String cookie) {
    return cookie.toLowerCase().startsWith(
      '${_refreshCookieName.toLowerCase()}=',
    );
  }

  static String _authCallbackFingerprint(
    String accessToken,
    String? refreshToken,
  ) {
    return _fingerprint('$accessToken|${refreshToken ?? ''}');
  }

  static Future<void> _rememberFingerprint(
    SharedPreferences prefs,
    String key,
    String fingerprint,
  ) async {
    final fingerprints = prefs.getStringList(key) ?? const <String>[];
    final next = <String>[
      fingerprint,
      for (final existing in fingerprints)
        if (existing != fingerprint) existing,
    ];
    await prefs.setStringList(
      key,
      next.take(_maxRememberedCallbackFingerprints).toList(),
    );
  }

  static bool _wasFingerprintRemembered(
    SharedPreferences prefs,
    String key,
    String fingerprint,
  ) {
    return prefs.getStringList(key)?.contains(fingerprint) ?? false;
  }

  static String _fingerprint(String value) {
    var hash = 0x811c9dc5;
    for (final codeUnit in value.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  static Map<String, dynamic>? _tryDecodeBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return null;
  }

  static double? _readDouble(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) {
        return value.toDouble();
      }
      if (value is String) {
        final parsed = double.tryParse(value);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  static int? _readInt(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) {
        return value.toInt();
      }
      if (value is String) {
        final parsed = int.tryParse(value);
        if (parsed != null) {
          return parsed;
        }
      }
    }
    return null;
  }

  static bool _hasAnyProfileField(Map<String, dynamic> data) {
    const keys = [
      'nickname',
      'weight',
      'currentWeight',
      'current_weight',
      'height',
      'age',
      'goalType',
      'goal_type',
      'goal',
      'gender',
      'activityLevel',
      'activity_level',
      'email',
    ];
    return keys.any(data.containsKey);
  }

  static String? _readString(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
      if (value is num) {
        return value.toString();
      }
    }
    return null;
  }

  static String _activityLabel(String raw) {
    return switch (raw) {
      'MIN' => '거의 움직이지 않음',
      'LOW' => '가벼운 활동',
      'MEDIUM' => '보통 활동',
      'HIGH' => '활동이 많은 편',
      'MAX' => '매우 활동적',
      _ => raw.isEmpty ? '미설정' : raw,
    };
  }

  static int _calculateDailyTargetKcal({
    required String gender,
    required int age,
    required int height,
    required int weight,
    required String goalType,
    required String activityLevel,
  }) {
    final isFemale = gender.trim().toUpperCase() == 'FEMALE';
    final bmr = 10 * weight + 6.25 * height - 5 * age + (isFemale ? -161 : 5);
    final tdee = bmr * _activityMultiplier(activityLevel);
    final adjusted = switch (goalType.trim().toUpperCase()) {
      'DIET' => tdee - 400,
      'BULK' => tdee + 300,
      _ => tdee,
    };

    return adjusted.clamp(1200, 5000).round();
  }

  static double _activityMultiplier(String raw) {
    return switch (raw.trim().toUpperCase()) {
      'MIN' => 1.2,
      'LOW' => 1.375,
      'MEDIUM' => 1.55,
      'HIGH' => 1.725,
      'MAX' => 1.9,
      _ => 1.55,
    };
  }

  static String _goalTypeApiValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    return switch (normalized) {
      'DIET' => 'DIET',
      'MAINTAIN' => 'MAINTAIN',
      'BULK' => 'BULK',
      'HABIT' => 'HABIT',
      _ when raw.contains('감량') => 'DIET',
      _ when raw.contains('유지') => 'MAINTAIN',
      _ when raw.contains('증량') => 'BULK',
      _ when raw.contains('습관') => 'HABIT',
      _ => '',
    };
  }

  static String _goalLabel(String raw) {
    return switch (_goalTypeApiValue(raw)) {
      'DIET' => '체중 감량',
      'MAINTAIN' => '체중 유지',
      'BULK' => '체중 증량',
      'HABIT' => '건강한 식습관 만들기',
      _ => raw.isEmpty ? '건강한 식습관 만들기' : raw,
    };
  }

  static String _genderLabel(String raw) {
    return switch (raw) {
      'MALE' => '남성',
      'FEMALE' => '여성',
      _ => raw.isEmpty ? '미설정' : raw,
    };
  }

  static List<String> _readStringList(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key];
      if (value is List) {
        return value.map((item) => item.toString()).toList();
      }
      if (value is String && value.trim().isNotEmpty) {
        return value
            .split(',')
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toList();
      }
    }
    return const [];
  }
}
