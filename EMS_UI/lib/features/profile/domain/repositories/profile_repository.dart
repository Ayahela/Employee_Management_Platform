import 'package:ems/features/profile/domain/entities/employee_profile.dart';

abstract class ProfileRepository {
  Future<Profile?> getProfile(int userId);
}
