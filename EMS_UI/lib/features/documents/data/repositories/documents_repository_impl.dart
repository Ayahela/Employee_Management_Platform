import 'package:ems/core/network/ems_db.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/documents/domain/entities/employee_document.dart';
import 'package:ems/features/documents/domain/repositories/documents_repository.dart';

class DocumentsRepositoryImpl implements DocumentsRepository {
  DocumentsRepositoryImpl(this._db);

  final EmsDb _db;

  @override
  Future<List<EmployeeDoc>> mine() async {
    final rows = await _db.query(
      'SELECT document_id, doc_type, file_name, file_path, expires_at '
      'FROM employee_documents WHERE user_id = ? ORDER BY uploaded_at DESC',
      [Session.userId],
    );
    return rows
        .map((r) => EmployeeDoc(
              r['document_id'] as int,
              '${r['doc_type'] ?? ''}',
              '${r['file_name'] ?? ''}',
              r['file_path'] == null ? null : '${r['file_path']}',
              r['expires_at'] == null ? null : '${r['expires_at']}',
            ))
        .toList();
  }
}
