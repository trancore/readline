import { describe, expect, it, vi } from 'vitest';
import { notificationIsDue, sendUnreadDigestIfDue } from '../src/messaging';
import type { AppSettings } from '../src/settings';
import type { Bindings } from '../src/types';

const settings: AppSettings = {
  entry_retention_days: 90,
  notification_mode: 'interval',
  notification_interval_hours: 6,
  notification_time_minutes: 540,
  notification_timezone_offset_minutes: 540,
  last_notification_at: '2026-07-19 00:00:00',
  updated_at: '2026-07-19 00:00:00',
};

describe('notification scheduling', () => {
  it('recognizes interval and daily delivery times', () => {
    expect(notificationIsDue(settings, new Date('2026-07-19T05:59:00Z'))).toBe(false);
    expect(notificationIsDue(settings, new Date('2026-07-19T06:00:00Z'))).toBe(true);
    expect(notificationIsDue({
      ...settings,
      notification_mode: 'daily',
      last_notification_at: '2026-07-18 00:00:00',
    }, new Date('2026-07-19T00:00:00Z'))).toBe(true);
  });

  it('sends one generic message to each enabled device', async () => {
    const run = vi.fn().mockResolvedValue({ meta: { changes: 1 } });
    const prepare = vi.fn((sql: string) => {
      if (sql.includes('FROM app_settings')) return { first: vi.fn().mockResolvedValue(settings) };
      if (sql.includes('count(*) AS count')) {
        return { bind: vi.fn().mockReturnValue({ first: vi.fn().mockResolvedValue({ count: 3 }) }) };
      }
      if (sql.includes('FROM devices')) {
        return { all: vi.fn().mockResolvedValue({ results: [{ id: 1, push_token: 'valid-token' }] }) };
      }
      return { run, bind: vi.fn().mockReturnValue({ run }) };
    });
    const env = {
      DB: { prepare } as unknown as D1Database,
      APP_API_TOKEN: 'test',
      FIREBASE_PROJECT_ID: 'project-id',
      FIREBASE_CLIENT_EMAIL: 'firebase@example.com',
      FIREBASE_PRIVATE_KEY: 'private-key',
    } satisfies Bindings;
    const fetcher = vi.fn().mockResolvedValue(new Response('{}', { status: 200 }));

    await expect(sendUnreadDigestIfDue(env, {
      now: new Date('2026-07-19T06:00:00Z'),
      fetcher: fetcher as typeof fetch,
      accessTokenProvider: async () => 'access-token',
    })).resolves.toMatchObject({ attempted: 1, sent: 1 });

    const payload = JSON.parse(String(fetcher.mock.calls[0][1]?.body));
    expect(payload).toMatchObject({
      message: {
        notification: { title: 'Readline', body: '新しい未読記事があります' },
        data: { view: 'unread' },
      },
    });
    expect(run).toHaveBeenCalled();
  });
});
