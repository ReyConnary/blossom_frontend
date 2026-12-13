import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';

import '../models/submission.dart';
import '../models/assignment.dart';

class ExcelExportService {
  static String _submissionStatus(SubmissionStatus status) {
    switch (status) {
      case SubmissionStatus.pending:
        return 'Pending';
      case SubmissionStatus.approved:
        return 'Approved';
      case SubmissionStatus.rejected:
        return 'Rejected';
    }
  }

  static String _assignmentStatus(AssignmentStatus status) {
    switch (status) {
      case AssignmentStatus.assigned:
        return 'Assigned';
      case AssignmentStatus.inProgress:
        return 'InProgress';
      case AssignmentStatus.completed:
        return 'Completed';
      case AssignmentStatus.verified:
        return 'Verified';
      case AssignmentStatus.rejected:
        return 'Rejected';
    }
  }

  static Future<String?> exportSubmissions(
    List<Submission> submissions,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Pengajuan'];

    sheet.appendRow([
      TextCellValue('Submission ID'),
      TextCellValue('Submission Type ID'),
      TextCellValue('Personnel ID'),
      TextCellValue('Title'),
      TextCellValue('Description'),
      TextCellValue('Status'),
      TextCellValue('Current Step'),
      TextCellValue('Date Created'),
      TextCellValue('Date Finished'),
      TextCellValue('Proof Filename'),
    ]);

    for (final s in submissions) {
      sheet.appendRow([
        IntCellValue(s.submissionId),
        IntCellValue(s.submissionTypeId),
        IntCellValue(s.personnelId),
        TextCellValue(s.title),
        TextCellValue(s.description ?? ''),
        TextCellValue(_submissionStatus(s.status)),
        IntCellValue(s.currentStep),
        TextCellValue(s.dateCreated),
        TextCellValue(s.dateFinished ?? ''),
        TextCellValue(s.proof?.split('/').last ?? ''),
      ]);
    }

final savedBytes = excel.save();

if (savedBytes == null) {
  throw Exception('Gagal membuat file Excel.');
}

final bytes = Uint8List.fromList(savedBytes);

    return FilePicker.saveFile(
      dialogTitle: 'Export Riwayat Pengajuan',
      fileName: 'Riwayat_Pengajuan.xlsx',
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
  }

  static Future<String?> exportAssignments(
    List<Assignment> assignments,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Penugasan'];

    sheet.appendRow([
      TextCellValue('Assignment ID'),
      TextCellValue('Issuer ID'),
      TextCellValue('Receiver ID'),
      TextCellValue('Title'),
      TextCellValue('Description'),
      TextCellValue('Status'),
      TextCellValue('Deadline'),
      TextCellValue('Date Created'),
      TextCellValue('Date Finished'),
      TextCellValue('Completion Proof Filename'),
      TextCellValue('Rejection Reason'),
    ]);

    for (final a in assignments) {
      sheet.appendRow([
        IntCellValue(a.assignmentId),
        IntCellValue(a.issuerId),
        IntCellValue(a.receiverId),
        TextCellValue(a.title),
        TextCellValue(a.description ?? ''),
        TextCellValue(_assignmentStatus(a.status)),
        TextCellValue(a.deadline ?? ''),
        TextCellValue(a.dateCreated),
        TextCellValue(a.dateFinished ?? ''),
        TextCellValue(a.completionProof?.split('/').last ?? ''),
        TextCellValue(a.rejectReason ?? ''),
      ]);
    }

    final savedBytes = excel.save();

if (savedBytes == null) {
  throw Exception('Gagal membuat file Excel.');
}

final bytes = Uint8List.fromList(savedBytes);

    return FilePicker.saveFile(
      dialogTitle: 'Export Riwayat Penugasan',
      fileName: 'Riwayat_Penugasan.xlsx',
      bytes: bytes,
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
  }
}