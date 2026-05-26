import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // Configured to target the user's active network backend server IP
  static const String baseUrl = 'http://192.168.31.179:3000';

  static const String _keyToken = 'stadium_auth_token';
  static const String _keyUserId = 'stadium_user_id';
  static const String _keyUserEmail = 'stadium_user_email';

  static String? _cachedToken;
  static String? _cachedUserId;
  static String? _cachedUserEmail;

  // Initialize and load cached session credentials
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(_keyToken);
    _cachedUserId = prefs.getString(_keyUserId);
    _cachedUserEmail = prefs.getString(_keyUserEmail);
  }

  // Returns true if user has a running active session
  static bool isAuthenticated() {
    return _cachedToken != null && _cachedToken!.isNotEmpty;
  }

  static String? get userEmail => _cachedUserEmail;
  static String? get userId => _cachedUserId;

  // Core Request headers utility
  static Map<String, String> _getHeaders() {
    return {
      'Content-Type': 'application/json',
      if (_cachedToken != null) 'Authorization': 'Bearer $_cachedToken',
    };
  }

  // Authenticaton / Login Call
  static Future<bool> login(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        if (body['success'] == true) {
          final data = body['data'];
          final token = data['token'] as String;
          final uid = data['user_id'] as String;

          // Save to local persistence
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_keyToken, token);
          await prefs.setString(_keyUserId, uid);
          await prefs.setString(_keyUserEmail, email);

          // Update memory cache
          _cachedToken = token;
          _cachedUserId = uid;
          _cachedUserEmail = email;

          return true;
        }
      }
      return false;
    } catch (_) {
      return false; // network error fallback
    }
  }

  // Authentication / Register Call
  static Future<bool> register(String email) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        if (body['success'] == true) {
          final data = body['data'];
          final token = data['token'] as String;
          final uid = data['user_id'] as String;

          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_keyToken, token);
          await prefs.setString(_keyUserId, uid);
          await prefs.setString(_keyUserEmail, email);

          _cachedToken = token;
          _cachedUserId = uid;
          _cachedUserEmail = email;

          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // Save Parking Coordinates to Backend Cloud DB
  static Future<Map<String, dynamic>?> saveParkingLocation({
    required double latitude,
    required double longitude,
    required String note,
  }) async {
    if (!isAuthenticated()) return null;

    try {
      final response = await http.post(
        Uri.parse('$baseUrl/parking/save'),
        headers: _getHeaders(),
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
          'parking_note': note,
        }),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        if (body['success'] == true) {
          return body['data'] as Map<String, dynamic>;
        }
      }
      return null;
    } catch (_) {
      return null; // fallback to local cache
    }
  }

  // Fetch saved parking coordinates from Backend Cloud DB
  static Future<Map<String, dynamic>?> fetchParkingLocation() async {
    if (!isAuthenticated()) return null;

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/parking/my-location'),
        headers: _getHeaders(),
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final Map<String, dynamic> body = jsonDecode(response.body);
        if (body['success'] == true) {
          return body['data'] as Map<String, dynamic>;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // Clear Session state (Logout)
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserEmail);

    _cachedToken = null;
    _cachedUserId = null;
    _cachedUserEmail = null;
  }
}
