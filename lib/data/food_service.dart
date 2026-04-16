// ignore_for_file: unused_import
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'models.dart';

class FoodService {
  /// AI 음식 분석 (이미지 업로드)
  static Future<Map<String, dynamic>> analyzeFoodImage(File imageFile) async {
    
    // TODO: 서버 연동 시 아래 코드를 활성화하세요.
    // 주의사항: Flutter 앱은 AI 서버를 직접 호출할 수 없습니다 (Webhook 콜백을 앱이 받을 수 없기 때문입니다).
    // 따라서 앱은 반드시 메인 백엔드(Spring) 서버에 이미지를 전송(Multipart)해야 하며,
    // 메인 서버가 AI 서버와 통신(비동기)한 후 최종 결과를 앱에 전달해 주어야 합니다.
    try {
      final token = await AuthService.getAccessToken(); // 메인 서버 통신용 Bearer 토큰
      final uri = Uri.parse('${AuthService.baseUrl}/api/food/analyze');
      
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath('image', imageFile.path));
        
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      
      if (response.statusCode == 200 && decoded['success'] == true) {
        final List<dynamic> resultsJson = decoded['data']['results'];
        final aiResults = resultsJson.map((json) => AiResult(
          id: DateTime.now().millisecondsSinceEpoch, // 임시 ID
          foodName: json['foodName'],
          confidence: json['confidence'],
          serving: json['serving'],
          kcal: json['kcal'],
          isTopResult: json['confidence'] >= 90, // 예시 로직
        )).toList();
        
        return {'success': true, 'data': aiResults};
      } else {
        return {'success': false, 'message': decoded['message'] ?? '분석 실패'};
      }
    } catch (e) {
      return {'success': false, 'message': '네트워크 오류가 발생했습니다.'};
    }
    

    // --- 임시 목업(Mock) 구역 ---
    // await Future.delayed(const Duration(milliseconds: 1500));
    
    // // 명세에 작성된 예시 데이터 전달
    // final mockResults = [
    //   AiResult(id: 1, foodName: '제육볶음', confidence: 98, serving: '1인분', kcal: 450, isTopResult: true),
    //   AiResult(id: 2, foodName: '오징어볶음', confidence: 85, serving: '1인분', kcal: 410, isTopResult: false),
    // ];
    
    // return {'success': true, 'data': mockResults};
  }
}
