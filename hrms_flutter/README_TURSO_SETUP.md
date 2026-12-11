# HRMS – Turso setup (EMS_UI-style)

The connection follows the implementation in `EMS_UI`:

1. `lib/core/config/db_config.dart` defines `const dbUrl` and `const dbToken`.
2. `lib/core/db/ems_db.dart` converts the `libsql://` URL to `https://`, posts to `/v2/pipeline`, sends `Authorization: Bearer $dbToken`, and executes parameterized SQL statements.
3. `lib/core/config/turso_config.dart` reads the constants and exposes `configured` to the app.

## One-time setup

Open:

`lib/core/config/db_config.dart`

Paste your newly rotated token into:

```dart
const dbToken = 'PASTE_NEW_TOKEN_HERE';
```

The URL is already configured for database `eml`:

```dart
const dbUrl = 'libsql://eml-radwaelsayed153.aws-eu-central-1.turso.io';
```

Then run `flutter pub get` once. After that, use Android Studio's regular Run button; no command-line define arguments are needed.

## Important security note

The token is compiled into the client app. Anyone with access to the Flutter Web app or an extracted app bundle may recover it. Use only a restricted development token; production should use an authenticated backend. Do not share `db_config.dart`. This file is listed in `.gitignore`.
