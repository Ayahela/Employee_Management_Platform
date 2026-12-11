-- EMS employee dashboard + performance scheduling/progress + automatic notifications.
-- Run this file ONCE in the Turso SQL console for database `eml`.
-- It does not delete or rewrite existing employee records.

-- Recreate only this migration's own triggers so rerunning the file refreshes their definitions.
DROP TRIGGER IF EXISTS trg_ems_bonus_added;
DROP TRIGGER IF EXISTS trg_ems_bonus_updated;
DROP TRIGGER IF EXISTS trg_ems_deduction_added;
DROP TRIGGER IF EXISTS trg_ems_deduction_updated;
DROP TRIGGER IF EXISTS trg_ems_payroll_added;
DROP TRIGGER IF EXISTS trg_ems_payroll_updated;
DROP TRIGGER IF EXISTS trg_ems_performance_evaluation_added;
DROP TRIGGER IF EXISTS trg_ems_performance_evaluation_updated;
DROP TRIGGER IF EXISTS trg_ems_goal_added;
DROP TRIGGER IF EXISTS trg_ems_goal_updated;
DROP TRIGGER IF EXISTS trg_ems_manager_feedback_added;
DROP TRIGGER IF EXISTS trg_ems_manager_feedback_updated;
DROP TRIGGER IF EXISTS trg_ems_performance_rating_added;
DROP TRIGGER IF EXISTS trg_ems_performance_rating_updated;
DROP TRIGGER IF EXISTS trg_ems_performance_rating_removed;
DROP TRIGGER IF EXISTS trg_ems_improvement_plan_added;
DROP TRIGGER IF EXISTS trg_ems_improvement_plan_updated;
DROP TRIGGER IF EXISTS trg_ems_improvement_progress_added;
DROP TRIGGER IF EXISTS trg_ems_improvement_progress_updated;
DROP TRIGGER IF EXISTS trg_ems_evaluation_schedule_added;
DROP TRIGGER IF EXISTS trg_ems_evaluation_schedule_updated;
DROP TRIGGER IF EXISTS trg_ems_attendance_exception_added;
DROP TRIGGER IF EXISTS trg_ems_attendance_exception_updated;
DROP TRIGGER IF EXISTS trg_ems_early_departure_added;
DROP TRIGGER IF EXISTS trg_ems_early_departure_updated;
DROP TRIGGER IF EXISTS trg_ems_employee_document_added;
DROP TRIGGER IF EXISTS trg_ems_employee_document_updated;
DROP TRIGGER IF EXISTS trg_ems_announcement_published;
DROP TRIGGER IF EXISTS trg_ems_announcement_published_update;
DROP TRIGGER IF EXISTS trg_ems_company_announcement_added;
DROP TRIGGER IF EXISTS trg_ems_company_announcement_updated;
DROP TRIGGER IF EXISTS trg_ems_employee_profile_updated;
DROP TRIGGER IF EXISTS trg_ems_leave_balance_added;
DROP TRIGGER IF EXISTS trg_ems_leave_balance_updated;
DROP TRIGGER IF EXISTS trg_ems_time_bank_added;
DROP TRIGGER IF EXISTS trg_ems_work_schedule_updated;
DROP TRIGGER IF EXISTS trg_ems_holiday_added;
DROP TRIGGER IF EXISTS trg_ems_holiday_updated;
DROP TRIGGER IF EXISTS trg_ems_bonus_removed;
DROP TRIGGER IF EXISTS trg_ems_deduction_removed;
DROP TRIGGER IF EXISTS trg_ems_performance_evaluation_removed;
DROP TRIGGER IF EXISTS trg_ems_performance_goal_removed;
DROP TRIGGER IF EXISTS trg_ems_improvement_plan_removed;
DROP TRIGGER IF EXISTS trg_ems_employee_document_removed;

