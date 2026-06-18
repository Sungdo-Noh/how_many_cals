// File description: Service layer for food records and dashboard nutrition data. It sends meal images or
// entries to the backend, parses analysis results, and loads/deletes meal records.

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

import '../core/config/api_endpoints.dart';
import '../core/image/supported_image_format.dart';
import 'auth_service.dart';
import 'models.dart';

class DailyRecommendationGenerationResult {
  final int userId;
  final String status;
  final String? failureReason;
  final int elapsedMillis;

  const DailyRecommendationGenerationResult({
    required this.userId,
    required this.status,
    required this.failureReason,
    required this.elapsedMillis,
  });

  factory DailyRecommendationGenerationResult.fromJson(
    Map<String, dynamic> json,
  ) {
    return DailyRecommendationGenerationResult(
      userId: _readInt(json['user_id'] ?? json['userId']) ?? 0,
      status: (json['status'] as String?) ?? '',
      failureReason: _readString(
        json['failure_reason'] ?? json['failureReason'],
      ),
      elapsedMillis:
          _readInt(json['elapsed_millis'] ?? json['elapsedMillis']) ?? 0,
    );
  }

  bool get isGenerated => status == 'SUCCESS';

  static int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static String? _readString(Object? value) {
    if (value is String) return value;
    return null;
  }
}

class DailyRecommendationLookupResult {
  final int? recommendationId;
  final String recommendationDate;
  final String status;
  final int? targetDailyKcal;
  final int? breakfastTargetKcal;
  final int? lunchTargetKcal;
  final int? dinnerTargetKcal;
  final String? failureReason;
  final List<MealRecommendation> meals;

  const DailyRecommendationLookupResult({
    required this.recommendationId,
    required this.recommendationDate,
    required this.status,
    required this.targetDailyKcal,
    required this.breakfastTargetKcal,
    required this.lunchTargetKcal,
    required this.dinnerTargetKcal,
    required this.failureReason,
    required this.meals,
  });

  factory DailyRecommendationLookupResult.fromJson(Map<String, dynamic> json) {
    final meals = FoodService._parseMealRecommendationsFromPayload(
      json['meals'],
    );
    return DailyRecommendationLookupResult(
      recommendationId: _readInt(
        json['recommendation_id'] ?? json['recommendationId'],
      ),
      recommendationDate:
          _readString(
            json['recommendation_date'] ?? json['recommendationDate'],
          ) ??
          '',
      status: _readString(json['status']) ?? '',
      targetDailyKcal: _readInt(
        json['target_daily_kcal'] ?? json['targetDailyKcal'],
      ),
      breakfastTargetKcal: _readInt(
        json['breakfast_target_kcal'] ?? json['breakfastTargetKcal'],
      ),
      lunchTargetKcal: _readInt(
        json['lunch_target_kcal'] ?? json['lunchTargetKcal'],
      ),
      dinnerTargetKcal: _readInt(
        json['dinner_target_kcal'] ?? json['dinnerTargetKcal'],
      ),
      failureReason: _readString(
        json['failure_reason'] ?? json['failureReason'],
      ),
      meals: meals.isNotEmpty
          ? meals
          : FoodService._parseMealRecommendationsFromPayload(json),
    );
  }

  bool get isSuccess => status == 'SUCCESS';

  DailyRecommendationLookupResult copyWith({
    List<MealRecommendation>? meals,
  }) {
    return DailyRecommendationLookupResult(
      recommendationId: recommendationId,
      recommendationDate: recommendationDate,
      status: status,
      targetDailyKcal: targetDailyKcal,
      breakfastTargetKcal: breakfastTargetKcal,
      lunchTargetKcal: lunchTargetKcal,
      dinnerTargetKcal: dinnerTargetKcal,
      failureReason: failureReason,
      meals: meals ?? this.meals,
    );
  }

  int? targetKcalFor(String mealType) {
    return switch (mealType) {
      'BREAKFAST' => breakfastTargetKcal,
      'LUNCH' => lunchTargetKcal,
      'DINNER' => dinnerTargetKcal,
      _ => null,
    };
  }

  static int? _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static String? _readString(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return null;
  }
}

class _AnalysisResultSnapshot {
  final List<AiResult> candidates;
  final String? imageKey;
  final String? errorMessage;

  const _AnalysisResultSnapshot({
    required this.candidates,
    this.imageKey,
    this.errorMessage,
  });
}

