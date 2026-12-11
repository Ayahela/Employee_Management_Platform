# HRMS workflow updates

## Company holidays
- Use **Holiday Requests → Public holidays → Add public holiday**.
- Enter the company holiday date and its occasion/name (for example, `10 October 2026` and `6 October holiday - observed`).
- This adds a company-wide date to the existing `holidays` table; it does not credit leave balances to an individual employee.
- The holiday is excluded from leave-day and absence calculations and creates an `announcement` notification for active employees.

## Daily permissions
- The existing **Holiday Requests** page stays as it is.
- **Daily Permissions** is a separate top-level sidebar page.
- Its request form does not show a date picker. The app records today's date automatically in the existing `early_departure_requests` table.
- HR can approve or reject; the employee is notified of the decision.
- Old requests are deleted on day 2 of a new month when the app starts, and before a new request is submitted. If the app stays closed on day 2, cleanup runs at the next app launch.

## Performance goals
- In **Performance → Goals**, HR can add a goal, edit it, change its progress from 0 to 100, and delete it.
- Goal notifications use the allowed `system` category in `notifications`.
- Evaluation saves use an UPSERT for the unique `(user_id, period_type, period_label)` key.
- `performance_evaluations.overall_score` stores the calculated 1–5 rating (to satisfy its CHECK constraint); the original 0–100 percentage is stored as a `performance_ratings` row with criterion `Performance percentage`.

## Weekly holiday
- Friday is always treated as a weekly day off in app calculations and when leave approval creates attendance records. Additional weekly days off remain configurable.

## Database script
- `sql/hrms_workflow_fix_and_holidays.sql` contains repeatable trigger updates for databases where automatic setup is unavailable.
- Make a recent database backup before running any migration on production data.
