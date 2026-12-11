import 'package:shared_preferences/shared_preferences.dart';

/// The signed-in employee. The user id is persisted locally; profile data is
/// reloaded from Turso on the next launch so the password is never stored.
class Session {
  static Map<String, dynamic>? user;
  static const _userIdKey = 'ems_signed_in_user_id';

  static int get userId => user!['user_id'] as int;
  static String get name => (user?['full_name'] ?? '') as String;

  static String get firstName {
    final n = name.trim();
    return n.isEmpty ? 'there' : n.split(RegExp(r'\s+')).first;
  }

  static Future<void> persist() async {
    final id = user?['user_id'];
    final prefs = await SharedPreferences.getInstance();
    if (id is int) {
      await prefs.setInt(_userIdKey, id);
    } else {
      await prefs.remove(_userIdKey);
    }
  }

  static Future<int?> savedUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  static Future<void> clear() async {
    user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
  }
}
