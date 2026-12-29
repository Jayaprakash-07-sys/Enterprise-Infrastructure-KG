import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

class AuthService {
  // Android emulator address for the local FastAPI backend.
  // We will replace this with the deployed HTTPS address later.
  static const String baseUrl = 'http://10.0.2.2:8000';

  static const FlutterSecureStorage _storage =
      FlutterSecureStorage();

  static const String _tokenKey = 'jwt_access_token';

  Future<bool> login(String email, String password) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/login'),
            headers: {
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {
              'username': email.trim(),
              'password': password,
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final token = data['access_token'];

        if (token == null || token.toString().isEmpty) {
          throw Exception('Authentication token missing');
        }

        await _storage.write(
          key: _tokenKey,
          value: token.toString(),
        );

        return true;
      }

      if (response.statusCode == 401) {
        throw Exception('Invalid email or password');
      }

      throw Exception(
        'Login failed. Server response: ${response.statusCode}',
      );
    } catch (error) {
      if (error is Exception) {
        rethrow;
      }

      throw Exception('Unable to connect to authentication server');
    }
  }

  Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }
  Future<bool> validateSession() async {
  final token = await getToken();

  if (token == null || token.isEmpty) {
    return false;
  }

  final response = await http.get(
    Uri.parse('$baseUrl/api/me'),
    headers: {
      'Authorization': 'Bearer $token',
    },
  ).timeout(const Duration(seconds: 15));

  if (response.statusCode == 200) {
    return true;
  }

  if (response.statusCode == 401) {
    await logout();
    return false;
  }

  throw Exception('Unable to verify login session.');
}

  Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
  }
}