-- The existing schema has no dedicated upcoming-evaluation date field.
CREATE TABLE IF NOT EXISTS performance_evaluation_schedules (
  schedule_id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER NOT NULL,
  evaluator_id INTEGER,
  period_label TEXT NOT NULL,
  scheduled_date TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'scheduled',
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- The existing improvement_plans table has status but no numeric progress history.
CREATE TABLE IF NOT EXISTS improvement_plan_updates (
  update_id INTEGER PRIMARY KEY AUTOINCREMENT,
  plan_id INTEGER NOT NULL,
  user_id INTEGER NOT NULL,
  progress INTEGER NOT NULL CHECK (progress BETWEEN 0 AND 100),
  note TEXT,
  updated_by INTEGER,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_performance_schedules_user_date
  ON performance_evaluation_schedules(user_id, scheduled_date);
CREATE INDEX IF NOT EXISTS idx_improvement_updates_plan_date
  ON improvement_plan_updates(plan_id, created_at);
CREATE INDEX IF NOT EXISTS idx_notifications_user_created
  ON notifications(user_id, created_at);

-- BONUSES: notify the employee when HR adds or changes an incentive.
CREATE TRIGGER IF NOT EXISTS trg_ems_bonus_added
AFTER INSERT ON bonuses
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'bonus',
    'A bonus of ' || printf('%.2f', NEW.amount) || ' was added to your record.' ||
      CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE ' Reason: ' || NEW.reason END,
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_bonus_updated
AFTER UPDATE ON bonuses
WHEN OLD.amount IS NOT NEW.amount OR COALESCE(OLD.reason, '') <> COALESCE(NEW.reason, '')
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'bonus',
    'Your bonus record was updated. New amount: ' || printf('%.2f', NEW.amount) ||
      CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
    0
  );
END;

-- DEDUCTIONS: notify the employee when a deduction is added or changed.
CREATE TRIGGER IF NOT EXISTS trg_ems_deduction_added
AFTER INSERT ON deductions
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'deduction',
    'A deduction of ' || printf('%.2f', NEW.amount) || ' was added to your record.' ||
      CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE ' Reason: ' || NEW.reason END,
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_deduction_updated
AFTER UPDATE ON deductions
WHEN OLD.amount IS NOT NEW.amount OR COALESCE(OLD.reason, '') <> COALESCE(NEW.reason, '') OR OLD.status <> NEW.status
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'deduction',
    'Your deduction record was updated. Amount: ' || printf('%.2f', NEW.amount) ||
      '. Status: ' || NEW.status ||
      CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
    0
  );
END;

-- MONTHLY PAYROLL: notify on initial payroll creation and meaningful changes.
CREATE TRIGGER IF NOT EXISTS trg_ems_payroll_added
AFTER INSERT ON monthly_salaries
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'payroll',
    'Your payroll for ' || NEW.period || ' has been created. Payment status: ' || NEW.pay_status || '.',
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_payroll_updated
AFTER UPDATE ON monthly_salaries
WHEN OLD.pay_status IS NOT NEW.pay_status
  OR OLD.basic IS NOT NEW.basic
  OR OLD.bonus IS NOT NEW.bonus
  OR OLD.deductions IS NOT NEW.deductions
  OR OLD.overtime IS NOT NEW.overtime
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'payroll',
    'Your payroll for ' || NEW.period || ' was updated. Payment status: ' || NEW.pay_status || '.',
    0
  );
END;

-- PERFORMANCE EVALUATIONS: notify when an evaluation is created or finalized/changed.
CREATE TRIGGER IF NOT EXISTS trg_ems_performance_evaluation_added
AFTER INSERT ON performance_evaluations
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'performance_evaluation',
    'A performance evaluation for ' || NEW.period_label || ' has been added to your profile.',
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_performance_evaluation_updated
AFTER UPDATE ON performance_evaluations
WHEN OLD.status IS NOT NEW.status OR OLD.overall_score IS NOT NEW.overall_score OR COALESCE(OLD.summary, '') <> COALESCE(NEW.summary, '')
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'performance_evaluation',
    'Your performance evaluation for ' || NEW.period_label || ' was updated. Status: ' || NEW.status ||
      CASE WHEN NEW.overall_score IS NULL THEN '' ELSE '. Overall score: ' || printf('%.1f', NEW.overall_score) END,
    0
  );
END;

-- PERFORMANCE GOALS: notify on assignment or progress/status changes.
CREATE TRIGGER IF NOT EXISTS trg_ems_goal_added
AFTER INSERT ON performance_goals
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'performance_goal', 'A new performance goal was assigned: ' || NEW.title, 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_goal_updated
AFTER UPDATE ON performance_goals
WHEN OLD.progress IS NOT NEW.progress OR OLD.status IS NOT NEW.status OR OLD.title IS NOT NEW.title
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'performance_goal',
    'Your performance goal was updated: ' || NEW.title || '. Progress: ' || NEW.progress || '%. Status: ' || NEW.status || '.',
    0
  );
END;

