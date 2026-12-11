# Fix: Employee ID and Announcement status constraints

This update addresses two database constraint errors without changing the Turso schema.

## Employee code (`users.employee_code`)
- The Add Employee form now scans the employee codes currently loaded from Turso and suggests the first unused `EMP-####` code starting at `EMP-1130`.
- The repository checks the actual `users` table before inserting and provides a readable error if the code is already taken.
- The repository also checks duplicates before editing an employee, excluding that employee's own `user_id`.
- The existing SHA-256 password hashing remains unchanged.

## Announcement status (`announcements.status`)
The database CHECK constraint accepts exactly `draft`, `scheduled`, and `published`. The UI may continue to display title-case labels, but create, broadcast, and update operations now write lowercase values. Values loaded from Turso are converted back to title-case for the UI.

## Database changes
No migration or schema change is required. Existing users, employee codes, and announcements are not deleted or rewritten.
