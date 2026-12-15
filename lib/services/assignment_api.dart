import 'package:blossom_app/services/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'api_config.dart';

class AssignmentApi {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: kApiBaseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
  ))..interceptors.add(AuthInterceptor());

  // POST /assignments
  Future<int> createAssignment({
    required int issuerId,
    required int receiverId,
    required String title,
    String? description,
    bool completionProofRequired = false,
    String? deadline,
  }) async {
    final response = await _dio.post('/assignments', data: {
      'IssuerID': issuerId,
      'ReceiverID': receiverId,
      'Title': title,
      'Description': description ?? '',
      'CompletionProofRequired': completionProofRequired,
      'Deadline': deadline,
    });
    final id = response.data['AssignmentID'];
    return id is int ? id : int.parse(id.toString());
  }

  // POST /assignments/{id}/start  (Assigned -> InProgress)
  Future<void> start(int assignmentId) async {
    await _dio.post('/assignments/$assignmentId/start');
  }

  // POST /assignments/{id}/complete  (InProgress -> Completed)
  // filePath is optional — only needed when CompletionProofRequired is true.
  Future<void> complete(int assignmentId, {String? filePath}) async {
    if (filePath != null) {
      final formData = FormData.fromMap({
        'proof': await MultipartFile.fromFile(filePath),
      });
      await _dio.post('/assignments/$assignmentId/complete', data: formData);
    } else {
      await _dio.post('/assignments/$assignmentId/complete');
    }
  }

  // POST /assignments/{id}/verify  (Completed -> Verified)
  Future<void> verify(int assignmentId, {required int personnelId}) async {
    await _dio.post('/assignments/$assignmentId/verify', data: {
      'PersonnelID': personnelId,
    });
  }

  // POST /assignments/{id}/reject  (Completed -> Rejected)
Future<void> reject(int assignmentId, {required int personnelId, String? reason}) async {
  await _dio.post('/assignments/$assignmentId/reject', data: {
    'PersonnelID': personnelId,
    'Reason': reason,
  });
}

  // POST /assignments/{id}/resubmit  (Rejected -> InProgress)
  Future<void> resubmit(int assignmentId) async {
    await _dio.post('/assignments/$assignmentId/resubmit');
  }

  // GET /assignments/receiver/{id}
  Future<List<dynamic>> getForReceiver(int personnelId) async {
    final response = await _dio.get('/assignments/receiver/$personnelId');
    return response.data as List<dynamic>;
  }

  // GET /assignments/issuer/{id}
  Future<List<dynamic>> getForIssuer(int personnelId) async {
    final response = await _dio.get('/assignments/issuer/$personnelId');
    return response.data as List<dynamic>;
  }

  // GET /assignments/pending-verification/{id}
  Future<List<dynamic>> getPendingVerification(int personnelId) async {
    final response = await _dio.get('/assignments/pending-verification/$personnelId');
    return response.data as List<dynamic>;
  }

Future<List<dynamic>> getAllPending() async {
  final response = await _dio.get('/assignments/all-pending');
  return response.data as List<dynamic>;
}

Future<void> overrideDecision({
  required int assignmentId,
  required String decision,
  String? reason,
}) async {
  await _dio.post('/assignments/$assignmentId/override', data: {
    'Decision': decision,
    'Reason': reason,
  });
}
}