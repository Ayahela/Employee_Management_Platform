-- Employee-scoped notification deletion.
-- This table stores a private dismissal per signed-in employee. It does not
-- delete or modify the shared notification row, so other employees still see it.
CREATE TABLE IF NOT EXISTS notification_dismissals (
    user_id INTEGER NOT NULL,
    notification_id INTEGER NOT NULL,
    dismissed_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, notification_id)
);

CREATE INDEX IF NOT EXISTS idx_notification_dismissals_user
ON notification_dismissals (user_id, notification_id);
