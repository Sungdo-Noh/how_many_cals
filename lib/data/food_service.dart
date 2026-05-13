/*
  음식 이미지 분석(AI) API와 통신하는 서비스입니다.

  화면에서 하는 일(요약):
  - CameraScreen에서 촬영/선택한 이미지를 서버로 업로드합니다.
  - 서버가 비동기로 분석을 진행하므로, 결과를 SSE(subscribe) 또는 polling으로 받아옵니다.

  주요 엔드포인트:
  - POST `/food/analyze` (multipart 이미지 업로드)
  - GET  `/food/analyze/{aiLogId}/subscribe` (SSE: analysis-complete 이벤트 수신)
  - GET  `/food/analyze/{aiLogId}` (폴링)
*/

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'auth_service.dart';
import 'models.dart';

/// 음식 이미지 분석 관련 API를 호출하는 서비스 클래스.
class FoodService {
  static Future<Map<String, dynamic>> uploadFoodImage(File imageFile) async {
    try {
      final uri = Uri.parse('${AuthService.baseUrl}/food/analyze');
      final uploadFile = await _ensureJpegExtension(imageFile);

      final streamed = await _authorizedMultipartSend(
        () async {
          final token = await AuthService.getAccessToken();
          return http.MultipartRequest('POST', uri)
            ..headers['Authorization'] = 'Bearer ${token ?? ''}'
            ..files.add(
              await http.MultipartFile.fromPath(
                'image',
                uploadFile.path,
                contentType: MediaType('image', 'jpeg'),
              ),
            );
        },
      ).timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      if ((response.statusCode == 202 || response.statusCode == 200) &&
          decoded['success'] == true) {
        final data = decoded['data'] as Map<String, dynamic>;
        return {'success': true, 'aiLogId': (data['ai_log_id'] as num).toInt()};
      }

      return {
        'success': false,
        'message': decoded['message'] ?? '이미지를 업로드하지 못했어요.',
      };
    } on TimeoutException {
      return {'success': false, 'message': '서버 응답이 지연되고 있어요.'};
    } catch (error) {
      debugPrint('Food image upload error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static Future<File> _ensureJpegExtension(File originalFile) async {
    final originalPath = originalFile.path;
    final lowerPath = originalPath.toLowerCase();
    if (lowerPath.endsWith('.jpg') || lowerPath.endsWith('.jpeg')) {
      return originalFile;
    }

    final lastDotIndex = originalPath.lastIndexOf('.');
    final newPath = lastDotIndex != -1
        ? '${originalPath.substring(0, lastDotIndex)}.jpg'
        : '$originalPath.jpg';

    try {
      return originalFile.rename(newPath);
    } catch (_) {
      return originalFile.copy(newPath);
    }
  }

  static Future<List<AiResult>?> subscribeAnalysisResult(int aiLogId) async {
    http.Client? client;
    try {
      final uri = Uri.parse(
        '${AuthService.baseUrl}/food/analyze/$aiLogId/subscribe',
      );

      client = http.Client();
      final streamed = await _authorizedRequestSend(
        client,
        () async {
          final token = await AuthService.getAccessToken();
          return http.Request('GET', uri)
            ..headers['Authorization'] = 'Bearer ${token ?? ''}'
            ..headers['Accept'] = 'text/event-stream'
            ..headers['Cache-Control'] = 'no-cache';
        },
      ).timeout(const Duration(seconds: 10));

      if (streamed.statusCode != 200) {
        client.close();
        return null;
      }

      final completer = Completer<List<AiResult>?>();
      final buffer = StringBuffer();
      late StreamSubscription<List<int>> subscription;

      subscription = streamed.stream.listen(
        (chunk) {
          buffer.write(utf8.decode(chunk));
          final lines = buffer.toString().split('\n');
          String? eventName;

          for (final line in lines) {
            if (line.startsWith('event:')) {
              eventName = line.substring('event:'.length).trim();
            } else if (line.startsWith('data:') &&
                eventName == 'analysis-complete') {
              final jsonStr = line.substring('data:'.length).trim();
              try {
                final data = jsonDecode(jsonStr) as Map<String, dynamic>;
                if (!completer.isCompleted) {
                  completer.complete(_parseCandidates(data));
                  subscription.cancel();
                  client?.close();
                }
              } catch (_) {
                // Keep listening until a valid SSE payload arrives.
              }
            }
          }
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete(null);
          client?.close();
        },
        onError: (_) {
          if (!completer.isCompleted) completer.complete(null);
          client?.close();
        },
        cancelOnError: true,
      );

      return completer.future.timeout(
        const Duration(seconds: 70),
        onTimeout: () {
          subscription.cancel();
          client?.close();
          return null;
        },
      );
    } catch (_) {
      client?.close();
      return null;
    }
  }

  static Future<List<AiResult>?> pollAnalysisResult(int aiLogId) async {
    const maxWaitSecs = 60;
    const intervalSecs = 3;
    var elapsed = 0;

    while (elapsed < maxWaitSecs) {
      final result = await _fetchAnalysisResult(aiLogId);
      if (result != null) return result;
      await Future.delayed(const Duration(seconds: intervalSecs));
      elapsed += intervalSecs;
    }
    return null;
  }

  static Future<List<AiResult>?> _fetchAnalysisResult(int aiLogId) async {
    try {
      final response = await AuthService.authorizedGet('/food/analyze/$aiLogId')
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      if (decoded['success'] != true) return [];

      final data = decoded['data'] as Map<String, dynamic>;
      final status = data['analysis_status'] as String?;

      if (status == 'SUCCESS') return _parseCandidates(data);
      if (status == 'FAILED' || status == 'CANCELED') return [];
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> analyzeFoodImage(File imageFile) async {
    final uploadResult = await uploadFoodImage(imageFile);
    if (uploadResult['success'] != true) return uploadResult;

    final aiLogId = uploadResult['aiLogId'] as int;
    var results = await subscribeAnalysisResult(aiLogId);
    results ??= await pollAnalysisResult(aiLogId);

    if (results == null) {
      return {
        'success': false,
        'message': '분석 결과를 받지 못했어요. 잠시 후 다시 시도해주세요.',
      };
    }
    if (results.isEmpty) {
      return {'success': false, 'message': '음식 분석에 실패했어요.'};
    }

    return {'success': true, 'aiLogId': aiLogId, 'data': results};
  }

  static Future<Map<String, dynamic>> saveFoodRecord(
    FoodRecordRequest request,
  ) async {
    try {
      final response = await AuthService.authorizedPostJson(
        path: '/food/record',
        body: request.toJson(),
      ).timeout(const Duration(seconds: 15));

      final decoded = _tryDecodeBody(response.body);
      if (_isSuccessResponse(response.statusCode, decoded)) {
        final data = decoded?['data'];
        return {
          'success': true,
          'message': decoded?['message'] ?? '식사 기록이 저장되었어요.',
          'data': data is Map<String, dynamic>
              ? FoodRecord.fromJson(data)
              : null,
        };
      }

      return {
        'success': false,
        'message': decoded?['message'] ?? '식사 기록을 저장하지 못했어요.',
      };
    } on TimeoutException {
      return {'success': false, 'message': '서버 응답이 지연되고 있어요.'};
    } catch (error) {
      debugPrint('Save food record error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static Future<Map<String, dynamic>?> fetchDailyRecords(DateTime date) async {
    try {
      final ymd = _formatDate(date);
      final response = await AuthService.authorizedGet(
        '/food/record/daily?date=$ymd',
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);
      if (!_isSuccessResponse(response.statusCode, decoded)) return null;
      return decoded?['data'] as Map<String, dynamic>?;
    } catch (error) {
      debugPrint('Fetch daily records error: $error');
      return null;
    }
  }

  static Future<Map<String, dynamic>?> fetchMonthlyCalories({
    required int year,
    required int month,
  }) async {
    try {
      final response = await AuthService.authorizedGet(
        '/food/record/monthly?year=$year&month=$month',
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);
      if (!_isSuccessResponse(response.statusCode, decoded)) return null;
      return decoded?['data'] as Map<String, dynamic>?;
    } catch (error) {
      debugPrint('Fetch monthly records error: $error');
      return null;
    }
  }

  static Future<Map<String, dynamic>> deleteFoodRecord(int recordId) async {
    try {
      final response = await _authorizedResponseSend(
        () async {
          final token = await AuthService.getAccessToken();
          return http.delete(
            Uri.parse('${AuthService.baseUrl}/food/record/$recordId'),
            headers: {'Authorization': 'Bearer ${token ?? ''}'},
          );
        },
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);

      if (_isSuccessResponse(response.statusCode, decoded)) {
        return {
          'success': true,
          'message': decoded?['message'] ?? '식사 기록이 삭제되었어요.',
        };
      }

      return {
        'success': false,
        'message': decoded?['message'] ?? '식사 기록을 삭제하지 못했어요.',
      };
    } catch (error) {
      debugPrint('Delete food record error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static List<AiResult> _parseCandidates(Map<String, dynamic> data) {
    final candidatesJson = data['candidates'] as List<dynamic>? ?? [];
    return candidatesJson
        .map(
          (candidate) => AiResult.fromJson(candidate as Map<String, dynamic>),
        )
        .toList();
  }

  static Future<http.StreamedResponse> _authorizedMultipartSend(
    Future<http.MultipartRequest> Function() createRequest,
  ) async {
    var request = await createRequest();
    var response = await request.send();

    if (!_shouldRetryWithRefresh(response.statusCode)) {
      return response;
    }

    final refreshed = await AuthService.refreshAccessToken();
    if (refreshed['success'] != true) {
      return response;
    }

    request = await createRequest();
    response = await request.send();
    return response;
  }

  static Future<http.StreamedResponse> _authorizedRequestSend(
    http.Client client,
    Future<http.Request> Function() createRequest,
  ) async {
    var request = await createRequest();
    var response = await client.send(request);

    if (!_shouldRetryWithRefresh(response.statusCode)) {
      return response;
    }

    final refreshed = await AuthService.refreshAccessToken();
    if (refreshed['success'] != true) {
      return response;
    }

    request = await createRequest();
    response = await client.send(request);
    return response;
  }

  static Future<http.Response> _authorizedResponseSend(
    Future<http.Response> Function() send,
  ) async {
    var response = await send();

    if (!_shouldRetryWithRefresh(response.statusCode)) {
      return response;
    }

    final refreshed = await AuthService.refreshAccessToken();
    if (refreshed['success'] != true) {
      return response;
    }

    response = await send();
    return response;
  }

  static bool _shouldRetryWithRefresh(int statusCode) {
    return statusCode == 401;
  }

  static bool _isSuccessResponse(
    int statusCode,
    Map<String, dynamic>? decoded,
  ) {
    return statusCode >= 200 &&
        statusCode < 300 &&
        decoded?['success'] == true;
  }

  static Map<String, dynamic>? _tryDecodeBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
