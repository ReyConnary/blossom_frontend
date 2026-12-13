import 'package:blossom_app/services/api_config.dart';

enum AssignmentStatus { assigned, inProgress, completed, verified, rejected }

// MySQLi returns numeric/boolean columns as strings in JSON,
// so these helpers parse defensively regardless of the actual type sent.
int _asInt(dynamic value) {
  if (value is int) return value;
  if (value is String) return int.parse(value);
  throw FormatException('Expected int-like value, got: $value');
}

bool _asBool(dynamic value) {
  if (value is bool) return value;
  if (value is int) return value == 1;
  if (value is String) return value == '1' || value.toLowerCase() == 'true';
  return false;
}

AssignmentStatus _parseStatus(String raw) {
  switch (raw) {
    case 'InProgress':
      return AssignmentStatus.inProgress;
    case 'Completed':
      return AssignmentStatus.completed;
    case 'Verified':
      return AssignmentStatus.verified;
    case 'Rejected':
      return AssignmentStatus.rejected;
    case 'Assigned':
    default:
      return AssignmentStatus.assigned;
  }
}

class Assignment {
  final int assignmentId;
  final int issuerId;
  final int receiverId;
  final String title;
  final String? description;
  final String? completionProof;
  final bool completionProofRequired;
  final AssignmentStatus status;
  final String dateCreated;
  final String? dateFinished;
  final String? deadline;
  final String? rejectReason;


  Assignment({
    required this.assignmentId,
    required this.issuerId,
    required this.receiverId,
    required this.title,
    this.description,
    this.completionProof,
    required this.completionProofRequired,
    required this.status,
    required this.dateCreated,
    this.dateFinished,
    this.deadline,
    this.rejectReason
  });

  factory Assignment.fromJson(Map<String, dynamic> json) {
    return Assignment(
      assignmentId: _asInt(json['AssignmentID']),
      issuerId: _asInt(json['IssuerID']),
      receiverId: _asInt(json['ReceiverID']),
      title: json['Title'] as String,
      description: json['Description'] as String?,
      completionProof: json['CompletionProof'] as String?,
      completionProofRequired: _asBool(json['CompletionProofRequired']),
      status: _parseStatus(json['Status'] as String),
      dateCreated: json['DateCreated'] as String,
      dateFinished: json['DateFinished'] as String?,
      deadline: json['Deadline'] as String?,
      rejectReason: json['RejectReason'] as String?,
    );
  }

String? proofImageUrl(String? completionProof) {
  if (completionProof == null || completionProof.isEmpty) return null;
  // handles old bad data (full relative path) and new clean data (bare filename) alike
  final filename = completionProof.split('/').last;
  return '$kApiBaseUrl/uploads/assignments/$filename';
}
}
