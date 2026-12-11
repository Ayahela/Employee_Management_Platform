-- Daily Permissions workflow using the existing early_departure_requests table.
-- No new table or schema change is required. The app saves today automatically.

CREATE INDEX IF NOT EXISTS idx_early_departure_employee_date_status
ON early_departure_requests(employee_id, request_date, status);

DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v1;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v2;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v3;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v4;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_to_hr_v5;
DROP TRIGGER IF EXISTS trg_hrms_early_departure_decision_employee_v1;
DROP TRIGGER IF EXISTS trg_hrms_daily_permission_to_hr_v1;
DROP TRIGGER IF EXISTS trg_hrms_daily_permission_decision_employee_v1;

CREATE TRIGGER trg_hrms_daily_permission_to_hr_v1
AFTER INSERT ON early_departure_requests
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT hr.user_id, 'leave',
         COALESCE((SELECT e.full_name FROM users e
                   WHERE CAST(e.user_id AS TEXT) = CAST(NEW.employee_id AS TEXT)
                   LIMIT 1), 'An employee') ||
         ' requested a daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') ||
         CASE WHEN COALESCE(NEW.reason, '') = '' THEN '' ELSE '. Reason: ' || NEW.reason END,
         0
  FROM users hr
  WHERE COALESCE(hr.is_active, 1) = 1
    AND lower(trim(COALESCE(hr.role, 'employee'))) <> 'employee';

  INSERT INTO notifications (user_id, category, message, is_read)
  SELECT NULL, 'leave',
         COALESCE((SELECT e.full_name FROM users e
                   WHERE CAST(e.user_id AS TEXT) = CAST(NEW.employee_id AS TEXT)
                   LIMIT 1), 'An employee') ||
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
WHEN OLD.status IS NOT NEW.status
  AND NEW.status IN ('Approved', 'Rejected')
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    CAST(NEW.employee_id AS INTEGER), 'leave',
    'Your daily permission to leave early today at ' || COALESCE(NEW.departure_time, '') ||
    ' was ' || NEW.status || '.',
    0
  );
END;
