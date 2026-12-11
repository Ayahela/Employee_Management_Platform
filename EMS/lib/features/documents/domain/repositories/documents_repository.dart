import 'package:ems/features/documents/domain/entities/employee_document.dart';

abstract class DocumentsRepository {
  Future<List<EmployeeDoc>> mine();
}
