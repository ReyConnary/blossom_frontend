import 'dart:io';

import 'package:blossom_app/services/auth_interceptor.dart';
import 'package:dio/dio.dart';
import 'api_config.dart';
import '../services/current_user.dart';

class AdminApi {
  final Dio _dio = Dio(BaseOptions(
    baseUrl: kApiBaseUrl,
    connectTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 60),
  ))..interceptors.add(AuthInterceptor());

  // GET /personnel — full list for the Admin table
  Future<List<dynamic>> getAllPersonnel() async {
    final response = await _dio.get('/personnel');
    return response.data as List<dynamic>;
  }

  // GET /clearances — for the role dropdown
  Future<List<dynamic>> getClearances() async {
    final response = await _dio.get('/clearances');
    return response.data as List<dynamic>;
  }

  // GET /personnel (reused client-side as the Supervisor picker source —
  // Admin can assign any active Personnel as a supervisor, unlike the
  // Assignment flow which restricts to direct reports only)
  Future<List<dynamic>> getAllPersonnelForPicker() => getAllPersonnel();

  // POST /personnel
  Future<int> createPersonnel({
    required String fullName,
    required String email,
    required String password,
    required int clearanceId,
    int? supervisorId,
    String? phoneNo,
    required String dateJoined, // 'YYYY-MM-DD'
  }) async {
    final response = await _dio.post('/personnel', data: {
      'FullName': fullName,
      'Email': email,
      'Password': password,
      'ClearanceID': clearanceId,
      'SupervisorID': supervisorId,
      'PhoneNo': phoneNo ?? '',
      'DateJoined': dateJoined,
    });
    final id = response.data['PersonnelID'];
    return id is int ? id : int.parse(id.toString());
  }

  // PUT /personnel/{id}
  // Pass null for any field you don't want to change. Password is only
  // updated if a non-null, non-empty value is provided.
  Future<void> updatePersonnel({
    required int personnelId,
    String? fullName,
    String? email,
    String? password,
    int? clearanceId,
    int? supervisorId,
    String? phoneNo,
    String? dateJoined,
  }) async {
    final data = <String, dynamic>{};
    if (fullName != null) data['FullName'] = fullName;
    if (email != null) data['Email'] = email;
    if (password != null && password.isNotEmpty) data['Password'] = password;
    if (clearanceId != null) data['ClearanceID'] = clearanceId;
    if (supervisorId != null) data['SupervisorID'] = supervisorId;
    if (phoneNo != null) data['PhoneNo'] = phoneNo;
    if (dateJoined != null) data['DateJoined'] = dateJoined;

    await _dio.put('/personnel/$personnelId', data: data);
  }

  // PUT /personnel/{id}/deactivate
  Future<void> deactivatePersonnel(int personnelId) async {
    await _dio.put('/personnel/$personnelId/deactivate');
  }

Future<void> uploadPicture(int personnelId, File imageFile) async {
  final formData = FormData.fromMap({
    'Picture': await MultipartFile.fromFile(imageFile.path, filename: imageFile.path.split('/').last),
  });
  await _dio.post('/personnel/$personnelId/picture', data: formData);
}

  Future<Map<String, dynamic>> getPersonnelById(int personnelId) async {
    final response = await _dio.get('/personnel/$personnelId');
    return response.data as Map<String, dynamic>;
  }

// in AdminApi
Future<int> createSubmissionType({
  required String title,
  String? description,
  required bool proofRequired,
}) async {
  final response = await _dio.post('/submission-types', data: {
    'PersonnelID': CurrentUser.personnelId,
    'Title': title,
    'Description': description ?? '',
    'ProofRequired': proofRequired,
  });
  final id = response.data['SubmissionTypeID'];
  return id is int ? id : int.parse(id.toString());
}

Future<void> createApprovalStep({
  required int submissionTypeId,
  required int stepNumber,
  required int clearanceId,
}) async {
  await _dio.post('/submission-types/$submissionTypeId/steps', data: {
    'StepNumber': stepNumber,
    'ClearanceID': clearanceId,
  });
}

// in AdminApi
Future<List<dynamic>> getAllSubmissionTypes() async {
  final response = await _dio.get('/submission-types/all');
  return response.data as List<dynamic>;
}

Future<void> deactivateSubmissionType(int id) async {
  await _dio.put('/submission-types/$id/deactivate');
}

Future<Map<String, dynamic>> getDashboardStats() async {
  final response = await _dio.get('/dashboard/admin-stats');
  return response.data['data'] as Map<String, dynamic>;
}
}
