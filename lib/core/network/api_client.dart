// File description: Shared HTTP client wrapper for backend requests. It builds headers, encodes request
// bodies, decodes JSON responses, and normalizes network errors for service classes.

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

typedef AccessTokenProvider = Future<String?> Function();
typedef RefreshSession = Future<bool> Function();

class ApiClient {
  final String baseUrl;
  final Duration defaultTimeout;
  final AccessTokenProvider? accessTokenProvider;
  final RefreshSession? refreshSession;
  final http.Client _client;

  ApiClient({
    required this.baseUrl,
    required this.defaultTimeout,
    this.accessTokenProvider,
    this.refreshSession,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Uri resolve(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return Uri.parse(path);
    }
    return Uri.parse('$baseUrl$path');
  }

  Future<http.Response> get(
    String path, {
    Map<String, String>? headers,
    bool authorized = false,
    Duration? timeout,
  }) {
    return _sendResponse(
      () async => _client.get(
        resolve(path),
        headers: await _headers(headers, authorized: authorized),
      ),
      authorized: authorized,
      timeout: timeout,
    );
  }

  Future<http.Response> post(
    String path, {
    Map<String, String>? headers,
    Object? body,
    bool authorized = false,
    Duration? timeout,
  }) {
    return _sendResponse(
      () async => _client.post(
        resolve(path),
        headers: await _headers(headers, authorized: authorized),
        body: body,
      ),
      authorized: authorized,
      timeout: timeout,
    );
  }

  Future<http.Response> postJson(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String>? headers,
    bool authorized = false,
    Duration? timeout,
  }) {
    return post(
      path,
      headers: {'Content-Type': 'application/json', ...?headers},
      body: jsonEncode(body),
      authorized: authorized,
      timeout: timeout,
    );
  }

  Future<http.Response> patchJson(
    String path, {
    required Map<String, dynamic> body,
    Map<String, String>? headers,
    bool authorized = false,
    Duration? timeout,
  }) {
    return _sendResponse(
      () async => _client.patch(
        resolve(path),
        headers: await _headers({
          'Content-Type': 'application/json',
          ...?headers,
        }, authorized: authorized),
        body: jsonEncode(body),
      ),
      authorized: authorized,
      timeout: timeout,
    );
  }

  Future<http.Response> delete(
    String path, {
    Map<String, String>? headers,
    bool authorized = false,
    Duration? timeout,
  }) {
    return _sendResponse(
      () async => _client.delete(
        resolve(path),
        headers: await _headers(headers, authorized: authorized),
      ),
      authorized: authorized,
      timeout: timeout,
    );
  }

  Future<http.StreamedResponse> sendMultipart(
    String path, {
    required Future<http.MultipartRequest> Function(
      Uri uri,
      Map<String, String> headers,
    )
    createRequest,
    bool authorized = false,
    Duration? timeout,
  }) {
    return _sendStreamed(
      () async {
        final request = await createRequest(
          resolve(path),
          await _headers(null, authorized: authorized),
        );
        return _client.send(request);
      },
      authorized: authorized,
      timeout: timeout,
    );
  }

  Future<http.StreamedResponse> sendRequest(
    String path, {
    required Future<http.Request> Function(Uri uri, Map<String, String> headers)
    createRequest,
    http.Client? client,
    bool authorized = false,
    Duration? timeout,
  }) {
    final requestClient = client ?? _client;
    return _sendStreamed(
      () async {
        final request = await createRequest(
          resolve(path),
          await _headers(null, authorized: authorized),
        );
        return requestClient.send(request);
      },
      authorized: authorized,
      timeout: timeout,
    );
  }

  Future<http.Response> _sendResponse(
    Future<http.Response> Function() send, {
    required bool authorized,
    Duration? timeout,
  }) async {
    var response = await send().timeout(timeout ?? defaultTimeout);
    if (!authorized || !_shouldRetryResponse(response)) {
      return response;
    }

    if (!await _refresh()) {
      return response;
    }

    response = await send().timeout(timeout ?? defaultTimeout);
    return response;
  }

  Future<http.StreamedResponse> _sendStreamed(
    Future<http.StreamedResponse> Function() send, {
    required bool authorized,
    Duration? timeout,
  }) async {
    var response = await send().timeout(timeout ?? defaultTimeout);
    if (!authorized || response.statusCode != 401) {
      return response;
    }

    if (!await _refresh()) {
      return response;
    }

    response = await send().timeout(timeout ?? defaultTimeout);
    return response;
  }

  Future<Map<String, String>> _headers(
    Map<String, String>? headers, {
    required bool authorized,
  }) async {
    final result = <String, String>{...?headers};
    if (authorized) {
      final token = await accessTokenProvider?.call();
      result['Authorization'] = 'Bearer ${token ?? ''}';
    }
    return result;
  }

  Future<bool> _refresh() async {
    final refresh = refreshSession;
    if (refresh == null) {
      return false;
    }
    return refresh();
  }

  bool _shouldRetryResponse(http.Response response) {
    if (response.statusCode == 401) {
      return true;
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final code = decoded['code'];
        return code == 1002 || code == 1004 || code == 1005;
      }
    } catch (_) {}

    return false;
  }
}
