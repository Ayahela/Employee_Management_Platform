import 'package:ems/core/network/ems_db.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/employee/domain/repositories/employee_repository.dart';

class EmployeeRepositoryImpl implements EmployeeRepository {
  EmployeeRepositoryImpl(this._db);

  final EmsDb _db;
  Map<String, String>? _settings;

  @override
  Future<Map<String, String>> settings() async {
    final cached = _settings;
    if (cached != null) return cached;
    final rows = await _db.query('SELECT key, value FROM settings');
    final map = {for (final row in rows) '${row['key']}': '${row['value'] ?? ''}'};
    _settings = map;
    return map;
  }

  @override
  Future<String> currency() async {
    final value = (await settings())['currency'] ?? '';
    return value.isEmpty ? 'USD' : value;
  }

  @override
  Future<void> updatePersonalInfo(String fullName, String phone) async {
    await _db.query(
      'UPDATE users SET full_name = ?, phone = ? WHERE user_id = ?',
      [fullName.trim(), phone.trim(), Session.userId],
    );
  }

  @override
  Future<List<Map<String, dynamic>>> organizationStructure() => _db.query(
        '''SELECT d.name AS dept,
                  IFNULL(u.full_name, 'Not set') AS mgr,
                  (SELECT COUNT(*) FROM users t WHERE t.department_id = d.department_id) AS team
           FROM departments d
           LEFT JOIN users u ON u.user_id = d.manager_id
           ORDER BY d.name''',
      );
}
