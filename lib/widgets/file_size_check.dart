import 'dart:io';

const int kMaxUploadBytes = 1024 * 1024; // 1MB

bool isFileTooLarge(String path) {
  final file = File(path);
  if (!file.existsSync()) return false;
  return file.lengthSync() > kMaxUploadBytes;
}