import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// A failed call. `code` is the backend's error code; its message is never shown to people.
class ApiException implements Exception {
  const ApiException(this.status, this.code, [this.requestId]);

  final int status;
  final String code;
  final String? requestId;

  @override
  String toString() => 'ApiException($status, $code)';
}

/// Where access tokens come from.
abstract class TokenProvider {
  /// A usable access token, or null when the person is signed out.
  Future<String?> accessToken({bool forceRefresh = false});
}

const _errorKeys = {
  'network': 'error.network',
  'upstream_timeout': 'error.timeout',
  'timeout': 'error.timeout',
  'rate_limited': 'error.rateLimited',
  'llm_unavailable': 'error.llmUnavailable',
  'generation_failed': 'error.generationFailed',
  'birth_time_required': 'error.birthTimeRequired',
  'ambiguous_local_time': 'error.ambiguousTime',
  'nonexistent_local_time': 'error.nonexistentTime',
  'invalid_timezone': 'error.invalidTimezone',
  'label_exists': 'error.labelExists',
  'profile_limit_reached': 'error.profileLimit',
  'version_conflict': 'error.versionConflict',
  'consent_required': 'error.consentRequired',
  'queue_unavailable': 'error.queueUnavailable',
  'not_found': 'error.notFound',
  'validation_error': 'error.validation',
  'unauthorized': 'state.signedOut',
};

/// The translation key for an error.
String errorKey(Object error) => error is ApiException
    ? _errorKeys[error.code] ?? 'error.generic'
    : 'error.generic';

class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokens,
    http.Client? client,
    this.onSignedOut,
    this.timeout = const Duration(seconds: 30),
    this.longTimeout = const Duration(seconds: 120),
  }) : _client = client ?? IOClient(HttpClient()..idleTimeout = _idleTimeout);

  /// Shorter than the server's keep-alive (5 seconds). Dart's default of 15 would send a write
  /// down a connection the server has already closed, and writes are never repeated.
  static const _idleTimeout = Duration(seconds: 3);

  final String baseUrl;
  final TokenProvider tokens;
  final http.Client _client;
  void Function()? onSignedOut;
  final Duration timeout;

  /// Chat and Muhurta searches take longer than a read.
  final Duration longTimeout;

  Future<dynamic> get(String path) => send('GET', path);
  Future<dynamic> post(
    String path,
    Object body, {
    String? idempotencyKey,
    Future<void>? abort,
  }) => send(
    'POST',
    path,
    body: body,
    idempotencyKey: idempotencyKey,
    abort: abort,
  );
  Future<dynamic> put(String path, Object body) =>
      send('PUT', path, body: body);
  Future<dynamic> patch(String path, Object body) =>
      send('PATCH', path, body: body);
  Future<dynamic> delete(String path) => send('DELETE', path);

  /// Reads are repeated once when the server could not be reached; writes never are. A rejected
  /// token is renewed once, which is safe because the rejected request did nothing.
  Future<dynamic> send(
    String method,
    String path, {
    Object? body,
    String? idempotencyKey,
    Future<void>? abort,
  }) async {
    var token = await tokens.accessToken() ?? _signedOut();
    Future<http.Response> attempt() =>
        _once(method, path, token, body, idempotencyKey, abort);

    final read = method == 'GET';
    http.Response response;
    try {
      response = await attempt();
    } on ApiException catch (error) {
      if (!read || error.code != 'network') rethrow;
      response = await attempt();
    }
    if (read && (response.statusCode == 502 || response.statusCode == 504)) {
      response = await attempt();
    }
    if (response.statusCode == 401) {
      token = await tokens.accessToken(forceRefresh: true) ?? _signedOut();
      response = await attempt();
      if (response.statusCode == 401) _signedOut();
    }
    return _decode(response);
  }

  Never _signedOut() {
    onSignedOut?.call();
    throw const ApiException(401, 'unauthorized');
  }

  Future<http.Response> _once(
    String method,
    String path,
    String token,
    Object? body,
    String? idempotencyKey,
    Future<void>? abort,
  ) async {
    final expired = Completer<void>();
    final slow = path == 'chat' || path == 'muhurta/search';
    final timer = Timer(slow ? longTimeout : timeout, expired.complete);
    final request = http.AbortableRequest(
      method,
      Uri.parse('$baseUrl/api/v1/$path'),
      abortTrigger: abort == null
          ? expired.future
          : Future.any([abort, expired.future]),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json';
    if (idempotencyKey != null) {
      request.headers['Idempotency-Key'] = idempotencyKey;
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      return await http.Response.fromStream(await _client.send(request));
    } on http.RequestAbortedException {
      throw ApiException(0, expired.isCompleted ? 'timeout' : 'cancelled');
    } on Exception {
      throw const ApiException(0, 'network');
    } finally {
      timer.cancel();
    }
  }

  dynamic _decode(http.Response response) {
    final ok = response.statusCode < 300;
    if (ok && (response.statusCode == 204 || response.bodyBytes.isEmpty)) {
      return null;
    }
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      body = null;
    }
    if (!ok) {
      final error = body is Map ? body['error'] : null;
      throw ApiException(
        response.statusCode,
        error is Map ? '${error['code']}' : 'generic',
        error is Map ? error['request_id'] as String? : null,
      );
    }
    if (body == null) throw ApiException(response.statusCode, 'generic');
    return body;
  }
}
