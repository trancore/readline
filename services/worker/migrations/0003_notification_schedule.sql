ALTER TABLE app_settings ADD COLUMN notification_mode TEXT NOT NULL DEFAULT 'interval';
ALTER TABLE app_settings ADD COLUMN notification_interval_hours INTEGER NOT NULL DEFAULT 6;
ALTER TABLE app_settings ADD COLUMN notification_time_minutes INTEGER NOT NULL DEFAULT 540;
ALTER TABLE app_settings ADD COLUMN notification_timezone_offset_minutes INTEGER NOT NULL DEFAULT 540;
ALTER TABLE app_settings ADD COLUMN last_notification_at TEXT;

UPDATE app_settings SET last_notification_at = CURRENT_TIMESTAMP WHERE id = 1;
