abstract class EmployeeRepository {
  Future<Map<String, String>> settings();
  Future<String> currency();
  Future<void> updatePersonalInfo(String fullName, String phone);
  Future<List<Map<String, dynamic>>> organizationStructure();
}
