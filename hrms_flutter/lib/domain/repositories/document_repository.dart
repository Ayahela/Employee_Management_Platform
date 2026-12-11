import 'dart:typed_data';

import '../entities/document_record.dart';
import '../entities/employee.dart';

abstract interface class DocumentRepository {
  Future<List<DocumentRecord>> getDocuments(
    Map<String, Employee> employeesById,
    DateTime now,
  );
  Future<String> uploadFile(String employeeDbId, String fileName, Uint8List bytes);
  Future<String> insertDocument({
    required String employeeDbId,
    required String type,
    required String filePath,
    required String fileName,
    DateTime? expires,
  });
  Future<void> removeFiles(List<String> paths);
  Future<String?> getSignedUrl(String path);
}
