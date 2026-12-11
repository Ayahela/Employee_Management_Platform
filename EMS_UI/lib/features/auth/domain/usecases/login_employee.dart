import 'package:ems/features/auth/domain/repositories/auth_repository.dart';

class LoginEmployee {
  const LoginEmployee(this._repository);
  final AuthRepository _repository;
  Future<Map<String, dynamic>?> call(String email, String password) =>
      _repository.login(email, password);
}
