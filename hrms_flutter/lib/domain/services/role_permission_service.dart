import '../../core/constants/app_constants.dart';

class RolePermissionService {
  const RolePermissionService();

  List<List<bool>> defaultPermissionsForRole(String role) {
    return List.generate(AppConstants.permissionModules.length, (m) {
      List<bool> row(
        bool v, [
        bool c = false,
        bool e = false,
        bool d = false,
        bool a = false,
      ]) =>
          [v, c, e, d, a];

      switch (role) {
        case 'Super Admin':
          return row(true, true, true, true, true);
        case 'HR Manager':
          return m >= 11 ? row(true) : row(true, true, true, true, true);
        case 'Department Manager':
          if (m == 3 || m == 4) return row(true, m == 4, false, false, true);
          if (m == 7) return row(true, true, true, false, true);
          return row(m == 0 || m == 1 || m == 9);
        case 'Employee':
          if (m == 1) return row(true, false, true);
          return row(const [0, 3, 4, 5, 9].contains(m), m == 4);
        default:
          return row(false);
      }
    });
  }
}
