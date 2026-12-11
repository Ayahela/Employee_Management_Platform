# HRMS – Turso integration

Turso/libSQL is the only remote database used by this Flutter project. The app no longer has a SampleDataSource or Supabase fallback. If the token is missing or a query fails, the UI shows the connection error rather than inventing records.

## Run

The database URL is preconfigured for `eml`. Put your new token in the local `turso_secrets.json` file (replace `PASTE_YOUR_NEW_TURSO_TOKEN_HERE`). Then run from the project root:

```bash
flutter run -d chrome --dart-define-from-file=turso_secrets.json
```

The file is listed in `.gitignore` so it will not be committed to Git. Keep it private and do not share the filled-in file.

The URL can also be overridden with `--dart-define=TURSO_DATABASE_URL=libsql://...`.

**Security:** a token compiled into Flutter Web can be extracted by anyone who can access the application. Use a restricted development token only; production should access Turso through an authenticated server/API. Rotate any token previously pasted into chat.

## Current database-backed areas

- Employees and departments: `users`, `departments` (employee delete is a soft deactivation to preserve historical records).
- Attendance and attendance settings: `attendance`, `settings`.
- Company holidays: `holidays`.
- Early-departure permissions: `early_departure_requests`. Annual leave requests and balances are intentionally not part of this application flow.
- Payroll: `monthly_salaries`, `bonuses`, `deductions`.
- Performance: `performance_evaluations`, `performance_ratings`, `performance_goals`, `manager_feedback`, `improvement_plans`.
- Employee documents and profile pictures are stored as Base64 data URIs in `employee_documents.file_path` and `users.photo_path` respectively; this keeps the bytes in Turso but increases database size significantly.
- Notifications, announcements, vacancies and candidates are loaded from and written to their corresponding tables.
- Dashboard reads `hr_dashboard_summary` when available and otherwise calculates its summary from the underlying tables.

## Notes

- SQL uses the column names supplied from the live `eml` schema. IDs are generated as `MAX(id)+1` because the inspected PRAGMA output did not identify primary-key constraints for these ID columns. This is suitable for a single-user/demo workflow, but concurrent writes should use proper primary keys/unique constraints or server-side ID generation.
- New employee rows receive a `!PASSWORD_RESET_REQUIRED!` marker in `password_hash`; this app does not implement employee authentication/password creation.
- The project uses the direct Turso HTTP pipeline pattern with parameterized SQL. Flutter Web exposes compile-time tokens, so this is not a production-safe secret-storage design.
