import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:ems/core/network/ems_db.dart';


/// Executes authentication SQL and returns only the fields needed by the session.
class AuthRemoteDataSource {
  AuthRemoteDataSource(this._db);
  final EmsDb _db;

  Future<Map<String, dynamic>?> login(String email, String password) async {
    final rows = await _db.query(
      'SELECT user_id, full_name, role FROM users '
      'WHERE email = ? AND password_hash = ? AND is_active = 1',
      [email.trim(), sha256.convert(utf8.encode(password)).toString()],
    );
    return rows.isEmpty ? null : rows.first;
  }

  Future<Map<String, dynamic>?> getUser(int userId) async {
    final rows = await _db.query(
      '''SELECT user_id, full_name, email, phone, job_title, photo_path,
                base_salary, hire_date, role
         FROM users WHERE user_id = ?''',
      [userId],
    );
    return rows.isEmpty ? null : rows.first;
  }
}
