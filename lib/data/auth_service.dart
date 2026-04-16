import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // TODO: 실제 서버 주소가 확정되면 여기에 반영하세요.
  static const String baseUrl = 'http://ec2-3-26-148-236.ap-southeast-2.compute.amazonaws.com:8080';
  static const String _tokenKey = 'ocm_access_token';

  /// 저장된 토큰을 가져옵니다.
  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// 토큰을 지우고 로그아웃 처리합니다.
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  /// 공통 API 응답 처리 로직
  // ignore: unused_element
  static Future<Map<String, dynamic>> _handleResponse(
    http.Response response,
  ) async {
    final decoded = jsonDecode(response.body) as Map<String, dynamic>;

    // 만약 HTTP 상태 코드가 200이 아니더라도 명세상 에러 처리를 success 필드로 할 수 있음.
    if (decoded['success'] == true && decoded['data'] != null) {
      final data = decoded['data'] as Map<String, dynamic>;
      if (data.containsKey('accessToken')) {
        final token = data['accessToken'] as String;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_tokenKey, token);
      }
      return {'success': true, 'message': decoded['message']};
    } else {
      // 에러 메시지 추출
      return {
        'success': false,
        'message': decoded['message'] ?? '알 수 없는 오류가 발생했습니다.',
      };
    }
  }

  /// 회원가입
  static Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
  }) async {
    
    // TODO: 서버 연동 시 아래 주석을 풀고 사용하세요. (제시해주신 명세서 완벽 반영)
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/user/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );
      
      return await _handleResponse(response); // statusCode 200 처리 및 accessToken 보관 포함
    } catch (e) {
      return {'success': false, 'message': '네트워크 오류가 발생했습니다.'};
    }
    

    // --- 임시 목업(Mock) 구역 ---
    // 0.8초 대기 후 무조건 성공 반환
    // await Future.delayed(const Duration(milliseconds: 800));
    // try {
    //   final prefs = await SharedPreferences.getInstance();
    //   await prefs.setString(_tokenKey, 'mock_token');
    // } catch (_) {
    //   // SharedPreferences 오류가 나도 무시하고 진행되게 함
    // }
    // return {'success': true, 'message': '회원가입에 성공했어요.'};
  }

  /// 로그인
  static Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    // TODO: 서버 연동 시 아래 주석을 풀고 사용하세요. (제시해주신 명세서 완벽 반영)
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/user/signin'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      return await _handleResponse(response); // statusCode 200 처리 및 accessToken 보관 포함
    } catch (e) {
      return {'success': false, 'message': '네트워크 오류가 발생했습니다.'};
    }

    // --- 임시 목업(Mock) 구역 ---
    /*
    // 0.8초 대기 후 무조건 성공 반환
    await Future.delayed(const Duration(milliseconds: 800));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, 'mock_token');
    } catch (_) {
      // SharedPreferences 오류가 나도 무시하고 진행되게 함
    }
    return {'success': true, 'message': '로그인에 성공했어요.'};
    */
  }

  /// 프로필 입력/수정
  static Future<Map<String, dynamic>> updateProfile({
    required String nickname,
    required String gender,
    required int height,
    required int weight,
    required String activityLevel,
  }) async {
    // --- 클라이언트 측 사전 유효성 검사 (명세서 400 에러 사전 방지) ---
    final trimmedNickname = nickname.trim();
    if (trimmedNickname.isEmpty) {
      return {'success': false, 'message': '닉네임은 비워둘 수 없어요.'};
    }
    if (trimmedNickname.length < 2 || trimmedNickname.length > 12) {
      return {'success': false, 'message': '닉네임은 2~12자로 설정해주세요.'};
    }
    if (height < 50) {
      return {'success': false, 'message': '키는 50cm 이상으로 입력해주세요.'};
    }
    if (height > 230) {
      return {'success': false, 'message': '키는 230cm 이하로 입력해주세요.'};
    }
    if (weight < 20) {
      return {'success': false, 'message': '체중은 20kg 이상으로 입력해주세요.'};
    }
    if (weight > 300) {
      return {'success': false, 'message': '체중은 300kg 이하로 입력해주세요.'};
    }

    // TODO: 서버 연동 시 아래 주석을 풀고 사용하세요. (제시해주신 명세서 완벽 반영)
    try {
      final token = await getAccessToken();
      final response = await http.post(
        Uri.parse('$baseUrl/user/profile'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'nickname': trimmedNickname,
          'gender': gender,
          'height': height,
          'weight': weight,
          'activityLevel': activityLevel,
        }),
      );

      return await _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': '네트워크 오류가 발생했습니다.'};
    }

    // --- 임시 목업(Mock) 구역 ---
    /*
    await Future.delayed(const Duration(milliseconds: 800));
    
    // (더미 테스트) 만약 닉네임이 '테스트'라면 중복 에러 발생 시뮬레이션
    if (trimmedNickname == '테스트') {
      return {'success': false, 'message': '이미 사용 중인 닉네임이에요.'}; // 1013 에러 모의
    }

    return {'success': true, 'message': '추가 정보 입력에 성공했어요.'}; // 1009 성공 모의
    */
  }
}
