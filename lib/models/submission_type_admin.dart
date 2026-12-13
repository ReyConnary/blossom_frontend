// lib/models/submission_type_admin.dart
class SubmissionTypeAdmin {
  final int submissionTypeId;
  final String title;
  final String? description;
  final bool isActive;

  SubmissionTypeAdmin({
    required this.submissionTypeId,
    required this.title,
    this.description,
    required this.isActive,
  });

  factory SubmissionTypeAdmin.fromJson(Map<String, dynamic> json) {
    return SubmissionTypeAdmin(
      submissionTypeId: json['SubmissionTypeID'] is String
          ? int.parse(json['SubmissionTypeID'])
          : json['SubmissionTypeID'] as int,
      title: json['Title'] as String,
      description: json['Description'] as String?,
      isActive: json['IsActive'] == true || json['IsActive'] == 1 || json['IsActive'] == '1',
    );
  }
}