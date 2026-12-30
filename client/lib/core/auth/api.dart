import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String get apiBase {
  final base = const String.fromEnvironment('API_BASE', defaultValue: '') != ''
      ? const String.fromEnvironment('API_BASE')
      : (!kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? 'http://10.0.2.2:3000/api'
          : 'http://127.0.0.1:3000/api');

  final uri = Uri.parse(base);
  if (uri.scheme != 'https' &&
      !(uri.scheme == 'http' &&
          const ['10.0.2.2', '127.0.0.1', 'localhost'].contains(uri.host))) {
    throw const FormatException('Remote API requires HTTPS.');
  }
  return base;
}

typedef Session = ({String userId, String token, String role});
Future<Session> login(String username, String password,
    {http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final response = await c
        .post(Uri.parse('$apiBase/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'username': username, 'password': password}))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const FormatException('Check your sign-in details.');
    }
    if (response.statusCode != 200) {
      throw const FormatException('Sign-in unavailable. Please retry.');
    }
    final data = jsonDecode(response.body);
    if (data
        case {'userId': String id, 'role': String role, 'token': String token}
        when id.trim().isNotEmpty &&
            token.trim().isNotEmpty &&
            const ['child', 'teacher', 'admin'].contains(role)) {
      return (userId: id, token: token, role: role);
    }
    throw const FormatException('Invalid sign-in response.');
  } finally {
    if (client == null) c.close();
  }
}