-- MANAGER FEEDBACK.
CREATE TRIGGER IF NOT EXISTS trg_ems_manager_feedback_added
AFTER INSERT ON manager_feedback
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'manager_feedback', 'Your manager added new performance feedback to your profile.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_manager_feedback_updated
AFTER UPDATE ON manager_feedback
WHEN OLD.feedback IS NOT NEW.feedback
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'manager_feedback', 'Your manager updated the performance feedback on your profile.', 0);
END;

-- DETAILED PERFORMANCE RATINGS (criterion-level scores).
CREATE TRIGGER IF NOT EXISTS trg_ems_performance_rating_added
AFTER INSERT ON performance_ratings
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT e.user_id, 'performance_evaluation',
         'A performance rating was added for ' || NEW.criterion || ': ' || NEW.score || '.', 0
  FROM performance_evaluations e WHERE e.evaluation_id = NEW.evaluation_id;
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_performance_rating_updated
AFTER UPDATE ON performance_ratings
WHEN OLD.criterion IS NOT NEW.criterion OR OLD.score IS NOT NEW.score
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT e.user_id, 'performance_evaluation',
         'Your rating for ' || NEW.criterion || ' was updated to ' || NEW.score || '.', 0
  FROM performance_evaluations e WHERE e.evaluation_id = NEW.evaluation_id;
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_performance_rating_removed
AFTER DELETE ON performance_ratings
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT e.user_id, 'performance_evaluation',
         'A detailed performance rating was removed from your evaluation.', 0
  FROM performance_evaluations e WHERE e.evaluation_id = OLD.evaluation_id;
END;

-- IMPROVEMENT PLANS and their progress updates.
CREATE TRIGGER IF NOT EXISTS trg_ems_improvement_plan_added
AFTER INSERT ON improvement_plans
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'improvement_plan', 'A new improvement plan was added: ' || NEW.title, 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_improvement_plan_updated
AFTER UPDATE ON improvement_plans
WHEN OLD.status IS NOT NEW.status OR OLD.title IS NOT NEW.title OR OLD.action_steps IS NOT NEW.action_steps
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'improvement_plan', 'Your improvement plan was updated: ' || NEW.title || '. Status: ' || NEW.status || '.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_improvement_progress_added
AFTER INSERT ON improvement_plan_updates
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'improvement_plan',
    'Your improvement plan progress was updated to ' || NEW.progress || '%.' ||
      CASE WHEN COALESCE(NEW.note, '') = '' THEN '' ELSE ' Note: ' || NEW.note END,
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_improvement_progress_updated
AFTER UPDATE ON improvement_plan_updates
WHEN OLD.progress IS NOT NEW.progress OR COALESCE(OLD.note, '') <> COALESCE(NEW.note, '')
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'improvement_plan',
    'Your improvement plan progress changed to ' || NEW.progress || '%.' ||
      CASE WHEN COALESCE(NEW.note, '') = '' THEN '' ELSE ' Note: ' || NEW.note END,
    0
  );
END;

-- UPCOMING PERFORMANCE EVALUATION SCHEDULES.
CREATE TRIGGER IF NOT EXISTS trg_ems_evaluation_schedule_added
AFTER INSERT ON performance_evaluation_schedules
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'performance_evaluation',
    'Your ' || NEW.period_label || ' performance evaluation is scheduled for ' || NEW.scheduled_date || '.',
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_evaluation_schedule_updated
AFTER UPDATE ON performance_evaluation_schedules
WHEN OLD.scheduled_date IS NOT NEW.scheduled_date OR OLD.status IS NOT NEW.status OR OLD.period_label IS NOT NEW.period_label
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'performance_evaluation',
    'Your performance evaluation schedule was updated. ' || NEW.period_label || ': ' || NEW.scheduled_date || '. Status: ' || NEW.status || '.',
    0
  );
END;

-- ATTENDANCE EXCEPTIONS.
CREATE TRIGGER IF NOT EXISTS trg_ems_attendance_exception_added
AFTER INSERT ON attendance
WHEN NEW.status IN ('Late', 'Absent') OR NEW.late_minutes > 0
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    CASE WHEN NEW.status = 'Absent' THEN 'absence' ELSE 'late_arrival' END,
    'Attendance update for ' || NEW.work_date || ': ' || NEW.status ||
      CASE WHEN NEW.late_minutes > 0 THEN ' (' || NEW.late_minutes || ' minutes late)' ELSE '' END,
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_attendance_exception_updated
AFTER UPDATE ON attendance
WHEN (OLD.status IS NOT NEW.status OR OLD.late_minutes IS NOT NEW.late_minutes)
  AND (NEW.status IN ('Late', 'Absent') OR NEW.late_minutes > 0)
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    CASE WHEN NEW.status = 'Absent' THEN 'absence' ELSE 'late_arrival' END,
    'Your attendance for ' || NEW.work_date || ' was updated: ' || NEW.status || '.',
    0
  );
