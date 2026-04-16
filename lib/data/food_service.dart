// ─────────────────────────────────────────────────────────────────────────────
// FoodService  ·  AI 음식 이미지 분석 API 연동
//
// 흐름:
//   1. POST /food/analyze  → ai_log_id 취득 (202 Accepted)
//   2. GET  /food/analyze/{aiLogId}/subscribe  → SSE 이벤트 수신
//      └─ SSE 연결 실패 시: GET /food/analyze/{aiLogId} 폴링으로 폴백
// ─────────────────────────────────────────────────────────────────────────────
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'auth_service.dart';
import 'models.dart';
import 'package:http_parser/http_parser.dart';

class FoodService {
  // ── 1단계: 이미지 업로드 → ai_log_id 취득 ─────────────────────────────────
  /// POST /food/analyze
  /// 성공 시 { 'success': true, 'aiLogId': int } 반환
  /// 실패 시 { 'success': false, 'message': String } 반환
  static Future<Map<String, dynamic>> uploadFoodImage(File imageFile) async {
    try {
      debugPrint('🔵 [FoodService] uploadFoodImage 시작');
      debugPrint('🔵 [FoodService] 파일 경로: ${imageFile.path}');
      debugPrint('🔵 [FoodService] 파일 존재: ${await imageFile.exists()}');
      debugPrint('🔵 [FoodService] 파일 크기: ${await imageFile.length()} bytes');

      final token = await AuthService.getAccessToken();
      debugPrint('🔵 [FoodService] 토큰: ${token?.substring(0, 20) ?? "NULL"}...');

      final uri = Uri.parse('${AuthService.baseUrl}/food/analyze');
      debugPrint('🔵 [FoodService] 요청 URL: $uri');

      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
          contentType: MediaType('image', 'jpeg'),
        ));
      debugPrint('🔵 [FoodService] MultipartRequest 생성 완료, send() 호출...');

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      debugPrint('🔵 [FoodService] send() 완료, statusCode: ${streamed.statusCode}');

