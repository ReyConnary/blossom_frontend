// lib/services/auth_service.dart
import 'package:blossom_app/services/admin_api.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'auth_api.dart';
import 'current_user.dart';

class AuthResult {
  final bool success;
  final String? errorMessage;
  AuthResult.success()
      : success = true,
        errorMessage = null;
  AuthResult.failure(this.errorMessage) : success = false;
}

class AuthService {
  static final AuthApi _authApi = AuthApi();

  static Future<AuthResult> login(String email, String password) async {
    try {
      final data = await _authApi.login(email: email, password: password);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', data['token']);
      await prefs.setString('refresh_token', data['refresh_token']);
      await prefs.setInt('personnel_id', data['personnel_id']);
      await prefs.setString('full_name', data['full_name']);

      await prefs.setInt('clearance_id', data['clearance_id']);
      CurrentUser.clearanceId = data['clearance_id'];

      // picture can be null (no photo uploaded yet), so store/compare carefully
      final picture = data['picture'] as String?;
      await prefs.setString('picture', picture ?? '');
      CurrentUser.picture = (picture == null || picture.isEmpty) ? null : picture;

      CurrentUser.personnelId = data['personnel_id'];
      CurrentUser.fullName = data['full_name'];

      return AuthResult.success();
    } on DioException catch (e) {
  debugPrint('[AUTH_SERVICE] Dio error: ${e.message}');
  debugPrint('[AUTH_SERVICE] Status: ${e.response?.statusCode}');
  debugPrint('[AUTH_SERVICE] Response type: ${e.response?.data.runtimeType}');
  debugPrint('[AUTH_SERVICE] Response: ${e.response?.data}');

  final responseData = e.response?.data;

  final message = responseData is Map
      ? responseData['message']?.toString() ??
          'Login failed. Please try again.'
      : 'Login failed. Server returned an unexpected response.';

  return AuthResult.failure(message);
    } catch (e, stack) {
      debugPrint('[AUTH_SERVICE] UNEXPECTED ERROR: $e');
      debugPrint('[AUTH_SERVICE] STACK TRACE:\n$stack');
      return AuthResult.failure('Something went wrong.');
    }
  }

  static Future<bool> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final clearanceId = prefs.getInt('clearance_id');
    final picture = prefs.getString('picture');
    if (token == null) return false;

    CurrentUser.personnelId = prefs.getInt('personnel_id');
    CurrentUser.fullName = prefs.getString('full_name') ?? '';
    CurrentUser.clearanceId = clearanceId;
    CurrentUser.picture = (picture == null || picture.isEmpty) ? null : picture;
    return true;
  }

static Future<void> refreshCurrentUser() async {
  try {
    final adminApi = AdminApi();
    final data = await adminApi.getPersonnelById(CurrentUser.personnelId!);
    debugPrint('[REFRESH_USER] raw data: $data'); // confirm the real keys while testing

    final prefs = await SharedPreferences.getInstance();

    final clearanceId = data['ClearanceID'] is String
        ? int.parse(data['ClearanceID'])
        : data['ClearanceID'] as int;
    await prefs.setInt('clearance_id', clearanceId);
    CurrentUser.clearanceId = clearanceId;

    final picture = data['Picture'] as String?;
    await prefs.setString('picture', picture ?? '');
    CurrentUser.picture = (picture == null || picture.isEmpty) ? null : picture;

    CurrentUser.fullName = data['FullName'] as String;
  } catch (e) {
    debugPrint('[REFRESH_USER] error: $e');
  }
}

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    CurrentUser.personnelId = null;
    CurrentUser.fullName = '';
    CurrentUser.clearanceId = null;
    CurrentUser.picture = null;
  }
}