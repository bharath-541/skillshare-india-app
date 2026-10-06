import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final String message;
  final int status;
  const ApiException(this.message, [this.status = 0]);
  @override
  String toString() => message;
}

class ApiClient {
  final http.Client client;
  final FlutterSecureStorage storage;
  final String baseUrl;
  String? token;
  ApiClient({
    http.Client? client,
    FlutterSecureStorage? storage,
    String? baseUrl,
  }) : client = client ?? http.Client(),
       storage = storage ?? const FlutterSecureStorage(),
       baseUrl =
           baseUrl ??
           const String.fromEnvironment('API_BASE_URL', defaultValue: '') {
    if (this.baseUrl.isNotEmpty && !Uri.parse(this.baseUrl).hasScheme) {
      throw ArgumentError('API_BASE_URL must include http:// or https://');
    }
  }
  String get origin => baseUrl.isNotEmpty
      ? baseUrl.replaceFirst(RegExp(r'/$'), '')
      : !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? 'http://10.0.2.2:8000'
      : 'http://127.0.0.1:8000';

  Future<void> restore() async {
    token = await storage.read(key: 'skillshare_session');
  }

  Future<void> setToken(String? value) async {
    if (value == null) {
      await storage.delete(key: 'skillshare_session');
    } else {
      await storage.write(key: 'skillshare_session', value: value);
    }
    token = value;
  }

  Future<dynamic> request(
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    try {
      final request = http.Request(method, Uri.parse('$origin/api$path'));
      request.headers['Content-Type'] = 'application/json; charset=utf-8';
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      if (body != null) request.body = jsonEncode(body);
      final response = await http.Response.fromStream(
        await client.send(request).timeout(const Duration(seconds: 20)),
      ).timeout(const Duration(seconds: 20));
      final decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      if (response.statusCode >= 400) {
        final detail = decoded is Map ? decoded['detail'] : null;
        throw ApiException(
          detail is String ? detail : 'Check your entries and try again.',
          response.statusCode,
        );
      }
      return decoded;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        'Cannot reach the server. Check your connection and retry.',
      );
    }
  }

  void close() => client.close();
}
