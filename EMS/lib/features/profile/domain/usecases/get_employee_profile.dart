import 'package:ems/features/profile/domain/entities/employee_profile.dart';
import 'package:ems/features/profile/domain/repositories/profile_repository.dart';

class GetEmployeeProfile {
  const GetEmployeeProfile(this._repository);
  final ProfileRepository _repository;
  Future<Profile?> call(int userId) => _repository.getProfile(userId);
}
