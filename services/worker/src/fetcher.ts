import { parseFeed } from './rss';
import { discoverFeedIcon, fetchText, resolveHttpUrl } from './feed-icon';
import type { Bindings, FeedRow } from './types';

async function fetchXml(url: string) {
  return fetchText(url, 2 * 1024 * 1024);
}

export async function fetchAndStoreFeed(env: Bindings, feed: FeedRow) {
  try {
    const parsed = await parseFeed(await fetchXml(feed.feed_url));
    const siteUrl = resolveHttpUrl(parsed.siteUrl, feed.feed_url) ?? feed.site_url ?? undefined;
    const iconUrl = await discoverFeedIcon(parsed.iconUrl, siteUrl, feed.feed_url);
    let inserted = 0;
    for (const entry of parsed.entries) {
      const result = await env.DB.prepare(`INSERT OR IGNORE INTO entries
        (feed_id, guid, title, url, summary, author, image_url, published_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)`)
        .bind(feed.id, entry.guid, entry.title, entry.url, entry.summary ?? null, entry.author ?? null, entry.imageUrl ?? null, entry.publishedAt ?? null).run();
      if (result.meta.changes) {
        inserted++;
        const row = await env.DB.prepare('SELECT id FROM entries WHERE feed_id = ? AND guid = ?').bind(feed.id, entry.guid).first<{id:number}>();
        if (row) await env.DB.prepare('INSERT OR IGNORE INTO entry_states (entry_id) VALUES (?)').bind(row.id).run();
      }
    }
    await env.DB.prepare(`UPDATE feeds SET title = ?, site_url = coalesce(?, site_url), icon_url = coalesce(?, icon_url), last_fetched_at = CURRENT_TIMESTAMP,
      last_error = NULL, updated_at = CURRENT_TIMESTAMP WHERE id = ?`).bind(parsed.title, siteUrl ?? null, iconUrl ?? null, feed.id).run();
    return { inserted };
  } catch (error) {
    const message = error instanceof Error ? error.message : String(error);
    await env.DB.prepare('UPDATE feeds SET last_error = ?, last_fetched_at = CURRENT_TIMESTAMP WHERE id = ?').bind(message.slice(0, 500), feed.id).run();
    throw error;
  }
}

export async function fetchDueFeeds(env: Bindings, limit = 20) {
  const { results } = await env.DB.prepare(`SELECT id,title,feed_url,site_url,icon_url,category_id,fetch_interval_minutes FROM feeds
    WHERE enabled = 1 AND (last_fetched_at IS NULL OR datetime(last_fetched_at, '+' || fetch_interval_minutes || ' minutes') <= CURRENT_TIMESTAMP)
    ORDER BY coalesce(last_fetched_at, '1970-01-01') LIMIT ?`).bind(limit).all<FeedRow>();
  const settled = await Promise.allSettled(results.map(feed => fetchAndStoreFeed(env, feed)));
  return { processed: results.length, failed: settled.filter(v => v.status === 'rejected').length };
}
