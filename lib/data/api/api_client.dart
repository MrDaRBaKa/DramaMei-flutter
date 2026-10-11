// Copyright (c) 2026 Mahmoud Fouda. All rights reserved.
// Contact: mahmoud0019@gmail.com
// First-party portions: LICENSE.md; third-party portions retain their licenses.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import '../../core/env/app_environment.dart';

class ApiFailure implements Exception {
  const ApiFailure(this.code, {this.status = 0});
  final String code;
  final int status;
  String get message => switch (code) {
        'MEDIA_NOT_CONFIGURED' =>
          'Video delivery is not configured in this development environment.',
        'EPISODE_LOCKED' => 'Unlock this episode before playback.',
        'EPISODE_PREREQUISITE_REQUIRED' =>
          'Unlock earlier paid episodes in this series first.',
        'INSUFFICIENT_COINS' =>
          'Not enough eligible Coins. Refresh your wallet and try again.',
        'UNAUTHENTICATED' ||
        'INVALID_CREDENTIALS' =>
          'Sign in again or check your email and password.',
        'PASSWORD_CHANGE_REQUIRED' => 'Change your password to continue.',
        'REWARDS_DISABLED' => 'Rewards are currently unavailable.',
        'REWARD_LIMIT_REACHED' =>
          'The reward limit has been reached. Try again later.',
        'TASK_NOT_ELIGIBLE' => 'Task conditions are not fulfilled.',
        'SUBSCRIPTION_COVERS_EPISODE' =>
          'Your active VIP already permits playback. No Coins were charged.',
        'AD_UNAVAILABLE' => 'No ad is available right now.',
        'BILLING_NOT_CONFIGURED' =>
          'Payments are not configured. No charges or activation are possible.',
        'ACCOUNT_DISABLED' => 'This account is disabled.',
        'VALIDATION_ERROR' =>
          'Check the form. Registration requires a name and a 12-character password with mixed case, a number and a symbol.',
        'NOT_FOUND' => 'This content is unavailable or unpublished.',
        'RATE_LIMITED' => 'Too many requests. Wait before trying again.',
        'TIMEOUT' =>
          'The request timed out. Retry; an unlock retry uses the same key.',
        'CONNECTIVITY' =>
          'Cannot reach the local API. Check the server and emulator connection.',
        'CANCELLED' => 'Request cancelled.',
        'UNSUPPORTED' => 'This feature is not supported by the current API.',
        _ => 'The API request failed. Refresh and try again.',
      };
  @override
  String toString() => message;
}

class ApiConfig {
  ApiConfig(String value, {bool isRelease = !kDebugMode}) {
    final uri = Uri.parse(value);
    if (isRelease ||
        uri.scheme != 'http' ||
        !['10.0.2.2', '127.0.0.1', 'localhost'].contains(uri.host) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !['', '/', '/api/v1', '/api/v1/'].contains(uri.path)) {
      throw ArgumentError(
        'LOCAL_API requires a debug build and a loopback/emulator HTTP origin.',
      );
    }
    origin = uri.replace(path: '/', query: null, fragment: null);
    base = origin.resolve('api/v1/');
  }

  /// Production uses DNS and TLS; native clients never contain server secrets.
  ApiConfig.production(String value) {
    final uri = Uri.parse(value);
    final host = uri.host;
    if (uri.scheme != 'https' ||
        !host.contains('.') ||
        InternetAddress.tryParse(host) != null ||
        !RegExp(r'^[a-zA-Z0-9.-]+$').hasMatch(host) ||
        host.split('.').any(
              (label) =>
                  label.isEmpty || label.startsWith('-') || label.endsWith('-'),
            ) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !['', '/', '/api/v1', '/api/v1/'].contains(uri.path)) {
      throw ArgumentError(
        'Production API requires an HTTPS DNS origin without credentials.',
      );
    }
    origin = uri.replace(path: '/', query: null, fragment: null);
    base = origin.resolve('api/v1/');
  }
  late final Uri origin;
  late final Uri base;
  factory ApiConfig.fromDefines() {
    if (buildEnvironment == AppEnvironment.production) {
      return ApiConfig.production(
        const String.fromEnvironment(
          'API_BASE_URL',
          defaultValue: 'https://api.dramamei.online',
        ),
      );
    }
    return ApiConfig(
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://10.0.2.2:8000',
      ),
    );
  }
}

class ApiCancellation {
  final Completer<void> _cancel = Completer<void>();
  bool get cancelled => _cancel.isCompleted;
  void cancel() {
    if (!cancelled) _cancel.complete();
  }
}

class ApiResponse {
  const ApiResponse(this.status, this.body);
  final int status;
  final String body;
}

abstract class ApiTransport {
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Object? body,
    Duration timeout,
    ApiCancellation? cancellation,
  );
  void close();
}