END;

-- EARLY-DEPARTURE PERMISSIONS. employee_id may contain user_id or employee_code.
CREATE TRIGGER IF NOT EXISTS trg_ems_early_departure_added
AFTER INSERT ON early_departure_requests
WHEN trim(NEW.employee_id) <> ''
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT u.user_id, 'leave_status',
         'Your early-departure request for ' || NEW.request_date || ' was submitted.', 0
  FROM users u
  WHERE CAST(u.user_id AS TEXT) = trim(NEW.employee_id)
     OR COALESCE(u.employee_code, '') = trim(NEW.employee_id);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_early_departure_updated
AFTER UPDATE ON early_departure_requests
WHEN OLD.status IS NOT NEW.status AND trim(NEW.employee_id) <> ''
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT u.user_id, 'leave_status',
         'Your early-departure request status is now ' || NEW.status || '.', 0
  FROM users u
  WHERE CAST(u.user_id AS TEXT) = trim(NEW.employee_id)
     OR COALESCE(u.employee_code, '') = trim(NEW.employee_id);
END;

-- EMPLOYEE DOCUMENTS.
CREATE TRIGGER IF NOT EXISTS trg_ems_employee_document_added
AFTER INSERT ON employee_documents
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'general', 'A document was added to your employee profile: ' || COALESCE(NEW.file_name, NEW.doc_type) || '.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_employee_document_updated
AFTER UPDATE ON employee_documents
WHEN OLD.doc_type IS NOT NEW.doc_type OR OLD.file_name IS NOT NEW.file_name
  OR OLD.expires_at IS NOT NEW.expires_at OR OLD.file_path IS NOT NEW.file_path
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'general', 'A document in your employee profile was updated: ' || COALESCE(NEW.file_name, NEW.doc_type) || '.', 0);
END;

-- COMPANY ANNOUNCEMENTS: create one notification per active affected employee,
-- so read/unread state remains individual.
CREATE TRIGGER IF NOT EXISTS trg_ems_announcement_published
AFTER INSERT ON announcements
WHEN lower(NEW.status) = 'published'
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT u.user_id,
         CASE WHEN NEW.department_id IS NULL THEN 'company_announcement' ELSE 'department_announcement' END,
         NEW.title || CASE WHEN COALESCE(NEW.body, '') = '' THEN '' ELSE ': ' || NEW.body END,
         0
  FROM users u
  WHERE u.is_active = 1
    AND (lower(NEW.audience) = 'all' OR (NEW.department_id IS NOT NULL AND u.department_id = NEW.department_id));
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_announcement_published_update
AFTER UPDATE ON announcements
WHEN lower(NEW.status) = 'published'
  AND (OLD.status IS NOT NEW.status OR OLD.title IS NOT NEW.title
       OR OLD.body IS NOT NEW.body OR OLD.audience IS NOT NEW.audience
       OR OLD.department_id IS NOT NEW.department_id)
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT u.user_id,
         CASE WHEN NEW.department_id IS NULL THEN 'company_announcement' ELSE 'department_announcement' END,
         NEW.title || CASE WHEN COALESCE(NEW.body, '') = '' THEN '' ELSE ': ' || NEW.body END,
         0
  FROM users u
  WHERE u.is_active = 1
    AND (lower(NEW.audience) = 'all' OR (NEW.department_id IS NOT NULL AND u.department_id = NEW.department_id));
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_company_announcement_added
AFTER INSERT ON company_announcements
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT u.user_id,
         CASE WHEN NEW.department_id IS NULL THEN 'company_announcement' ELSE 'department_announcement' END,
         NEW.title || ': ' || NEW.body,
         0
  FROM users u
  WHERE u.is_active = 1
    AND (NEW.department_id IS NULL OR CAST(u.department_id AS TEXT) = NEW.department_id);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_company_announcement_updated
