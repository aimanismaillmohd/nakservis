import '../i18n.dart';
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// An error answer from the NAKservis API, or a failure to reach it
/// (`statusCode == 0`).
class ApiException implements Exception {
  ApiException(
    this.statusCode,
    this.message, {
    this.errors = const {},
    this.retryAfter,
    this.body = const {},
  });

  final int statusCode;
  final String message;

  /// Validation errors per field (HTTP 422).
  final Map<String, List<String>> errors;

  /// Seconds to wait before trying again (HTTP 429).
  final int? retryAfter;

  /// The decoded JSON body, for endpoint-specific details.
  final Map<String, dynamic> body;

  bool get isNetwork => statusCode == 0;

  String? fieldError(String field) {
    final list = errors[field];
    return (list == null || list.isEmpty) ? null : list.first;
  }

  @override
  String toString() => 'ApiException($statusCode, $message)';
}

/// Thin JSON client for `/api/v1`. Sends the bearer token when one is set.
class ApiClient {
  ApiClient({
    required String baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
  })  : baseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl,
        _http = httpClient ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _http;

  /// Bearer token for authenticated calls.
  String? token;

  /// Called when an authenticated call answers 401 (token revoked or expired).
  void Function()? onUnauthorized;

  Future<dynamic> get(String path, {Map<String, String>? query}) => _send('GET', path, query: query);

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send('POST', path, body: body);

  Future<dynamic> put(String path, Map<String, dynamic> body) => _send('PUT', path, body: body);

  Future<dynamic> _send(String method, String path, {Map<String, dynamic>? body, Map<String, String>? query}) async {
    var uri = Uri.parse('$baseUrl$path');
    if (query != null && query.isNotEmpty) {
      uri = uri.replace(queryParameters: {...uri.queryParameters, ...query});
    }

    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json'
      ..headers['Accept-Language'] = currentLanguage;
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request).timeout(timeout));
    } on TimeoutException {
      throw ApiException(0, 'NAKservis is taking too long to answer. Please try again.');
    } catch (_) {
      throw ApiException(0, "Can't reach NAKservis. Check your internet connection and try again.");
    }

    dynamic decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = jsonDecode(response.body);
      } on FormatException {
        decoded = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final map = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    final errors = <String, List<String>>{};
    final rawErrors = map['errors'];
    if (rawErrors is Map) {
      rawErrors.forEach((key, value) {
        errors['$key'] = value is List ? value.map((e) => '$e').toList() : ['$value'];
      });
    }
    final retryAfter = map['retry_after'] is num
        ? (map['retry_after'] as num).toInt()
        : int.tryParse(response.headers['retry-after'] ?? '');

    if (response.statusCode == 401 && token != null) {
      onUnauthorized?.call();
    }

    throw ApiException(
      response.statusCode,
      (map['message'] as String?) ?? _defaultMessage(response.statusCode),
      errors: errors,
      retryAfter: retryAfter,
      body: map,
    );
  }

  static String _defaultMessage(int status) => switch (status) {
        401 => 'Please sign in again.',
        403 => "You don't have access to this.",
        404 => 'Not found.',
        429 => 'Too many attempts. Please wait and try again.',
        >= 500 => 'Something went wrong on our side. Please try again.',
        _ => 'Something went wrong. Please try again.',
      };
}

/// Laravel API resources wrap single items and lists in `{"data": …}`.
dynamic unwrapData(dynamic json) => (json is Map<String, dynamic> && json.containsKey('data')) ? json['data'] : json;
