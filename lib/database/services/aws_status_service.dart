import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../services/auth_service.dart';

class AwsStatusService {
  static const String apiUrl =
      'http://10.0.2.2:8000/api/aws-status';

  final AuthService _authService = AuthService();

  Future<Map<String, dynamic>> fetchAwsStatus() async {
    try {
      final token = await _authService.getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Please log in again.');
      }

      final response = await http
          .get(
            Uri.parse(apiUrl),
            headers: {
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }

      if (response.statusCode == 401) {
        throw Exception('Session expired. Please log in again.');
      }

      throw Exception('AWS API error: ${response.statusCode}');
    } catch (e) {
      throw Exception('Failed to fetch AWS status: $e');
    }
  }
}