class FoodImageData {
  final Uint8List bytes;
  final String contentType;

  const FoodImageData({required this.bytes, required this.contentType});
}

/// 음식 이미지 분석 관련 API를 호출하는 서비스 클래스.
class FoodService {
  static const int _maxImageBytes = 5 * 1024 * 1024;
  static const Set<String> _supportedFoodImageContentTypes = {
    'image/jpeg',
    'image/png',
    'image/webp',
  };

  static Future<Map<String, String>> foodImageHeaders() async {
    final token = await AuthService.getAccessToken();
    return {'Authorization': 'Bearer ${token ?? ''}'};
  }

  static Uri foodImageUri(String imageKey) {
    return AuthService.resolveApiUri(ApiEndpoints.foodImage(imageKey));
  }

  static Future<FoodImageData?> fetchFoodImage(String imageKey) async {
    final trimmedKey = imageKey.trim();
    if (trimmedKey.isEmpty) return null;

    try {
      final response = await AuthService.authorizedGet(
        ApiEndpoints.foodImage(trimmedKey),
      ).timeout(const Duration(seconds: 15));
      final contentType = _normalizeContentType(
        response.headers['content-type'],
      );

      if (response.statusCode == 200 &&
          _supportedFoodImageContentTypes.contains(contentType) &&
          response.bodyBytes.isNotEmpty) {
        return FoodImageData(
          bytes: response.bodyBytes,
          contentType: contentType,
        );
      }

      debugPrint(
        'Fetch food image failed: status=${response.statusCode}, '
        'contentType=$contentType',
      );
      return null;
    } on TimeoutException {
      return null;
    } catch (error) {
      debugPrint('Fetch food image error: $error');
      return null;
    }
  }

  static String _normalizeContentType(String? raw) {
    return raw?.split(';').first.trim().toLowerCase() ?? '';
  }

