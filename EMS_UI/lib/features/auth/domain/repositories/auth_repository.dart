abstract class AuthRepository {
  Future<Map<String, dynamic>?> login(String email, String password);
  Future<Map<String, dynamic>?> getUser(int userId);
}
