# EMS – Employee Management System

Flutter employee portal connected to Turso/libSQL.

## Architecture

The source uses feature-first Clean Architecture. See [ARCHITECTURE.md](ARCHITECTURE.md) for the dependency rules, feature layout, and where to add code.

- `lib/app/di/app_services.dart`: single dependency composition root.
- `lib/core/`: shared Turso client, config, navigation, theme, session, and utilities.
- `lib/features/<feature>/`: presentation, domain, and data layers per feature.
- `lib/shared/presentation/widgets/`: reusable UI components.

## Getting started

1. Open the `EMS` directory in Android Studio.
2. Run `flutter pub get`.
3. Select the Flutter run configuration and run `lib/main.dart`.
4. Run `flutter analyze` before committing changes.

## Employee app fixes included in this update

- The first leave action is labelled **Request Holiday**.
- A separate **Daily Permission** action is available alongside it. It requests an early departure for **today only**; the employee chooses a time and reason, and the current date is assigned automatically.
- The Absence screen includes explicit `Absent` attendance rows (case-insensitive) and derives missed past working days for months that have attendance records, using the configured weekend days, public holidays, approved full-leave dates, and employee hire date as exclusions. The current month is checked through today (today only after the configured grace period).
- Employees can remove a notification from their own inbox. The app writes to `notification_dismissals` keyed by the signed-in `user_id`; it never deletes the original `notifications` row, so other employees are unaffected. The app creates this table automatically on first notification load. An optional SQL script is also included at `sql/notification_dismissals.sql`.

## Turso token

The `dbUrl` stays configured in `lib/core/config/db_config.dart`. The token value is intentionally blank in this shared archive. Paste a newly rotated token into `dbToken` locally before running. This EMS_UI-style connection does not require `--dart-define-from-file`. The previous `turso_secrets.json` was removed from this archive because it contained the exposed token. Rotate that token and do not reuse it.
