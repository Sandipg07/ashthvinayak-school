import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Authenticated client for the tenant-scoped EduNexa API.
/// Configure at build time with EDUNEXA_API_BASE_URL and EDUNEXA_SCHOOL_ID.
class EduNexaApi {
  EduNexaApi({http.Client? client}) : _client = client ?? http.Client();

  static const _baseUrl = String.fromEnvironment('EDUNEXA_API_BASE_URL');
  static const _schoolId = String.fromEnvironment('EDUNEXA_SCHOOL_ID');

  final http.Client _client;

  bool get isConfigured => _baseUrl.isNotEmpty && _schoolId.isNotEmpty;

  bool get isLiveMode {
    if (!isConfigured || Firebase.apps.isEmpty) return false;
    return FirebaseAuth.instance.currentUser != null;
  }

  String? get configurationMessage {
    if (_baseUrl.isEmpty)
      return 'Set EDUNEXA_API_BASE_URL to connect the school API.';
    if (_schoolId.isEmpty)
      return 'Set EDUNEXA_SCHOOL_ID to select the school workspace.';
    return null;
  }

  Future<Map<String, dynamic>> get(String path,
      {Map<String, String>? query}) async {
    final uri = _uri(path, query);
    final response = await _client.get(uri, headers: await _headers());
    return _decode(response);
  }

  Future<Map<String, dynamic>> post(String path, {Object? body}) async {
    final response = await _client.post(
      _uri(path),
      headers: await _headers(json: true),
      body: jsonEncode(body ?? const <String, Object?>{}),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> put(String path, {Object? body}) async {
    final response = await _client.put(
      _uri(path),
      headers: await _headers(json: true),
      body: jsonEncode(body ?? const <String, Object?>{}),
    );
    return _decode(response);
  }

  Future<Map<String, dynamic>> patch(String path, {Object? body}) async {
    final response = await _client.patch(
      _uri(path),
      headers: await _headers(json: true),
      body: jsonEncode(body ?? const <String, Object?>{}),
    );
    return _decode(response);
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final root = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$root/api/v1$normalizedPath')
        .replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers({bool json = false}) async {
    if (!isConfigured)
      throw StateError(configurationMessage ?? 'API is not configured.');
    if (Firebase.apps.isEmpty)
      throw StateError('Firebase Authentication is not initialized.');
    final user = FirebaseAuth.instance.currentUser;
    if (user == null)
      throw StateError('Sign in before using live school data.');
    final token = await user.getIdToken();
    if (token == null || token.isEmpty)
      throw StateError('Could not get a Firebase session token.');
    return <String, String>{
      'Accept': 'application/json',
      'Authorization': 'Bearer $token',
      'X-School-ID': _schoolId,
      if (json) 'Content-Type': 'application/json; charset=UTF-8',
    };
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(response.body);
      payload = decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
    } on FormatException {
      payload = <String, dynamic>{};
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final error = payload['error'];
      final message = error is Map<String, dynamic>
          ? (error['message'] as String? ??
              error['code'] as String? ??
              'Request failed.')
          : 'Request failed (${response.statusCode}).';
      throw EduNexaApiException(message, response.statusCode);
    }
    return payload;
  }

  void close() => _client.close();
}

class EduNexaApiException implements Exception {
  const EduNexaApiException(this.message, this.statusCode);

  final String message;
  final int statusCode;

  @override
  String toString() => message;
}

void logApiError(Object error, StackTrace stackTrace) {
  if (kDebugMode) debugPrint('EduNexa API: $error\n$stackTrace');
}
