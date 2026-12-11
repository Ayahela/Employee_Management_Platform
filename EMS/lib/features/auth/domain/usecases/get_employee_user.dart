import 'package:ems/features/auth/domain/repositories/auth_repository.dart';

class GetEmployeeUser {
  const GetEmployeeUser(this._repository);
  final AuthRepository _repository;
  Future<Map<String, dynamic>?> call(int userId) => _repository.getUser(userId);
}