class IoApiTransport implements ApiTransport {
  final HttpClient _http = HttpClient();
  @override
  Future<ApiResponse> send(
    Uri uri,
    String method,
    Map<String, String> headers,
    Object? body,
    Duration timeout,
    ApiCancellation? cancellation,
  ) async {
    HttpClientRequest? active;
    var ended = false;
    final operation = () async {
      active = await _http.openUrl(method, uri);
      if (ended || cancellation?.cancelled == true) {
        active!.abort();
        throw const ApiFailure('CANCELLED');
      }
      active!.followRedirects =
          false; // Never forward a bearer token to a redirect.
      headers.forEach((key, value) => active!.headers.set(key, value));
      if (body != null) active!.write(jsonEncode(body));
      final response = await active!.close();
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
        if (bytes.length > 2 * 1024 * 1024) {
          active!.abort();
          throw const ApiFailure('INVALID_RESPONSE');
        }
      }
      return ApiResponse(response.statusCode, utf8.decode(bytes));
    }();
    final cancelled = cancellation?._cancel.future.then<ApiResponse>((_) {
      ended = true;
      active?.abort();
      throw const ApiFailure('CANCELLED');
    });
    try {
      return await (cancelled == null
              ? operation
              : Future.any([operation, cancelled]))
          .timeout(timeout);
    } on TimeoutException {
      ended = true;
      active?.abort();
      throw const ApiFailure('TIMEOUT');
    } on SocketException {
      throw const ApiFailure('CONNECTIVITY');
    } on HttpException {
      throw const ApiFailure('CONNECTIVITY');
    }
  }

  @override
  void close() => _http.close(force: true);
}

class ApiPage<T> {
  const ApiPage(this.items, this.page, this.lastPage);
  final List<T> items;
  final int page;
  final int lastPage;
  bool get hasNext => page < lastPage;
}

Map<String, dynamic> apiMap(Object? value) =>
    Map<String, dynamic>.from(value as Map);

/// SQL timestamps without an offset are UTC in this API, never device-local time.
DateTime apiTimestamp(String value) {
  final parsed = DateTime.parse(value);
  if (RegExp(r'(Z|[+-]\d{2}:?\d{2})$').hasMatch(value)) return parsed.toUtc();
  return DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  );
}

class ApiClient {
  ApiClient(
    this.config, {
    ApiTransport? transport,
    this.timeout = const Duration(seconds: 15),
  }) : transport = transport ?? IoApiTransport();
  final ApiConfig config;
  final ApiTransport transport;
  final Duration timeout;
  String? token;
  Future<void> Function()? onInvalidSession;

  Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? body,
    bool authenticated = false,
    String? idempotencyKey,
    Map<String, String>? query,
    ApiCancellation? cancellation,
  }) async {
    if (cancellation?.cancelled == true) throw const ApiFailure('CANCELLED');
    final uri = config.base.resolve(path).replace(queryParameters: query);
    if (uri.origin != config.base.origin ||
        !uri.path.startsWith(config.base.path)) {
      throw ArgumentError('API path escaped configured origin.');
    }
    final sentToken = token;
    if (authenticated && sentToken == null) {
      throw const ApiFailure('UNAUTHENTICATED', status: 401);
    }
    final response = await transport.send(
      uri,
      method,
      {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (authenticated) 'Authorization': 'Bearer $sentToken',
        if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
      },
      body,
      timeout,
      cancellation,
    );
    Map<String, dynamic> envelope;
    try {
      envelope = apiMap(jsonDecode(response.body));
    } catch (_) {
      throw ApiFailure('INVALID_RESPONSE', status: response.status);
    }
    if (response.status < 200 || response.status >= 300) {
      final error = envelope['error'] is Map
          ? apiMap(envelope['error'])
          : <String, dynamic>{};
      if (authenticated &&
          token == sentToken &&
          (response.status == 401 || error['code'] == 'ACCOUNT_DISABLED')) {
        await onInvalidSession?.call();
      }
      final code = error['code'] as String? ?? 'HTTP_ERROR';
      throw ApiFailure(
        code.startsWith('HTTP_')
            ? switch (response.status) {
                404 => 'NOT_FOUND',
                429 => 'RATE_LIMITED',
                _ => code
              }
            : code,
        status: response.status,
      );
    }
    if (!envelope.containsKey('data')) {
      throw const ApiFailure('INVALID_RESPONSE');
    }
    return envelope;
  }

  Future<ApiPage<T>> page<T>(
    String path,
    T Function(Map<String, dynamic>) parse, {
    int page = 1,
    int perPage = 20,
    bool authenticated = false,
    Map<String, String> query = const {},
    ApiCancellation? cancellation,
  }) async {
    final result = await request(
      'GET',
      path,
      authenticated: authenticated,
      query: {...query, 'page': '$page', 'per_page': '$perPage'},
      cancellation: cancellation,
    );
    final meta = apiMap(result['meta']);
    return ApiPage(
      (result['data'] as List).map((e) => parse(apiMap(e))).toList(),
      meta['page'] as int,
      meta['last_page'] as int,
    );
  }

  Future<List<Map<String, dynamic>>> all(
    String path, {
    bool authenticated = true,
  }) async {
    final rows = <Map<String, dynamic>>[];
    var number = 1;
    while (true) {
      final result = await page(
        path,
        apiMap,
        page: number,
        perPage: 50,
        authenticated: authenticated,
      );
      rows.addAll(result.items);
      if (!result.hasNext) return rows;
      if (++number > 10000) throw const ApiFailure('INVALID_RESPONSE');
    }
  }

  void close() => transport.close();
}
