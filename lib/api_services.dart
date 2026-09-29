import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ApiService {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://158.62.33.112:5000/api',
  );
  static const _storage = FlutterSecureStorage();

  // ── Token helpers ──────────────────────────────
  static Future<void> saveToken(String token) async {
    await _storage.write(key: 'caresync_token', value: token);
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: 'caresync_token');
  }

  static Future<void> clearToken() async {
    await _storage.delete(key: 'caresync_token');
  }

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // ── Register ───────────────────────────────────
  static Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    String? contactNumber,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/users/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
        'contactNumber': contactNumber,
      }),
    );
    final result = _handleResponse(response);
    final data = result['data'] as Map<String, dynamic>;
    final token = data['token'] as String?;
    if (token != null) await saveToken(token);
    return data;
  }

  // ── Login ──────────────────────────────────────
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/users/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    final result = _handleResponse(response);
    final data = result['data'];
    if (data['token'] != null) {
      await saveToken(data['token']);
    }
    return data;
  }

  static Future<Map<String, dynamic>> getMe() async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/me'),
      headers: await _authHeaders(),
    );
    final result = _handleResponse(response);
    return result['data'];
  }

  // ── Doctors ────────────────────────────────────
  static Future<List<dynamic>> getDoctors() async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/doctors'),
      headers: await _authHeaders(),
    );
    final result = _handleResponse(response);
    return result['data'];
  }

  static Future<DateTime> getSystemTime() async {
    final response = await http
        .get(Uri.parse('$baseUrl/system/time'))
        .timeout(const Duration(seconds: 5));
    final result = _handleResponse(response);
    return DateTime.parse(result['data']['currentTime'] as String).toLocal();
  }

  // ── Slots ──────────────────────────────────────
  static Future<List<dynamic>> getSlots({
    required String doctorId,
    required String date, // format: yyyy-MM-dd
  }) async {
    final uri = Uri.parse('$baseUrl/slots').replace(
      queryParameters: {
        'doctorId': doctorId,
        'date': date,
        'status': 'Available',
      },
    );
    final response = await http.get(uri, headers: await _authHeaders());
    final result = _handleResponse(response);
    return result['data'];
  }

  // ── Book appointment ───────────────────────────
  static Future<Map<String, dynamic>> bookAppointment({
    required String doctorId,
    required String date,
    required String timeSlot,
    required String slotId,
    required String reason,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/appointments'),
      headers: await _authHeaders(),
      body: jsonEncode({
        'doctorId': doctorId,
        'date': date,
        'timeSlot': timeSlot,
        'slotId': slotId,
        'reason': reason,
      }),
    );
    final result = _handleResponse(response);
    return result['data'];
  }

  // ── My appointments ────────────────────────────
  static Future<List<dynamic>> getMyAppointments() async {
    final response = await http.get(
      Uri.parse('$baseUrl/appointments'),
      headers: await _authHeaders(),
    );
    final result = _handleResponse(response);
    return result['data'];
  }

  // ── Cancel appointment ─────────────────────────
  static Future<Map<String, dynamic>> cancelAppointment(
    String id, {
    String? reason,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/appointments/$id/cancel'),
      headers: await _authHeaders(),
      body: jsonEncode({'reason': reason ?? 'Cancelled by patient'}),
    );
    final result = _handleResponse(response);
    return result['data'];
  }

  // ── Shared error/response handling ─────────────
  static Map<String, dynamic> _handleResponse(http.Response response) {
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } on FormatException {
      throw Exception(
        'The server returned an invalid response (${response.statusCode}).',
      );
    }
    if (data is! Map<String, dynamic>) {
      throw Exception('The server returned an unexpected response.');
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        data['message'] ??
            data['error'] ??
            'Request failed (${response.statusCode})',
      );
    }
    return data;
  }
}
