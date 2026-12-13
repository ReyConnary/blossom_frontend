// lib/services/auth_interceptor.dart
import 'package:dio/dio.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_api.dart';
import 'auth_service.dart';
import '../pages/login_page.dart';

class AuthInterceptor extends Interceptor {
  static Future<bool>? _refreshing; // shared across all XApi instances' interceptors

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != 401) {
      handler.next(err);
      return;
    }

    // Dedupe: if a refresh is already in flight from another failed request,
    // just wait for that one instead of starting a second.
    _refreshing ??= _attemptRefresh();
    final success = await _refreshing!;
    _refreshing = null; // reset for next time this happens

    if (!success) {
      await AuthService.logout();
      Get.offAll(() => const LoginPage());
      handler.next(err);
      return;
    }

    // Refresh worked — retry the original request with the new token
    try {
      final prefs = await SharedPreferences.getInstance();
      final newToken = prefs.getString('token');
      final retryOptions = err.requestOptions;
      retryOptions.headers['Authorization'] = 'Bearer $newToken';

      final dio = Dio(); // plain instance, no interceptor, avoids re-triggering this logic
      final retryResponse = await dio.fetch(retryOptions);
      handler.resolve(retryResponse);
    } catch (e) {
      handler.next(err); // retry itself failed, give up and surface original error
    }
  }

  static Future<bool> _attemptRefresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refresh_token');
      if (refreshToken == null) return false;

      final authApi = AuthApi();
      final data = await authApi.refresh(refreshToken);

      await prefs.setString('token', data['token']);
      await prefs.setString('refresh_token', data['refresh_token']);
      return true;
    } catch (e) {
      return false;
    }
  }
}