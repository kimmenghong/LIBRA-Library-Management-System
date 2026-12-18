import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

typedef J = Map<String, dynamic>;

class Api {
  Api({http.Client? client}) : client = client ?? http.Client();
  final http.Client client;
  String? token;
  static String get base {
    const b = String.fromEnvironment('LIBRA_API');
    if (b.isNotEmpty) return b;
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080/api'
        : 'http://localhost:8080/api';
  }

  Future<dynamic> send(String method, String path, [J? json]) async {
    final r = http.Request(method, Uri.parse('$base$path'));
    if (token != null) r.headers['Authorization'] = 'Bearer $token';
    r.headers['Accept'] = 'application/json';
    if (json != null) {
      r.headers['Content-Type'] = 'application/json';
      r.bodyBytes = utf8.encode(jsonEncode(json));
    }
    final x = await http.Response.fromStream(
      await client.send(r).timeout(const Duration(seconds: 12)),
    ).timeout(const Duration(seconds: 12));
    final raw = utf8.decode(x.bodyBytes);
    dynamic data;
    if (raw.isNotEmpty) {
      try {
        data = jsonDecode(raw);
      } on FormatException {
        throw const ApiError('Could not read the server response.');
      }
    }
    if (x.statusCode < 200 || x.statusCode >= 300) {
      final m = data is Map ? data['message'] : null;
      throw ApiError(
        m is String && m.isNotEmpty
            ? m
            : 'The request could not be completed (${x.statusCode}).',
      );
    }
    return data;
  }

  Future<J> get(String p) async => (await send('GET', p)) as J;
  Future<List<J>> list(String p) async =>
      ((await send('GET', p)) as List).cast<J>();
}

class ApiError implements Exception {
  const ApiError(this.message);
  final String message;
}
