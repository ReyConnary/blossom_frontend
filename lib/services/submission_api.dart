import 'package:blossom_app/services/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'api_config.dart';

class SubmissionApi {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: kApiBaseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
  ))..interceptors.add(AuthInterceptor());

  Future<List<dynamic>> getSubmissionTypes() async {
    final response = await _dio.get('/submission-types');
    return response.data as List<dynamic>;
  }

  // POST /submissions — now multipart, so an optional Proof file can ride along
  Future<int> createSubmission({
    required int submissionTypeId,
    required int personnelId,
    required String title,
    String? description,
    String? filePath,
  }) async {
    final formData = FormData.fromMap({
      'SubmissionTypeID': submissionTypeId,
      'PersonnelID': personnelId,
      'Title': title,
      'Description': description ?? '',
      if (filePath != null)
        'Proof': await MultipartFile.fromFile(filePath, filename: filePath.split('/').last),
    });

    final response = await _dio.post('/submissions', data: formData);
    final id = response.data['SubmissionID'];
    return id is int ? id : int.parse(id.toString());
  }

  Future<List<dynamic>> getSubmissionsForPersonnel(int personnelId) async {
    final response = await _dio.get('/submissions/personnel/$personnelId');
    return response.data as List<dynamic>;
  }

  Future<List<dynamic>> getPendingForPersonnel(int personnelId) async {
    final response = await _dio.get('/submissions/pending/$personnelId');
    return response.data as List<dynamic>;
  }

  Future<List<dynamic>> getDecidedBy(int personnelId) async {
    final response = await _dio.get('/submissions/decided-by/$personnelId');
    return response.data as List<dynamic>;
  }

  Future<List<dynamic>> getAllPending() async {
    final response = await _dio.get('/submissions/all-pending');
    return response.data as List<dynamic>;
  }

  // in SubmissionApi
Future<List<dynamic>> getApprovalChain(int submissionId) async {
  final response = await _dio.get('/submissions/$submissionId/approval-chain');
  return response.data as List<dynamic>;
}



  Future<List<dynamic>> getHistory(int submissionId) async {
    final response = await _dio.get('/submissions/$submissionId/history');
    return response.data as List<dynamic>;
  }

Future<void> submitDecision({
  required int submissionId,
  required String decision,
  required int personnelId,
  bool isOverride = false,
  String? reason,
}) async {
  await _dio.post('/submissions/$submissionId/decision', data: {
    'Decision': decision,
    'PersonnelID': personnelId,
    'IsOverride': isOverride,
    'Reason': reason,
  });
}

Future<Map<String, dynamic>> getSubmissionTypeDetail(int id) async {
  final response = await _dio.get('/submission-types/$id');
  return response.data as Map<String, dynamic>;
}

}