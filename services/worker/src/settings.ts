export const MIN_ENTRY_RETENTION_DAYS = 30;
export const MAX_ENTRY_RETENTION_DAYS = 365;

export type AppSettings = {
  entry_retention_days: number;
  notification_mode: 'interval' | 'daily';
  notification_interval_hours: number;
  notification_time_minutes: number;
  notification_timezone_offset_minutes: number;
  last_notification_at: string | null;
  updated_at: string;
};

export type AppSettingsUpdate = Partial<Pick<AppSettings,
  'entry_retention_days' |
  'notification_mode' |
  'notification_interval_hours' |
  'notification_time_minutes' |
  'notification_timezone_offset_minutes'
>>;

export async function getAppSettings(db: D1Database) {
  const settings = await db.prepare(
    `SELECT entry_retention_days, notification_mode, notification_interval_hours,
      notification_time_minutes, notification_timezone_offset_minutes,
      last_notification_at, updated_at FROM app_settings WHERE id = 1`,
  ).first<AppSettings>();

  if (!settings) throw new Error('App settings are not initialized');
  return settings;
}

export async function updateEntryRetentionDays(db: D1Database, days: number) {
  await db.prepare(`UPDATE app_settings
    SET entry_retention_days = ?, updated_at = CURRENT_TIMESTAMP
    WHERE id = 1`).bind(days).run();
  return getAppSettings(db);
}

export async function updateAppSettings(db: D1Database, value: AppSettingsUpdate) {
  const current = await getAppSettings(db);
  await db.prepare(`UPDATE app_settings SET
    entry_retention_days = ?, notification_mode = ?, notification_interval_hours = ?,
    notification_time_minutes = ?, notification_timezone_offset_minutes = ?,
    updated_at = CURRENT_TIMESTAMP WHERE id = 1`).bind(
    value.entry_retention_days ?? current.entry_retention_days,
    value.notification_mode ?? current.notification_mode,
    value.notification_interval_hours ?? current.notification_interval_hours,
    value.notification_time_minutes ?? current.notification_time_minutes,
    value.notification_timezone_offset_minutes ?? current.notification_timezone_offset_minutes,
  ).run();
  return getAppSettings(db);
}
