import { describe, expect, it, vi } from 'vitest';
import { cleanupOldEntries } from '../src/cleanup';

describe('cleanupOldEntries', () => {
  it('deletes only read, unstarred entries older than the retention period', async () => {
    const run = vi.fn().mockResolvedValue({ meta: { changes: 3 } });
    const bind = vi.fn().mockReturnValue({ run });
    const first = vi.fn().mockResolvedValue({
      entry_retention_days: 120,
      updated_at: '2026-07-19 00:00:00',
    });
    const prepare = vi.fn()
      .mockReturnValueOnce({ first })
      .mockReturnValueOnce({ bind });
    const DB = { prepare } as unknown as D1Database;

    await expect(cleanupOldEntries({ DB })).resolves.toEqual({ deleted: 3 });

    const sql = prepare.mock.calls[1][0] as string;
    expect(sql).toContain('coalesce(published_at, created_at) < datetime(CURRENT_TIMESTAMP, ?)');
    expect(sql).toContain('entry_states.read = 1');
    expect(sql).toContain('entry_states.starred = 0');
    expect(bind).toHaveBeenCalledWith('-120 days');
  });

  it('fails safely when app settings have not been initialized', async () => {
    const prepare = vi.fn().mockReturnValue({
      first: vi.fn().mockResolvedValue(null),
    });
    const DB = { prepare } as unknown as D1Database;

    await expect(cleanupOldEntries({ DB })).rejects.toThrow('not initialized');
    expect(prepare).toHaveBeenCalledOnce();
  });
});
