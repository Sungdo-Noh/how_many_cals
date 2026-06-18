// File description: Service layer for body weight records. It creates and retrieves weight entries so the
// app can show current weight and progress over time.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/config/api_endpoints.dart';
import 'auth_service.dart';
import 'models.dart';

class WeightApiSummary {
  final double? currentWeight;
  final double? targetWeight;

  const WeightApiSummary({this.currentWeight, this.targetWeight});
}

class WeightService {
  static Future<WeightApiSummary?> fetchSummary() async {
    try {
      final response = await AuthService.authorizedGet(
        ApiEndpoints.weightSummary,
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);
      if (!_isSuccessResponse(response.statusCode, decoded)) return null;

      final data = decoded?['data'];
      if (data is! Map<String, dynamic>) return const WeightApiSummary();

      return WeightApiSummary(
        currentWeight: _readDouble(data, ['current_weight', 'currentWeight']),
        targetWeight: _readDouble(data, [
          'target_weight',
          'targetWeight',
          'goal_weight',
          'goalWeight',
        ]),
      );
    } catch (error) {
      debugPrint('Fetch weight summary error: $error');
      return null;
    }
  }

  static Future<List<WeightEntry>> fetchDailyRecords() {
    return _fetchRecords(ApiEndpoints.weightRecordsDaily);
  }

  static Future<List<WeightEntry>> fetchMonthlyRecords({
    required int year,
    required int month,
  }) {
    return _fetchRecords(
      ApiEndpoints.weightRecordsMonthlyByMonth(year: year, month: month),
    );
  }

  static Future<Map<String, dynamic>> saveWeightRecord({
    required double weight,
    required DateTime recordedDate,
  }) async {
    try {
      final response = await AuthService.authorizedPostJson(
        path: ApiEndpoints.weightRecord,
        body: {'weight': weight, 'recorded_date': _formatDate(recordedDate)},
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);

      if (_isSuccessResponse(response.statusCode, decoded)) {
        return {
          'success': true,
          'message': decoded?['message'] ?? '체중이 기록되었어요.',
        };
      }

      return {
        'success': false,
        'message': decoded?['message'] ?? '체중 기록을 저장하지 못했어요.',
      };
    } on TimeoutException {
      return {'success': false, 'message': '서버 응답이 지연되고 있어요.'};
    } catch (error) {
      debugPrint('Save weight record error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static Future<Map<String, dynamic>> saveGoalWeight(double goalWeight) async {
    try {
      final response = await AuthService.authorizedPostJson(
        path: ApiEndpoints.goalWeight,
        body: {'goal_weight': goalWeight},
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);

      if (_isSuccessResponse(response.statusCode, decoded)) {
        return {
          'success': true,
          'message': decoded?['message'] ?? '목표 체중이 설정되었어요.',
        };
      }

      return {
        'success': false,
        'message': decoded?['message'] ?? '목표 체중을 저장하지 못했어요.',
      };
    } on TimeoutException {
      return {'success': false, 'message': '서버 응답이 지연되고 있어요.'};
    } catch (error) {
      debugPrint('Save goal weight error: $error');
      return {'success': false, 'message': '네트워크 연결을 확인해주세요.'};
    }
  }

  static Future<List<WeightEntry>> _fetchRecords(String path) async {
    try {
      final response = await AuthService.authorizedGet(
        path,
      ).timeout(const Duration(seconds: 15));
      final decoded = _tryDecodeBody(response.body);
      if (!_isSuccessResponse(response.statusCode, decoded)) return const [];

      final data = decoded?['data'];
      final records = data is Map<String, dynamic>
          ? data['records']
          : decoded?['records'];
      if (records is! List) return const [];

      final parsed = <_ParsedWeightRecord>[];
      for (var index = 0; index < records.length; index += 1) {
        final record = records[index];
        if (record is! Map<String, dynamic>) continue;
        final parsedRecord = _parseWeightRecord(record, index);
        if (parsedRecord != null) parsed.add(parsedRecord);
      }

      parsed.sort((a, b) {
        final left = a.date;
        final right = b.date;
        if (left == null && right == null) return a.sourceIndex - b.sourceIndex;
        if (left == null) return 1;
        if (right == null) return -1;
        final dateOrder = left.compareTo(right);
        return dateOrder == 0 ? a.sourceIndex - b.sourceIndex : dateOrder;
      });

      final byDate = <String, _ParsedWeightRecord>{};
      for (final record in parsed) {
        byDate[record.dateKey] = record;
      }

      return byDate.values.map((record) => record.entry).toList();
    } catch (error) {
      debugPrint('Fetch weight records error: $error');
      return const [];
    }
  }

  static _ParsedWeightRecord? _parseWeightRecord(
    Map<String, dynamic> item,
    int sourceIndex,
  ) {
    final weight = _readDouble(item, ['weight', 'value']);
    if (weight == null) return null;

    final rawDate =
        _readString(item, ['date', 'recorded_date', 'recordedDate']) ?? '';
    final parsedDate = DateTime.tryParse(rawDate);

    return _ParsedWeightRecord(
      entry: WeightEntry(
        date: _formatChartDate(rawDate),
        weight: weight,
        recordedDate: parsedDate,
      ),
      date: parsedDate,
      dateKey: parsedDate == null ? rawDate : _formatDate(parsedDate),
      sourceIndex: sourceIndex,
    );
  }

  static bool _isSuccessResponse(
    int statusCode,
    Map<String, dynamic>? decoded,
  ) {
    return statusCode >= 200 && statusCode < 300 && decoded?['success'] == true;
  }

  static Map<String, dynamic>? _tryDecodeBody(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {}
    return null;
  }

  static String? _readString(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is num) return value.toString();
    }
    return null;
  }

  static double? _readDouble(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is num) return value.toDouble();
      if (value is String) {
        final parsed = double.tryParse(value.trim());
        if (parsed != null) return parsed;
      }
    }
    return null;
  }

  static String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static String _formatChartDate(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return date;
    return '${parsed.month.toString().padLeft(2, '0')}.'
        '${parsed.day.toString().padLeft(2, '0')}';
  }
}

class _ParsedWeightRecord {
  final WeightEntry entry;
  final DateTime? date;
  final String dateKey;
  final int sourceIndex;

  const _ParsedWeightRecord({
    required this.entry,
    required this.date,
    required this.dateKey,
    required this.sourceIndex,
  });
}
