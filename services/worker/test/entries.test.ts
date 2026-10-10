import { describe, expect, it, vi } from 'vitest';
import worker, { app } from '../src/index';

describe('GET /entries date filtering', () => {
  it('requires a complete range for the Today view', async () => {
    const response = await app.request(
      '/entries?view=today',
      { headers: { authorization: 'Bearer test-token' } },
      { APP_API_TOKEN: 'test-token' } as never,
    );

    expect(response.status).toBe(400);
  });

  it('filters by a half-open range and falls back to created_at', async () => {
    const all = vi.fn().mockResolvedValue({ results: [] });
    const bind = vi.fn().mockReturnValue({ all });
    const prepare = vi.fn().mockReturnValue({ bind });
    const env = {
      APP_API_TOKEN: 'test-token',
      DB: { prepare },
    } as never;

    const response = await worker.fetch(
      new Request(
        'https://example.test/entries?view=today&start_at=2026-10-09T15%3A00%3A00.000Z&end_at=2026-10-10T15%3A00%3A00.000Z',
        { headers: { authorization: 'Bearer test-token' } },
      ),
      env,
      {} as never,
    );

    expect(response.status).toBe(200);
    const sql = prepare.mock.calls[0][0] as string;
    expect(sql).toContain('datetime(coalesce(e.published_at,e.created_at)) >= datetime(?)');
    expect(sql).toContain('datetime(coalesce(e.published_at,e.created_at)) < datetime(?)');
    expect(bind).toHaveBeenCalledWith(
      '2026-10-09T15:00:00.000Z',
      '2026-10-10T15:00:00.000Z',
      51,
    );
  });
});
