import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'json_utils.dart';

/// Raised for any non-2xx response or network failure. [statusCode] is 0 when
/// the request never reached the server.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode = 0});

  final String message;
  final int statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// A decoded HTTP response that keeps its status code, so callers like the
/// login flow can inspect a 400/401 body (workspace choice, role hint) instead
/// of losing it to an exception.
class ApiResult {
  const ApiResult(this.statusCode, this.json);

  final int statusCode;
  final Map<String, dynamic> json;

  bool get ok => statusCode >= 200 && statusCode < 300;

  String? get error => errorFromPayload(json);
}

/// HTTP client for the emflo HRMS backend.
///
/// Mirrors the web client's `apiFetch` (see `src/utils/apiConfig.ts` in
/// HRMS-frontend-internal): same base URL, `Authorization: Bearer <token>` and
/// `X-Tenant-Slug: <slug>` headers, JSON bodies, no-store responses.
class ApiClient {
  ApiClient({http.Client? httpClient, String baseUrl = defaultBaseUrl})
      : _http = httpClient ?? http.Client(),
        _baseUrl = _normalizeBase(baseUrl);

  /// Render-hosted backend the web app talks to in production.
  static const String defaultBaseUrl = 'https://hrms-backend-internal.onrender.com';

  final http.Client _http;
  String _baseUrl;
  String? token;
  String tenantSlug = '';

  String get baseUrl => _baseUrl;

  set baseUrl(String value) => _baseUrl = _normalizeBase(value);

  static String _normalizeBase(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return defaultBaseUrl;
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }

  Map<String, String> _headers({bool withBody = true}) => <String, String>{
        'Accept': 'application/json',
        'Cache-Control': 'no-cache, no-store, must-revalidate',
        if (withBody) 'Content-Type': 'application/json',
        if (tenantSlug.trim().isNotEmpty) 'X-Tenant-Slug': tenantSlug.trim(),
        if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer ${token!}',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalized');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: {...uri.queryParameters, ...query});
  }

  /// Sends a GET and returns the decoded result without throwing on HTTP status.
  Future<ApiResult> get(
    String path, {
    Map<String, String>? query,
    Duration timeout = const Duration(seconds: 30),
  }) {
    return _send(() => _http.get(_uri(path, query), headers: _headers(withBody: false)).timeout(timeout));
  }

  /// Sends a JSON POST and returns the decoded result without throwing on HTTP status.
  Future<ApiResult> post(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = const Duration(seconds: 30),
  }) {
    return _send(() => _http
        .post(_uri(path), headers: _headers(), body: jsonEncode(body))
        .timeout(timeout));
  }

  /// GET that throws [ApiException] on failure.
  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final result = await get(path, query: query, timeout: timeout);
    return _ensureOk(result);
  }

  /// POST that throws [ApiException] on failure.
  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = const Duration(seconds: 30),
  }) async {
    final result = await post(path, body, timeout: timeout);
    return _ensureOk(result);
  }

  Map<String, dynamic> _ensureOk(ApiResult result) {
    if (result.ok) return result.json;
    throw ApiException(result.error ?? 'Request failed (HTTP ${result.statusCode}).',
        statusCode: result.statusCode);
  }

  Future<ApiResult> _send(Future<http.Response> Function() run) async {
    http.Response response;
    try {
      response = await run();
    } on TimeoutException {
      throw ApiException('The server took too long to respond. Please try again.');
    } catch (_) {
      throw ApiException('Could not reach the HRMS server. Check your internet connection.');
    }
    return ApiResult(response.statusCode, _decode(response));
  }

  static Map<String, dynamic> _decode(http.Response response) {
    final body = response.body.trim();
    if (body.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return asMap(decoded);
      if (decoded is List) return <String, dynamic>{'success': true, 'data': decoded};
    } catch (_) {
      // Non-JSON body (a proxy error page, say): keep the raw text as the message.
      return <String, dynamic>{'message': body};
    }
    return <String, dynamic>{};
  }

  void close() => _http.close();
}
