import 'package:ems/features/documents/domain/entities/employee_document.dart';
import 'package:ems/features/documents/domain/repositories/documents_repository.dart';

class GetEmployeeDocuments {
  const GetEmployeeDocuments(this._repository);
  final DocumentsRepository _repository;
  Future<List<EmployeeDoc>> call() => _repository.mine();
}
