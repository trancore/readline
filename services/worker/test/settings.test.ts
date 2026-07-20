import { describe, expect, it, vi } from 'vitest';
import { getAppSettings, updateEntryRetentionDays } from '../src/settings';

describe('app settings', () => {
  it('reads the singleton settings row', async () => {
    const row = {
      entry_retention_days: 90,
      notification_mode: 'interval',
      notification_interval_hours: 6,
      notification_time_minutes: 540,
      notification_timezone_offset_minutes: 540,
      last_notification_at: '2026-07-19 00:00:00',
      updated_at: '2026-07-19 00:00:00',
    };
    const first = vi.fn().mockResolvedValue(row);
    const DB = { prepare: vi.fn().mockReturnValue({ first }) } as unknown as D1Database;

    await expect(getAppSettings(DB)).resolves.toEqual(row);
  });

  it('updates and returns the retention period', async () => {
    const updated = { entry_retention_days: 180, updated_at: '2026-07-19 00:00:01' };
    const run = vi.fn().mockResolvedValue({ meta: { changes: 1 } });
    const bind = vi.fn().mockReturnValue({ run });
    const first = vi.fn().mockResolvedValue(updated);
    const prepare = vi.fn()
      .mockReturnValueOnce({ bind })
      .mockReturnValueOnce({ first });
    const DB = { prepare } as unknown as D1Database;

    await expect(updateEntryRetentionDays(DB, 180)).resolves.toEqual(updated);
    expect(bind).toHaveBeenCalledWith(180);
  });
});
