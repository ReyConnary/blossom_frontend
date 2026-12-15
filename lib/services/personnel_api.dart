import 'package:blossom_app/services/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'api_config.dart';

class PersonnelApi {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: kApiBaseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
  ))..interceptors.add(AuthInterceptor());

  // GET /personnel/subordinates/{supervisorId} — this Issuer's direct reports
  Future<List<dynamic>> getSubordinates(int supervisorId) async {
    final response = await _dio.get('/personnel/subordinates/$supervisorId');
    return response.data as List<dynamic>;
  }
}
