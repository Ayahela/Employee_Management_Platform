# HRMS Flutter

## Turso connection

This project uses the same direct Turso connection pattern as the reference `EMS_UI` project:

- `lib/core/config/db_config.dart` contains `dbUrl` and `dbToken` constants.
- `lib/core/db/ems_db.dart` sends SQL over HTTPS to the Turso `/v2/pipeline` endpoint using `Authorization: Bearer` and parameterized statements.
- `lib/core/config/turso_config.dart` exposes the settings to the rest of HRMS.

Open `lib/core/config/db_config.dart` and paste a newly rotated Turso token into `dbToken`. The database URL is already set to `eml`.

After setting the token, use Android Studio's normal **Run** button. No `--dart-define` or `--dart-define-from-file` argument is needed.

Do not share the filled-in `db_config.dart` file or commit it. A token bundled in Flutter Web can be extracted by app users; this direct client-side method is suitable only for controlled development/testing with a restricted token. For production, put Turso behind an authenticated server/API. Rotate any token previously shared in a project archive or chat.

## Holiday Requests and Daily Permissions

The existing Leave Management page is preserved and shown as **Holiday Requests**. **Daily Permissions** is a separate top-level page, not nested under Holiday Requests. Its form has no date picker: each request is automatically saved for today in the existing `early_departure_requests` table. HR reviews requests and the employee receives a decision notification. See `DAILY_PERMISSIONS.md`.