      final response = await http.Response.fromStream(streamed);
      debugPrint('🔵 [FoodService] 응답 body: ${response.body}');

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      // 202 Accepted + success:true
      if ((response.statusCode == 202 || response.statusCode == 200) &&
          decoded['success'] == true) {
        final data = decoded['data'] as Map<String, dynamic>;
        final aiLogId = (data['ai_log_id'] as num).toInt();
        debugPrint('🟢 [FoodService] 업로드 성공! aiLogId: $aiLogId');
        return {'success': true, 'aiLogId': aiLogId};
      } else {
        debugPrint('🔴 [FoodService] 업로드 실패: ${decoded['message']}');
        return {
          'success': false,
          'message': decoded['message'] ?? '이미지 업로드에 실패했어요.',
        };
      }
    } on TimeoutException {
      debugPrint('🔴 [FoodService] 타임아웃 발생 (30초 초과)');
      return {'success': false, 'message': '서버 응답이 너무 늦어요. 잠시 후 다시 시도해주세요.'};
    } catch (e) {
      debugPrint('🔴 [FoodService] 예외 발생: $e');
      return {'success': false, 'message': '네트워크 오류가 발생했습니다.'};
    }
  }

  // ── 2단계-A: SSE 구독으로 결과 수신 ────────────────────────────────────────
  /// GET /food/analyze/{aiLogId}/subscribe
  /// 성공 시 `List<AiResult>` 반환 (candidates 파싱)
  /// 실패 시 null 반환 → 폴링으로 폴백
  static Future<List<AiResult>?> subscribeAnalysisResult(int aiLogId) async {
    try {
      final token = await AuthService.getAccessToken();
      final uri = Uri.parse(
        '${AuthService.baseUrl}/food/analyze/$aiLogId/subscribe',
      );

      final request = http.Request('GET', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..headers['Accept'] = 'text/event-stream'
        ..headers['Cache-Control'] = 'no-cache';

      // SSE 연결 (서버 최대 3분 유지 명세 반영, 70초 후 폴링으로 폴백)
      final client = http.Client();
      try {
        final streamed = await client
            .send(request)
            .timeout(const Duration(seconds: 10)); // 연결 자체 실패는 빠르게 감지

        // 스트림이 열리기 전 에러(인증 실패 등)는 JSON으로 응답됨
        if (streamed.statusCode != 200) {
          client.close();
          return null;
        }

        final completer = Completer<List<AiResult>?>();
        StringBuffer buffer = StringBuffer();

        late StreamSubscription<List<int>> sub;
        sub = streamed.stream.listen(
          (chunk) {
            final text = utf8.decode(chunk);
            buffer.write(text);
            final raw = buffer.toString();

            // SSE 이벤트 파싱: "event: analysis-complete\ndata: {...}\n\n"
            final lines = raw.split('\n');
            String? eventName;
            for (final line in lines) {
              if (line.startsWith('event:')) {
                eventName = line.substring('event:'.length).trim();
              } else if (line.startsWith('data:') &&
                  eventName == 'analysis-complete') {
                final jsonStr = line.substring('data:'.length).trim();
                try {
                  final data = jsonDecode(jsonStr) as Map<String, dynamic>;
                  final results = _parseCandidates(data);
                  if (!completer.isCompleted) {
                    completer.complete(results);
                    sub.cancel();
                    client.close();
                  }
                } catch (_) {
                  // JSON 파싱 실패 시 무시하고 계속 수신
                }
              }
            }
          },
          onDone: () {
            if (!completer.isCompleted) completer.complete(null);
            client.close();
          },
          onError: (_) {
            if (!completer.isCompleted) completer.complete(null);
            client.close();
          },
          cancelOnError: true,
        );

        return await completer.future
            .timeout(const Duration(seconds: 70), onTimeout: () {
          sub.cancel();
          client.close();
          return null; // 시간 초과 시 폴링으로 폴백
        });
      } catch (_) {
        client.close();
        return null;
      }
    } catch (_) {
      return null;
    }
  }

  // ── 2단계-B: 폴링으로 결과 조회 ────────────────────────────────────────────
  /// GET /food/analyze/{aiLogId}
  /// PROCESSING 상태면 2초 간격으로 최대 90초 재시도
  /// 성공 시 `List<AiResult>`, 실패 시 null
  static Future<List<AiResult>?> pollAnalysisResult(int aiLogId) async {
    const maxWaitSecs = 60; // 최대 60초 대기
    const intervalSecs = 3;
    int elapsed = 0;

    while (elapsed < maxWaitSecs) {
      final result = await _fetchAnalysisResult(aiLogId);
      if (result != null) return result; // SUCCESS 또는 시스템 에러(빈리스트)
      await Future.delayed(const Duration(seconds: intervalSecs));
      elapsed += intervalSecs;
    }
    return null;
  }

  /// 단일 GET /food/analyze/{aiLogId} 호출
  /// PROCESSING이면 null 반환 (재시도 신호)
  /// SUCCESS면 `List<AiResult>` 반환
  static Future<List<AiResult>?> _fetchAnalysisResult(int aiLogId) async {
    try {
      final token = await AuthService.getAccessToken();
      final uri = Uri.parse('${AuthService.baseUrl}/food/analyze/$aiLogId');
      final response = await http.get(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      // 서버 에러응답(에러코드 3xxx 등) 시 빈 리스트로 즉시 종료
      if (decoded['success'] != true) return [];

      final data = decoded['data'] as Map<String, dynamic>;
      final status = data['analysis_status'] as String?;

      if (status == 'SUCCESS') {
        return _parseCandidates(data);
      }
      if (status == 'FAILED' || status == 'CANCELED') {
        return []; // 실패/취소 시용 모든 재시도 없이 즉시 종료
      }
      // PROCESSING → null 반환 → 재시도
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── 최종 진입점: 이미지 업로드 후 SSE → 폴링 순으로 결과 획득 ─────────────
  /// camera_screen에서 호출하는 메인 함수
  /// 성공: `{ 'success': true, 'data': List<AiResult> }`
  /// 실패: `{ 'success': false, 'message': String }`
  static Future<Map<String, dynamic>> analyzeFoodImage(File imageFile) async {
    // 1단계: 이미지 업로드
    final uploadResult = await uploadFoodImage(imageFile);
    if (uploadResult['success'] != true) {
      return uploadResult; // 업로드 실패
    }
    final int aiLogId = uploadResult['aiLogId'] as int;

    // 2단계-A: SSE 구독 시도
    List<AiResult>? results = await subscribeAnalysisResult(aiLogId);

    // SSE 실패 시 2단계-B: 폴링 폴백
    results ??= await pollAnalysisResult(aiLogId);

    if (results == null) {
      return {'success': false, 'message': '분석 결과를 받아오지 못했어요. 잠시 후 다시 시도해주세요.'};
    }
    if (results.isEmpty) {
      return {'success': false, 'message': '음식 분석에 실패했어요.'};
    }

    return {'success': true, 'data': results};
  }

  // ── 헬퍼: candidates 파싱 ─────────────────────────────────────────────────
  static List<AiResult> _parseCandidates(Map<String, dynamic> data) {
    final candidatesJson = data['candidates'] as List<dynamic>? ?? [];
    return candidatesJson
        .map((c) => AiResult.fromJson(c as Map<String, dynamic>))
        .toList();
  }
}
