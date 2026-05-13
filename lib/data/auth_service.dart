/*
  Auth API and token persistence helpers.

  - Email signup/signin: `/user/signup`, `/user/signin`
  - Profile update: `/user/profile`
  - Social login:
    1) Open `/auth/oauth/{provider}` in the browser
    2) Server redirects back to `howmanycals://auth?...`
    3) App stores the access token from the deep link

  Access tokens are stored in `shared_preferences`.
  Refresh uses the backend's HttpOnly-cookie contract by persisting the
  refresh cookie value when the backend returns `Set-Cookie`.
*/

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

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
  static const String baseUrl = 'http://howmanycals.online:8080';
  static const String oauthBasePath = '/auth/oauth';
  static const String refreshPath = '/auth/refresh';
  static const String _deepLinkScheme = 'howmanycals';
  static const String _deepLinkHost = 'auth';
  static const String _tokenKey = 'ocm_access_token';
  static const String _refreshCookieKey = 'ocm_refresh_cookie';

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
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshCookieKey);
  }

  static Uri getSocialLoginUri(SocialProvider provider) {
    return Uri.parse('$baseUrl$oauthBasePath/${provider.value}');
  }

  static bool isAuthCallback(Uri uri) {
    return uri.scheme == _deepLinkScheme && uri.host == _deepLinkHost;
  }

  static Future<Map<String, dynamic>> handleSocialCallback(Uri uri) async {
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

    await saveTokens(accessToken: accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await saveRefreshCookie('refreshToken=$refreshToken');
    }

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
      return {'success': false, 'message': 'No refresh session available.'};
    }

    try {
      final response = await http.post(
        Uri.parse('$baseUrl$refreshPath'),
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
          'message': decoded?['message'] ?? 'Token refreshed.',
        };
      }

      final code = decoded?['code'];
      if (code == 1004 || code == 1005) {
        await logout();
      }

      return {
        'success': false,
        'message': decoded?['message'] ?? 'Failed to refresh access token.',
      };
    } catch (_) {
      return {'success': false, 'message': 'Please check your network connection.'};
    }
  }

  static Future<http.Response> authorizedGet(String path) {
    return _authorizedRequest(
      (token) => http.get(
        Uri.parse('$baseUrl$path'),
        headers: {'Authorization': 'Bearer $token'},
      ),
    );
  }

  static Future<http.Response> authorizedPostJson({
    required String path,
    required Map<String, dynamic> body,
  }) {
    return _authorizedRequest(
      (token) => http.post(
        Uri.parse('$baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ),
    );
  }

  static Future<http.Response> authorizedPatchJson({
    required String path,
    required Map<String, dynamic> body,
  }) {
    return _authorizedRequest(
      (token) => http.patch(
        Uri.parse('$baseUrl$path'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ),
    );
  }

  static Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/user/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      return _handleResponse(response);
    } catch (_) {
      return {'success': false, 'message': 'Please check your network connection.'};
    }
  }

  static Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/user/signin'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );
      return _handleResponse(response);
    } catch (_) {
      return {'success': false, 'message': 'Please check your network connection.'};
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String nickname,
    required String gender,
    required int age,
    required int height,
    required int weight,
    required String goal,
    required double? goalWeight,
    required int? goalDurationWeeks,
    required String activityLevel,
    required List<String> dietInterests,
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
    if (age < 14 || age > 100) {
      return {'success': false, 'message': '나이는 14~100세로 입력해주세요.'};
    }

    try {
      final response = await authorizedPostJson(
        path: '/user/profile',
        body: {
          'nickname': trimmedNickname,
          'gender': gender,
          'age': age,
          'height': height,
          'weight': weight,
          'goal': goal,
          'goalWeight': goalWeight,
          'goalDurationWeeks': goalDurationWeeks,
          'activityLevel': activityLevel,
          'dietInterests': dietInterests,
        },
      );
      return _handleResponse(response);
    } catch (_) {
      return {'success': false, 'message': 'Please check your network connection.'};
    }
  }

  static Future<UserInfo?> fetchProfile() async {
    try {
      final response = await authorizedGet('/user/profile');
      debugPrint('[AuthService] fetchProfile statusCode=${response.statusCode}');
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
            _readDouble(payload, ['weight', 'currentWeight', 'current_weight']) ??
            0,
        goalWeight:
            _readDouble(payload, [
              'goalWeight',
              'goal_weight',
              'targetWeight',
              'target_weight',
              'weight',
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
        goal: (payload['goal'] as String?) ?? '건강한 식습관 만들기',
        goalDurationWeeks:
            _readInt(payload, ['goalDurationWeeks', 'goal_duration_weeks']),
        height: _readDouble(payload, ['height']) ?? 0,
        activityLevel: _activityLabel(
          _readString(payload, ['activityLevel', 'activity_level']) ?? '',
        ),
        gender: _genderLabel(_readString(payload, ['gender']) ?? ''),
        age: _readInt(payload, ['age']) ?? 0,
        dietInterests: _readStringList(
          payload,
          ['dietInterests', 'diet_interests', 'interests'],
        ),
        email: _readString(payload, ['email']) ?? '',
      );
    } catch (error) {
      debugPrint('[AuthService] fetchProfile error=$error');
      return null;
    }
  }

  static Future<http.Response> _authorizedRequest(
    Future<http.Response> Function(String token) send,
  ) async {
    final token = await getAccessToken();
    final response = await send(token ?? '');

    if (!_shouldRetryWithRefresh(response)) {
      return response;
    }

    final refreshed = await refreshAccessToken();
    if (refreshed['success'] != true) {
      return response;
    }

    final nextToken = await getAccessToken();
    return send(nextToken ?? '');
  }

  static Future<Map<String, dynamic>> _handleResponse(
    http.Response response,
  ) async {
    await _storeRefreshCookieFromHeaders(response.headers);
    debugPrint('[AuthService] statusCode=${response.statusCode}');
    debugPrint('[AuthService] responseBody=${response.body}');
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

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
      'message': decoded['message'] ?? '요청을 처리하지 못했어요.',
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
    if (cookie != null && cookie.startsWith('refreshToken=')) {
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
      'LOW' => '거의 움직이지 않음',
      'LIGHT' => '가벼운 활동',
      'MEDIUM' => '보통 활동',
      'HIGH' => '활동이 많은 편',
      'VERY_HIGH' => '매우 활동적',
      _ => raw.isEmpty ? '미설정' : raw,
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

  static bool _shouldRetryWithRefresh(http.Response response) {
    if (response.statusCode == 401) {
      return true;
    }

    final decoded = _tryDecodeBody(response.body);
    final code = decoded?['code'];
    return code == 1002 || code == 1004 || code == 1005;
  }
}