  static Future<Map<String, dynamic>> generateDailyRecommendation({
    required DateTime date,
  }) async {
    final path = ApiEndpoints.dailyRecommendationGenerateByDate(
      _formatDate(date),
    );
    try {
      debugPrint('[MealRec] POST $path');
      final streamed = await AuthService.authorizedRequest(
        path: path,
        timeout: const Duration(seconds: 30),
        createRequest: (uri, headers) async =>
            http.Request('POST', uri)..headers.addAll(headers),
      );
      final response = await http.Response.fromStream(streamed);
      final decoded = _tryDecodeBody(response.body);
      debugPrint(
        '[MealRec] generate response status=${response.statusCode} '
        'body=${_compactBody(response.body)}',
      );

      if (_isSuccessResponse(response.statusCode, decoded)) {
        final data = decoded?['data'];
        final parsed = data is Map<String, dynamic>
            ? DailyRecommendationGenerationResult.fromJson(data)
            : null;
        debugPrint(
          '[MealRec] generate parsed '
          'status=${parsed?.status} failure=${parsed?.failureReason} '
          'elapsed=${parsed?.elapsedMillis}',
        );
        return {
          'success': true,
          'message': decoded?['message'] ?? '일일 식단 추천 생성에 성공했어요.',
          'data': data is Map<String, dynamic>
              ? DailyRecommendationGenerationResult.fromJson(data)
              : null,
        };
      }

      debugPrint(
        '[MealRec] generate failed '
        'message=${decoded?['message']} code=${decoded?['code']}',
      );
      return {
        'success': false,
        'message': decoded?['message'] ?? '일일 식단 추천을 생성하지 못했어요.',
      };
    } on TimeoutException {
      return {'success': false, 'message': '서버 응답이 지연되고 있어요.'};
    } catch (error) {
      debugPrint('Generate daily recommendation error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static Future<Map<String, dynamic>> fetchDailyRecommendations({
    required DateTime date,
    bool bypassCache = false,
  }) async {
    final path = _dailyRecommendationPath(date, bypassCache: bypassCache);
    try {
      debugPrint('[MealRec] GET $path bypassCache=$bypassCache');
      final response = await _authorizedRecommendationGet(
        path,
        bypassCache: bypassCache,
      );
      final decoded = _tryDecodeBody(response.body);
      debugPrint(
        '[MealRec] detail response status=${response.statusCode} '
        'body=${_compactBody(response.body)}',
      );

      if (_isSuccessResponse(response.statusCode, decoded)) {
        final data = decoded?['data'];
        final parsedLookup = data is Map<String, dynamic>
            ? DailyRecommendationLookupResult.fromJson(data)
            : null;
        final lookup = parsedLookup == null
            ? null
            : await _hydrateMissingRecommendationMacros(parsedLookup);
        final recommendations = lookup?.meals ?? const <MealRecommendation>[];
        debugPrint(
          '[MealRec] detail parsed count=${recommendations.length} '
          'id=${lookup?.recommendationId} date=${lookup?.recommendationDate} '
          'status=${lookup?.status} target=${lookup?.targetDailyKcal} '
          'mealTypes=${recommendations.map((item) => item.mealType).join(',')}',
        );
        for (final item in recommendations) {
          debugPrint(
            '[MealRec] macro ${item.mealType} '
            'kcal=${item.kcal} carb=${item.carb} '
            'protein=${item.protein} fat=${item.fat}',
          );
        }
        return {
          'success': true,
          'message': decoded?['message'],
          'data': lookup,
        };
      }

      debugPrint(
        '[MealRec] detail failed '
        'message=${decoded?['message']} code=${decoded?['code']}',
      );
      return {
        'success': false,
        'message': decoded?['message'] ?? '추천 식단을 불러오지 못했어요.',
      };
    } on TimeoutException {
      return {'success': false, 'message': '서버 응답이 지연되고 있어요.'};
    } catch (error) {
      debugPrint('Fetch daily recommendations error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static String _dailyRecommendationPath(
    DateTime date, {
    required bool bypassCache,
  }) {
    final path = ApiEndpoints.dailyRecommendationByDate(_formatDate(date));
    if (!bypassCache) return path;

    final separator = path.contains('?') ? '&' : '?';
    return '$path${separator}_ts=${DateTime.now().microsecondsSinceEpoch}';
  }

  static Future<http.Response> _authorizedRecommendationGet(
    String path, {
    required bool bypassCache,
  }) async {
    const timeout = Duration(seconds: 15);
    if (!bypassCache) {
      return AuthService.authorizedGet(path).timeout(timeout);
    }

    final streamed = await AuthService.authorizedRequest(
      path: path,
      timeout: timeout,
      createRequest: (uri, headers) async => http.Request('GET', uri)
        ..headers.addAll(headers)
        ..headers['Accept'] = 'application/json'
        ..headers['Cache-Control'] = 'no-cache, no-store, max-age=0'
        ..headers['Pragma'] = 'no-cache',
    );
    return http.Response.fromStream(streamed);
  }

  static Future<Map<String, dynamic>> uploadFoodImage(
    File imageFile, {
    String path = ApiEndpoints.foodAnalyze,
  }) async {
    try {
      final imageLength = await imageFile.length();
      if (imageLength == 0) {
        return {'success': false, 'message': '업로드할 음식 이미지가 없어요.'};
      }
      if (imageLength > _maxImageBytes) {
        return {'success': false, 'message': '음식 이미지는 5MB 이하로 업로드해주세요.'};
      }

      final imageBytes = await imageFile.readAsBytes();
      final imageFormat = SupportedImageFormat.fromBytes(imageBytes);
      if (imageFormat == null) {
        return {
          'success': false,
          'message': '지원하지 않는 이미지 형식이에요. jpg, png, webp 파일을 올려주세요.',
        };
      }
      final mediaType = MediaType('image', imageFormat.mediaSubtype);
      final uploadFilename = _normalizedImageFilename(
        imageFile.path,
        imageFormat,
      );

      final streamed = await AuthService.authorizedMultipart(
        path: path,
        timeout: const Duration(seconds: 30),
        createRequest: (uri, headers) async =>
            http.MultipartRequest('POST', uri)
              ..headers.addAll(headers)
              ..files.add(
                http.MultipartFile.fromBytes(
                  'image',
                  imageBytes,
                  filename: uploadFilename,
                  contentType: mediaType,
                ),
              ),
      );
      final response = await http.Response.fromStream(streamed);
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;

      if ((response.statusCode == 202 || response.statusCode == 200) &&
          decoded['success'] == true) {
        final data = decoded['data'];
        final aiLogId =
            _readIntFromPayload(data, ['ai_log_id', 'aiLogId']) ??
            _readIntFromPayload(decoded, ['ai_log_id', 'aiLogId']);
        final imageKey =
            _readStringFromPayload(data, ['image_key', 'imageKey']) ??
            _readStringFromPayload(decoded, ['image_key', 'imageKey']);
        final directCandidates = _parseCandidatesFromPayload(data ?? decoded);
        final result = <String, dynamic>{'success': true};
        if (aiLogId != null) result['aiLogId'] = aiLogId;
        if (imageKey != null) result['imageKey'] = imageKey;
        if (directCandidates.isNotEmpty) result['data'] = directCandidates;

        return result;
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

  static String _normalizedImageFilename(
    String path,
    SupportedImageFormat imageFormat,
  ) {
    final filename = path.replaceAll('\\', '/').split('/').last;
    final dotIndex = filename.lastIndexOf('.');
    final stem = dotIndex > 0 ? filename.substring(0, dotIndex) : filename;
    final safeStem = stem.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '_');
    final normalizedStem = safeStem.isEmpty ? 'food_image' : safeStem;
    return '$normalizedStem.${imageFormat.extension}';
  }

  static Future<List<AiResult>?> subscribeAnalysisResult(int aiLogId) async {
    final snapshot = await _subscribeAnalysisSnapshot(aiLogId);
    return snapshot?.candidates;
  }

  static Future<_AnalysisResultSnapshot?> _subscribeAnalysisSnapshot(
    int aiLogId,
  ) async {
    http.Client? client;
    try {
      client = http.Client();
      final streamed = await AuthService.authorizedRequest(
        path: ApiEndpoints.foodAnalyzeSubscribe(aiLogId),
        client: client,
        timeout: const Duration(seconds: 10),
        createRequest: (uri, headers) async => http.Request('GET', uri)
          ..headers.addAll(headers)
          ..headers['Accept'] = 'text/event-stream'
          ..headers['Cache-Control'] = 'no-cache',
      );

      if (streamed.statusCode != 200) {
        client.close();
        return null;
      }

      final completer = Completer<_AnalysisResultSnapshot?>();
      final buffer = StringBuffer();
      String? currentEventName;
      final dataLines = <String>[];
      late StreamSubscription<String> subscription;

      void completeFromEvent() {
        if (currentEventName != 'analysis-complete' || dataLines.isEmpty) {
          currentEventName = null;
          dataLines.clear();
          return;
        }

        final jsonStr = dataLines.join('\n').trim();
        try {
          final decoded = jsonDecode(jsonStr);
          if (decoded is Map<String, dynamic> && !completer.isCompleted) {
            completer.complete(_parseAnalysisSnapshot(decoded));
            subscription.cancel();
            client?.close();
          }
        } catch (_) {
          // Keep listening until a complete, valid SSE payload arrives.
        } finally {
          currentEventName = null;
          dataLines.clear();
        }
      }

      subscription = streamed.stream
          .transform(utf8.decoder)
          .listen(
            (chunk) {
              buffer.write(chunk);
              final lines = buffer.toString().split('\n');
              buffer
                ..clear()
                ..write(lines.removeLast());

              for (final rawLine in lines) {
                final line = rawLine.endsWith('\r')
                    ? rawLine.substring(0, rawLine.length - 1)
                    : rawLine;

                if (line.isEmpty) {
                  completeFromEvent();
                } else if (line.startsWith('event:')) {
                  currentEventName = line.substring('event:'.length).trim();
                } else if (line.startsWith('data:')) {
                  dataLines.add(line.substring('data:'.length).trimLeft());
                } else if (currentEventName == 'analysis-complete' &&
                    dataLines.isNotEmpty) {
                  dataLines.add(line);
                }
              }
            },
            onDone: () {
              if (!completer.isCompleted) completeFromEvent();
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
        const Duration(minutes: 3),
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
    final snapshot = await _pollAnalysisSnapshot(aiLogId);
    return snapshot?.candidates;
  }

  static Future<_AnalysisResultSnapshot?> _pollAnalysisSnapshot(
    int aiLogId,
  ) async {
    const maxWaitSecs = 180;
    const intervalSecs = 3;
    var elapsed = 0;

    while (elapsed < maxWaitSecs) {
      final result = await _fetchAnalysisSnapshot(aiLogId);
      if (result != null) return result;
      await Future.delayed(const Duration(seconds: intervalSecs));
      elapsed += intervalSecs;
    }
    return null;
  }

  static Future<_AnalysisResultSnapshot?> _fetchAnalysisSnapshot(
    int aiLogId,
  ) async {
    try {
      final response = await AuthService.authorizedGet(
        ApiEndpoints.foodAnalyzeResult(aiLogId),
      ).timeout(const Duration(seconds: 15));

      final decoded = _tryDecodeBody(response.body);
      if (decoded == null || decoded['success'] != true) {
        return const _AnalysisResultSnapshot(candidates: []);
      }

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        return const _AnalysisResultSnapshot(candidates: []);
      }
      final status = data['analysis_status'] as String?;

      if (status == 'SUCCESS') return _parseAnalysisSnapshot(data);
      if (status == 'FAILED' || status == 'CANCELED') {
        return _parseAnalysisSnapshot(data);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> analyzeFoodImage(File imageFile) {
    return _analyzeFoodImage(
      imageFile,
      uploadPath: ApiEndpoints.foodAnalyze,
      emptyMessage: '음식 분석에 실패했어요.',
    );
  }

  static Future<Map<String, dynamic>> _analyzeFoodImage(
    File imageFile, {
    required String uploadPath,
    required String emptyMessage,
  }) async {
    final uploadResult = await uploadFoodImage(imageFile, path: uploadPath);
    if (uploadResult['success'] != true) return uploadResult;

    final directResults = uploadResult['data'];
    if (directResults is List<AiResult> && directResults.isNotEmpty) {
      return {
        'success': true,
        'aiLogId': uploadResult['aiLogId'],
        if (uploadResult['imageKey'] != null)
          'imageKey': uploadResult['imageKey'],
        'data': directResults,
      };
    }

    final aiLogId = uploadResult['aiLogId'] as int?;
    if (aiLogId == null) {
      return {'success': false, 'message': emptyMessage};
    }

    var snapshot = await _subscribeAnalysisSnapshot(aiLogId);
    snapshot ??= await _pollAnalysisSnapshot(aiLogId);

    if (snapshot == null) {
      return {'success': false, 'message': '분석 결과를 받지 못했어요. 잠시 후 다시 시도해주세요.'};
    }
    final results = snapshot.candidates;
    if (results.isEmpty) {
      return {
        'success': false,
        'message': snapshot.errorMessage ?? emptyMessage,
        'imageKey': ?snapshot.imageKey,
      };
    }

    final imageKey = snapshot.imageKey ?? uploadResult['imageKey'];
    return {
      'success': true,
      'aiLogId': aiLogId,
      'imageKey': ?imageKey,
      'data': results,
    };
  }

  static Future<Map<String, dynamic>> searchManualFoods(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      return {'success': true, 'data': <ManualFood>[]};
    }
    if (_normalizeFoodSearchQuery(trimmedQuery).length < 2) {
      return {'success': true, 'data': <ManualFood>[]};
    }

    try {
      final encodedQuery = Uri.encodeQueryComponent(trimmedQuery);
      final response = await AuthService.authorizedGet(
        ApiEndpoints.foodSearch(encodedQuery),
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);

      if (_isSuccessResponse(response.statusCode, decoded)) {
        final foods = _parseManualFoodsFromPayload(decoded?['data'] ?? decoded);
        return {'success': true, 'data': foods};
      }

      if (response.statusCode == 404) {
        return {
          'success': false,
          'unsupported': true,
          'message': '아직 기록할 수 없는 음식이에요.',
        };
      }

      return {'success': false, 'message': '음식 정보를 찾지 못했어요.'};
    } on TimeoutException {
      return {'success': false, 'message': '서버 응답이 지연되고 있어요.'};
    } catch (error) {
      debugPrint('Search manual foods error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static Future<Map<String, dynamic>> saveFoodRecord(
    FoodRecordRequest request,
  ) async {
    try {
      final response = await AuthService.authorizedPostJson(
        path: ApiEndpoints.foodRecord,
        body: request.toJson(),
      ).timeout(const Duration(seconds: 15));

      final decoded = _tryDecodeBody(response.body);
      if (_isSuccessfulMutationResponse(response.statusCode, decoded)) {
        final data = decoded?['data'];
        final payload = data is Map<String, dynamic> ? data : decoded;
        return {
          'success': true,
          'message': decoded?['message'] ?? '식사 기록이 저장되었어요.',
          'data': payload is Map<String, dynamic>
              ? FoodRecord.fromJson(payload)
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
        ApiEndpoints.foodRecordDaily(ymd),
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
    if (month < 1 || month > 12) return null;

    try {
      final response = await AuthService.authorizedGet(
        ApiEndpoints.foodRecordMonthly(year: year, month: month),
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);
      if (!_isSuccessResponse(response.statusCode, decoded)) return null;
      return decoded?['data'] as Map<String, dynamic>?;
    } catch (error) {
      debugPrint('Fetch monthly records error: $error');
      return null;
    }
  }

  static Future<DietLogStats?> fetchDietLogStats() async {
    try {
      final response = await AuthService.authorizedGet(
        ApiEndpoints.dietLogStats,
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);
      if (!_isSuccessResponse(response.statusCode, decoded)) return null;

      final data = decoded?['data'];
      if (data is! Map<String, dynamic>) return const DietLogStats.empty();

      return DietLogStats.fromJson(data);
    } catch (error) {
      debugPrint('Fetch diet log stats error: $error');
      return null;
    }
  }

  static Future<Map<String, dynamic>> deleteFoodRecord(int recordId) async {
    try {
      final response = await AuthService.authorizedDelete(
        ApiEndpoints.foodRecordById(recordId),
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);

      if (_isSuccessfulMutationResponse(response.statusCode, decoded)) {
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
    return _parseCandidatesFromPayload(data);
  }

  static _AnalysisResultSnapshot _parseAnalysisSnapshot(
    Map<String, dynamic> payload,
  ) {
    final data = payload['data'];
    final source = data is Map<String, dynamic> ? data : payload;
    return _AnalysisResultSnapshot(
      candidates: _parseCandidates(source),
      imageKey: _readStringFromPayload(source, ['image_key', 'imageKey']),
      errorMessage: _readStringFromPayload(source, [
        'error_message',
        'errorMessage',
      ]),
    );
  }

  static List<AiResult> _parseCandidatesFromPayload(Object? payload) {
    if (payload is List<dynamic>) {
      return payload
          .whereType<Map<String, dynamic>>()
          .map(AiResult.fromJson)
          .where((candidate) => candidate.foodName.trim().isNotEmpty)
          .toList();
    }

    if (payload is Map<String, dynamic>) {
      for (final key in const [
        'candidates',
        'data',
        'foods',
        'items',
        'results',
        'content',
      ]) {
        final value = payload[key];
        final candidates = _parseCandidatesFromPayload(value);
        if (candidates.isNotEmpty) return candidates;
      }
    }

    return const [];
  }

  static List<ManualFood> _parseManualFoodsFromPayload(Object? payload) {
    if (payload is List<dynamic>) {
      return payload
          .whereType<Map<String, dynamic>>()
          .map(ManualFood.fromJson)
          .where((food) => food.name.trim().isNotEmpty)
          .toList();
    }

    if (payload is Map<String, dynamic>) {
      for (final key in const [
        'foods',
        'food',
        'items',
        'results',
        'content',
      ]) {
        final value = payload[key];
        final foods = _parseManualFoodsFromPayload(value);
        if (foods.isNotEmpty) return foods;
      }

      final food = ManualFood.fromJson(payload);
      if (food.name.trim().isNotEmpty) return [food];
    }

    return const [];
  }

  static List<MealRecommendation> _parseMealRecommendationsFromPayload(
    Object? payload,
  ) {
    if (payload is List<dynamic>) {
      return payload
          .whereType<Map<String, dynamic>>()
          .map(MealRecommendation.fromJson)
          .where((recommendation) => recommendation.foods.isNotEmpty)
          .toList();
    }

    if (payload is Map<String, dynamic>) {
      final keyedMealRecommendations = _parseKeyedMealRecommendations(payload);
      if (keyedMealRecommendations.isNotEmpty) {
        return keyedMealRecommendations;
      }

      for (final key in const [
        'recommendations',
        'daily_recommendations',
        'dailyRecommendations',
        'meals',
        'meal_recommendations',
        'mealRecommendations',
        'items',
        'results',
        'content',
        'data',
      ]) {
        final recommendations = _parseMealRecommendationsFromPayload(
          payload[key],
        );
        if (recommendations.isNotEmpty) return recommendations;
      }

      final recommendation = MealRecommendation.fromJson(payload);
      if (recommendation.foods.isNotEmpty) return [recommendation];
    }

    return const [];
  }

  static Future<DailyRecommendationLookupResult>
  _hydrateMissingRecommendationMacros(
    DailyRecommendationLookupResult lookup,
  ) async {
    if (lookup.meals.every((meal) => meal.hasMacroNutrients)) {
      return lookup;
    }

    final foodCache = <String, ManualFood?>{};
    final hydratedMeals = <MealRecommendation>[];

    for (final meal in lookup.meals) {
      if (meal.hasMacroNutrients || meal.foods.isEmpty) {
        hydratedMeals.add(meal);
        continue;
      }

      var carb = 0;
      var protein = 0;
      var fat = 0;

      debugPrint(
        '[MealRec] macro hydrate start meal=${meal.mealType} '
        'foods=${meal.foods.join('|')}',
      );

      for (final foodName in meal.foods) {
        final query = foodName.trim();
        if (query.isEmpty) continue;

        if (!foodCache.containsKey(query)) {
          foodCache[query] = await _lookupFoodForMacros(query);
        }

        final food = foodCache[query];
        if (food == null) {
          debugPrint('[MealRec] macro hydrate miss food="$query"');
          continue;
        }

        carb += food.carb;
        protein += food.protein;
        fat += food.fat;
        debugPrint(
          '[MealRec] macro hydrate food="$query" '
          'carb=${food.carb} protein=${food.protein} fat=${food.fat}',
        );
      }

      if (carb > 0 || protein > 0 || fat > 0) {
        hydratedMeals.add(
          meal.copyWith(carb: carb, protein: protein, fat: fat),
        );
        debugPrint(
          '[MealRec] macro hydrate done meal=${meal.mealType} '
          'carb=$carb protein=$protein fat=$fat',
        );
      } else {
        hydratedMeals.add(meal);
      }
    }

    return lookup.copyWith(meals: hydratedMeals);
  }

  static Future<ManualFood?> _lookupFoodForMacros(String query) async {
    final result = await searchManualFoods(query);
    if (result['success'] != true) {
      debugPrint(
        '[MealRec] macro hydrate search failed food="$query" '
        'message=${result['message']}',
      );
      return null;
    }

    final data = result['data'];
    if (data is! List) return null;
    final foods = List<ManualFood>.from(data);
    if (foods.isEmpty) return null;

    for (final food in foods) {
      if (food.carb > 0 || food.protein > 0 || food.fat > 0) return food;
    }
    return foods.first;
  }

  static List<MealRecommendation> _parseKeyedMealRecommendations(
    Map<String, dynamic> payload,
  ) {
    final recommendations = <MealRecommendation>[];
    for (final entry in payload.entries) {
      final mealType = entry.key.trim().toUpperCase();
      if (!_isMealTypeKey(mealType) || entry.value is! List<dynamic>) {
        continue;
      }

      final recommendation = MealRecommendation.fromJson({
        'meal_type': mealType,
        'items': entry.value,
      });
      if (recommendation.foods.isNotEmpty) {
        recommendations.add(recommendation);
      }
    }
    return recommendations;
  }

  static bool _isMealTypeKey(String key) {
    return const {'BREAKFAST', 'LUNCH', 'DINNER', 'SNACK'}.contains(key);
  }

  static String _normalizeFoodSearchQuery(String query) {
    return query.replaceAll(RegExp(r'[\s_]+'), '').toLowerCase();
  }

  static int? _readIntFromPayload(Object? payload, List<String> keys) {
    if (payload is! Map<String, dynamic>) return null;

    for (final key in keys) {
      final value = payload[key];
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) {
        final parsed = int.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static String? _readStringFromPayload(Object? payload, List<String> keys) {
    if (payload is! Map<String, dynamic>) return null;

    for (final key in keys) {
      final value = payload[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static bool _isSuccessResponse(
    int statusCode,
    Map<String, dynamic>? decoded,
  ) {
    return statusCode >= 200 && statusCode < 300 && decoded?['success'] == true;
  }

  static bool _isSuccessfulMutationResponse(
    int statusCode,
    Map<String, dynamic>? decoded,
  ) {
    return statusCode >= 200 &&
        statusCode < 300 &&
        decoded?['success'] != false;
  }

  static Map<String, dynamic>? _tryDecodeBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  static String _compactBody(String body) {
    final compact = body.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= 700) return compact;
    return '${compact.substring(0, 700)}...';
  }

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
