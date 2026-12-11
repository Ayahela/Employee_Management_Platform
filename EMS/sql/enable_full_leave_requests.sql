-- Run once in the Turso SQL console for database `eml` if these columns are not yet present.
ALTER TABLE leave_requests ADD COLUMN from_date TEXT;
ALTER TABLE leave_requests ADD COLUMN to_date TEXT;
ALTER TABLE leave_requests ADD COLUMN days INTEGER DEFAULT 1;

-- Notify the employee when HR approves or rejects a leave request.
DROP TRIGGER IF EXISTS trg_ems_leave_request_updated;
CREATE TRIGGER trg_ems_leave_request_updated
AFTER UPDATE OF status ON leave_requests
WHEN OLD.status IS NOT NEW.status AND NEW.status IN ('Approved', 'Rejected')
BEGIN
  INSERT INTO notifications (user_id, category, message, is_read)
  VALUES (
    NEW.user_id,
    'leave',
    'Your ' || NEW.leave_type || ' leave request (' || COALESCE(NEW.from_date, NEW.requested_at) || ') was ' || NEW.status || '.',
    0
  );
END;
