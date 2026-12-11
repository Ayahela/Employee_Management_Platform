/// The signed-in employee (kept until sign out).
class Session {
  static Map<String, dynamic>? user;

  static int get userId => user!['user_id'] as int;
  static String get name => (user?['full_name'] ?? '') as String;

  static String get firstName {
    final n = name.trim();
    return n.isEmpty ? 'there' : n.split(RegExp(r'\s+')).first;
  }

  static void clear() => user = null;
}
