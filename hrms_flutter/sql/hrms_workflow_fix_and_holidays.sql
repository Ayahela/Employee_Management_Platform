-- HRMS workflow notification triggers and public-holiday notifications.
-- Safe to re-run. Every inserted notification category is allowed by the
-- notifications.category CHECK constraint: leave, attendance, contract,
-- announcement, system.

DROP TRIGGER IF EXISTS trg_hrms_goal_progress_employee_v1;
DROP TRIGGER IF EXISTS trg_hrms_performance_created_employee_v1;
DROP TRIGGER IF EXISTS trg_hrms_performance_updated_employee_v1;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v1;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v2;
DROP TRIGGER IF EXISTS trg_hrms_goal_created_employee_v2;
DROP TRIGGER IF EXISTS trg_hrms_goal_progress_employee_v2;
DROP TRIGGER IF EXISTS trg_hrms_goal_details_employee_v2;
DROP TRIGGER IF EXISTS trg_hrms_goal_deleted_employee_v2;
DROP TRIGGER IF EXISTS trg_hrms_performance_created_employee_v2;
DROP TRIGGER IF EXISTS trg_hrms_performance_updated_employee_v2;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v3;
DROP TRIGGER IF EXISTS trg_hrms_goal_created_employee_v3;
DROP TRIGGER IF EXISTS trg_hrms_goal_progress_employee_v3;
DROP TRIGGER IF EXISTS trg_hrms_goal_details_employee_v3;
DROP TRIGGER IF EXISTS trg_hrms_goal_deleted_employee_v3;
DROP TRIGGER IF EXISTS trg_hrms_performance_created_employee_v3;
DROP TRIGGER IF EXISTS trg_hrms_performance_updated_employee_v3;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v4;
DROP TRIGGER IF EXISTS trg_hrms_daily_permission_to_hr_v1;
DROP TRIGGER IF EXISTS trg_hrms_daily_permission_decision_employee_v1;
DROP TRIGGER IF EXISTS trg_hrms_holiday_created_employee_v1;
DROP TRIGGER IF EXISTS trg_hrms_holiday_created_employee_v2;

CREATE TRIGGER trg_hrms_goal_created_employee_v3
AFTER INSERT ON performance_goals
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'system', 'A new performance goal was assigned: ' || COALESCE(NEW.title, 'Performance goal') || '.', 0);
END;

CREATE TRIGGER trg_hrms_goal_progress_employee_v3
AFTER UPDATE OF progress ON performance_goals
WHEN OLD.progress IS NOT NEW.progress
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'system', 'Progress on your goal "' || COALESCE(NEW.title, 'Performance goal') || '" is now ' || COALESCE(NEW.progress, 0) || '%.', 0);
END;

CREATE TRIGGER trg_hrms_goal_details_employee_v3
AFTER UPDATE OF title, description, target_date ON performance_goals
WHEN OLD.title IS NOT NEW.title OR OLD.description IS NOT NEW.description OR OLD.target_date IS NOT NEW.target_date
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'system', 'Your performance goal "' || COALESCE(NEW.title, 'Performance goal') || '" was updated.', 0);
END;

CREATE TRIGGER trg_hrms_goal_deleted_employee_v3
BEFORE DELETE ON performance_goals
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (OLD.user_id, 'system', 'The performance goal "' || COALESCE(OLD.title, 'Performance goal') || '" was removed.', 0);
END;

CREATE TRIGGER trg_hrms_performance_created_employee_v3
AFTER INSERT ON performance_evaluations
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'system', 'A performance evaluation was added for ' || COALESCE(NEW.period_label, 'your review period') || '.', 0);
END;

CREATE TRIGGER trg_hrms_performance_updated_employee_v3
AFTER UPDATE OF overall_score, summary, status, evaluated_at ON performance_evaluations
WHEN OLD.overall_score IS NOT NEW.overall_score
  OR OLD.summary IS NOT NEW.summary
  OR OLD.status IS NOT NEW.status
  OR OLD.evaluated_at IS NOT NEW.evaluated_at
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (NEW.user_id, 'system', 'Your performance evaluation for ' || COALESCE(NEW.period_label, 'the current period') || ' was updated.', 0);
END;

CREATE TRIGGER trg_hrms_daily_permission_to_hr_v1
AFTER INSERT ON early_departure_requests
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT hr.user_id, 'leave',
         COALESCE((SELECT e.full_name FROM users e WHERE CAST(e.user_id AS TEXT) = CAST(NEW.employee_id AS TEXT) LIMIT 1), 'An employee') ||
         ' requested a daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') ||
         CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
         0
  FROM users hr
  WHERE COALESCE(hr.is_active, 1) = 1
    AND lower(trim(COALESCE(hr.role, 'employee'))) <> 'employee';

  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT NULL, 'leave',
         COALESCE((SELECT e.full_name FROM users e WHERE CAST(e.user_id AS TEXT) = CAST(NEW.employee_id AS TEXT) LIMIT 1), 'An employee') ||
         ' requested a daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') ||
         CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
         0
  WHERE NOT EXISTS (
    SELECT 1 FROM users hr
    WHERE COALESCE(hr.is_active, 1) = 1
      AND lower(trim(COALESCE(hr.role, 'employee'))) <> 'employee'
  );
END;

CREATE TRIGGER trg_hrms_daily_permission_decision_employee_v1
AFTER UPDATE OF status ON early_departure_requests
WHEN OLD.status IS NOT NEW.status AND NEW.status IN ('Approved', 'Rejected')
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (CAST(NEW.employee_id AS INTEGER), 'leave',
    'Your daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') || ' was ' || NEW.status || '.', 0);
END;

CREATE TRIGGER trg_hrms_holiday_created_employee_v2
AFTER INSERT ON holidays
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT user_id, 'announcement',
         'Company holiday added: ' || COALESCE(NEW.name, 'Public holiday') || ' on ' || COALESCE(NEW.holiday_date, '') || '.',
         0
  FROM users
  WHERE COALESCE(is_active, 1) = 1
    AND lower(trim(COALESCE(role, 'employee'))) = 'employee';
END;

-- Monthly retention is enforced when HR opens the app, and before any new
-- departure request is submitted. Requests stay during day 1 and are removed
-- on day 2 (or the first app launch after day 2 if the app was closed).
DELETE FROM early_departure_requests
WHERE date(request_date) < date('now', 'start of month', '+2 hours')
  AND CAST(strftime('%d', 'now', '+2 hours') AS INTEGER) >= 2;
