# Employee Performance, Dashboard & Notifications Setup

This project reads employee-facing data from the existing Turso tables. The new performance scheduling/progress features and automatic event notifications need one database migration.

## 1) Run the Turso migration once

Open the SQL console for database `eml` and execute the complete file:

`sql/employee_dashboard_performance_notifications.sql`

The migration is additive. It creates:

- `performance_evaluation_schedules` for upcoming evaluation dates.
- `improvement_plan_updates` for numeric improvement-plan progress and notes.
- Indexes and triggers that write employee-specific rows to the existing `notifications` table.

It does not delete or overwrite existing employee, attendance, payroll, or performance data. The script uses `CREATE TABLE/INDEX/TRIGGER IF NOT EXISTS` so it can be run again safely.

## 2) How the employee dashboard is populated

- Today's status and check-in/check-out: `attendance`.
- Monthly present/late/absence counts: `attendance`.
- Remaining balance: `leave_balances` for the current year.
- Pending requests: `early_departure_requests` only (the `employee_id` can match `users.user_id` or `users.employee_code`). The dashboard does not count annual `leave_requests`.
- Current salary: `monthly_salaries`.
- Bonuses and deductions: `bonuses`, `deductions`, and `monthly_salaries`.
- Current performance score: latest `performance_evaluations.overall_score`.
- Upcoming holidays: `holidays`.
- Recent notifications: `notifications`.
- Recent activities: the employee's attendance, bonus, deduction, performance, early-departure, feedback, and improvement-plan records.

## 3) Performance screen data

The My Performance screen reads:

- Goals and progress from `performance_goals`.
- Evaluation history and overall scores from `performance_evaluations`.
- Criterion ratings from `performance_ratings`.
- Strengths and improvement areas as averages of recorded criterion ratings.
- Manager notes from `manager_feedback`.
- Plans from `improvement_plans` and progress history from `improvement_plan_updates`.
- Upcoming dates from `performance_evaluation_schedules`.

The performance schedule and progress tables are added by the migration because the original database schema did not have those specific fields/tables.

## 4) Automatic notifications

Once the migration is run, Turso triggers create a notification for the affected employee when HR adds/updates bonuses, deductions, payroll, performance evaluations/ratings/goals, manager feedback, improvement plans/progress, evaluation schedules, attendance exceptions, early-departure permissions, documents, profile assignments, leave balances, work schedules, holidays, and announcements.

The employee app polls Turso while the employee app is open (about every 30 seconds), updates the notification list/unread count, and attempts a local device notification for newly-seen events. This is not a server push service: delivery while the app is fully closed requires a separate push backend (for example FCM/APNs) and is not included in this migration.

## 5) Important

The employee app and HR web app must use the same Turso database. If the HR web app writes to a different database, or bypasses the tables covered by the triggers, the employee app cannot receive those event notifications.
