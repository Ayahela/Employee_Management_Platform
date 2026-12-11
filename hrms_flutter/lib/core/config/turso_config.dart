import 'db_config.dart';

/// Compatibility facade used by the HRMS application.
/// Credentials are read from lib/core/config/db_config.dart,
/// following the same configuration approach as EMS_UI.
class TursoConfig {
  const TursoConfig._();

  static const databaseUrl = dbUrl;
  static const authToken = dbToken;

  static bool get configured =>
      databaseUrl.trim().isNotEmpty &&
      authToken.trim().isNotEmpty &&
      authToken != 'PASTE_YOUR_NEW_TURSO_TOKEN_HERE';
}
