# HRMS fixes included in this build

- Weekend days remain fully configurable; Friday is not forced by application state or approved-leave attendance updates.
- Employee check-in and HR manual attendance adjustment reject weekends and company holidays using the configured working-day rules.
- Daily Permissions remains separate from Holiday Requests. The list shows submission timestamp and Accept / Deny / Delete actions.
- Leave requests and daily-permission requests create HR notifications; the HR Notifications page lists both request types and links each to its matching workflow.
- Payroll adjustment SQL now generates IDs with scalar MAX subqueries, so first-time inserts work even when the target table is empty. Amounts must be greater than zero and bonus/deduction entries require a reason.
- Document renewal updates the existing employee_documents row, replacing its file and expiration date. Image files can be previewed in an in-app dialog; other file types open through the platform URL handler.

## Validation

The SQL statements used to create a monthly salary, bonus, and deduction were exercised against a local SQLite database, including initially empty tables. Flutter/Dart SDK was not available in the build environment, so `flutter analyze`, widget tests, and a live Turso integration test were not run. Verify the database changes against a backup/staging Turso database before production use.
