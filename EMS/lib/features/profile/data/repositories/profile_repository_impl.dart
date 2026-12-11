import 'package:ems/core/network/ems_db.dart';
import 'package:ems/features/profile/domain/entities/employee_profile.dart';
import 'package:ems/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl(this._db);

  final EmsDb _db;

  @override
  Future<Profile?> getProfile(int userId) async {
    final rows = await _db.query(
      '''
      SELECT u.employee_code, u.job_title, u.is_active, u.hire_date, u.phone,
             IFNULL(d.name, 'Not set') AS department,
             IFNULL(dm.full_name, 'Not set') AS dept_manager,
             IFNULL(rm.full_name, 'Not set') AS report_manager,
             (SELECT COUNT(*) FROM users t WHERE t.department_id = u.department_id) AS team_size,
             (SELECT dc.doc_type FROM employee_documents dc WHERE dc.user_id = u.user_id LIMIT 1) AS contract_type,
             (SELECT dc.expires_at FROM employee_documents dc
                WHERE dc.user_id = u.user_id AND dc.expires_at IS NOT NULL
                ORDER BY dc.expires_at DESC LIMIT 1) AS contract_expiry
      FROM users u
      LEFT JOIN departments d ON d.department_id = u.department_id
      LEFT JOIN users dm ON dm.user_id = d.manager_id
      LEFT JOIN users rm ON rm.user_id = u.manager_id
      WHERE u.user_id = ?
      ''',
      [userId],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return Profile(
      employeeCode: '${r['employee_code'] ?? 'Not set'}',
      jobTitle: '${r['job_title'] ?? ''}',
      isActive: r['is_active'] == 1,
      hireDate: '${r['hire_date'] ?? ''}',
      department: '${r['department']}',
      departmentManager: '${r['dept_manager']}',
      reportingManager: '${r['report_manager']}',
      teamSize: r['team_size'] is int ? r['team_size'] as int : 0,
      contractType: '${r['contract_type'] ?? 'Not set'}',
      contractExpiry: '${r['contract_expiry'] ?? 'No expiry'}',
      phone: '${r['phone'] ?? ''}',
    );
  }
}
