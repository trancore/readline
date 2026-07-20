import type { Bindings } from './types';
import { getAppSettings } from './settings';

export async function cleanupOldEntries(env: Pick<Bindings, 'DB'>) {
  const { entry_retention_days: retentionDays } = await getAppSettings(env.DB);

  const result = await env.DB.prepare(`DELETE FROM entries
    WHERE coalesce(published_at, created_at) < datetime(CURRENT_TIMESTAMP, ?)
      AND EXISTS (
        SELECT 1 FROM entry_states
        WHERE entry_states.entry_id = entries.id
          AND entry_states.read = 1
          AND entry_states.starred = 0
      )`)
    .bind(`-${retentionDays} days`)
    .run();

  return { deleted: result.meta.changes };
}
