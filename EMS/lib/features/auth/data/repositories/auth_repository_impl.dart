import 'package:ems/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:ems/features/auth/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remoteDataSource);
  final AuthRemoteDataSource _remoteDataSource;

  @override
  Future<Map<String, dynamic>?> login(String email, String password) =>
      _remoteDataSource.login(email, password);

  @override
  Future<Map<String, dynamic>?> getUser(int userId) =>
      _remoteDataSource.getUser(userId);
}