AFTER UPDATE ON company_announcements
WHEN OLD.title IS NOT NEW.title OR OLD.body IS NOT NEW.body
  OR OLD.department_id IS NOT NEW.department_id OR OLD.expires_at IS NOT NEW.expires_at
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT u.user_id,
         CASE WHEN NEW.department_id IS NULL THEN 'company_announcement' ELSE 'department_announcement' END,
         NEW.title || ': ' || NEW.body,
         0
  FROM users u
  WHERE u.is_active = 1
    AND (NEW.department_id IS NULL OR CAST(u.department_id AS TEXT) = NEW.department_id);
END;

-- EMPLOYEE PROFILE CHANGES made by HR/admin.
CREATE TRIGGER IF NOT EXISTS trg_ems_employee_profile_updated
AFTER UPDATE ON users
WHEN OLD.full_name IS NOT NEW.full_name
  OR OLD.job_title IS NOT NEW.job_title
  OR OLD.department_id IS NOT NEW.department_id
  OR OLD.manager_id IS NOT NEW.manager_id
  OR OLD.schedule_id IS NOT NEW.schedule_id
  OR OLD.is_active IS NOT NEW.is_active
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'general', 'Your employee profile or work assignment was updated.', 0);
END;

-- LEAVE BALANCE changes.
CREATE TRIGGER IF NOT EXISTS trg_ems_leave_balance_added
AFTER INSERT ON leave_balances
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'leave_status',
    'A ' || NEW.leave_type || ' leave balance was added for ' || NEW.year || '. Total days: ' || NEW.total_days || '.',
    0
  );
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_leave_balance_updated
AFTER UPDATE ON leave_balances
WHEN OLD.total_days IS NOT NEW.total_days OR OLD.used_days IS NOT NEW.used_days
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'leave_status',
    'Your ' || NEW.leave_type || ' leave balance was updated. Remaining days: ' || (NEW.total_days - NEW.used_days) || '.',
    0
  );
END;

-- TIME BANK updates.
CREATE TRIGGER IF NOT EXISTS trg_ems_time_bank_added
AFTER INSERT ON time_bank_entries
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'attendance',
    'Your time bank was updated by ' || NEW.minutes || ' minutes (' || NEW.entry_type || ').',
    0
  );
END;

-- WORK SCHEDULE changes notify all employees assigned to that schedule.
CREATE TRIGGER IF NOT EXISTS trg_ems_work_schedule_updated
AFTER UPDATE ON work_schedules
WHEN OLD.start_time IS NOT NEW.start_time
  OR OLD.end_time IS NOT NEW.end_time
  OR OLD.grace_minutes IS NOT NEW.grace_minutes
  OR OLD.working_days IS NOT NEW.working_days
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT user_id, 'attendance', 'Your work schedule (' || NEW.name || ') was updated.', 0
  FROM users WHERE schedule_id = NEW.schedule_id AND is_active = 1;
END;

-- HOLIDAYS added or changed are visible on the dashboard and notify active employees.
CREATE TRIGGER IF NOT EXISTS trg_ems_holiday_added
AFTER INSERT ON holidays
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT user_id, 'company_announcement', 'A holiday was added: ' || NEW.name || ' on ' || NEW.holiday_date || '.', 0
  FROM users WHERE is_active = 1;
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_holiday_updated
AFTER UPDATE ON holidays
WHEN OLD.holiday_date IS NOT NEW.holiday_date OR OLD.name IS NOT NEW.name
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT user_id, 'company_announcement', 'A holiday was updated: ' || NEW.name || ' on ' || NEW.holiday_date || '.', 0
  FROM users WHERE is_active = 1;
END;

-- Removals of employee-specific records are also visible to the affected employee.
CREATE TRIGGER IF NOT EXISTS trg_ems_bonus_removed
AFTER DELETE ON bonuses
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (OLD.user_id, 'bonus', 'A bonus record was removed from your employee account.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_deduction_removed
AFTER DELETE ON deductions
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (OLD.user_id, 'deduction', 'A deduction record was removed from your employee account.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_performance_evaluation_removed
AFTER DELETE ON performance_evaluations
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (OLD.user_id, 'performance_evaluation', 'A performance evaluation was removed from your profile.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_performance_goal_removed
AFTER DELETE ON performance_goals
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (OLD.user_id, 'performance_goal', 'A performance goal was removed from your goals list.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_improvement_plan_removed
AFTER DELETE ON improvement_plans
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (OLD.user_id, 'improvement_plan', 'An improvement plan was removed from your profile.', 0);
END;

CREATE TRIGGER IF NOT EXISTS trg_ems_employee_document_removed
AFTER DELETE ON employee_documents
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (OLD.user_id, 'general', 'A document was removed from your employee profile.', 0);
END;
