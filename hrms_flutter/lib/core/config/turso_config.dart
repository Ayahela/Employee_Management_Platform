/// Turso connection configuration.
/// The database URL is preconfigured for this project.
/// Supply the rotated auth token at build/run time with:
/// --dart-define=TURSO_AUTH_TOKEN=YOUR_NEW_TOKEN
class TursoConfig {
  const TursoConfig._();
  static const databaseUrl = String.fromEnvironment(
    'TURSO_DATABASE_URL',
    defaultValue: 'libsql://eml-radwaelsayed153.aws-eu-central-1.turso.io',
  );
  static const authToken = String.fromEnvironment('TURSO_AUTH_TOKEN');
  static bool get configured => databaseUrl.isNotEmpty && authToken.isNotEmpty;
}
