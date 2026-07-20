import { createServer } from 'node:http';

const port = Number(process.env.PORT ?? 8787);
let entryRetentionDays = 90;

const categories = [
  { id: 1, name: 'Development', sort_order: 0 },
  { id: 2, name: 'Design', sort_order: 1 },
];

const feeds = [
  { id: 1, title: 'Flutter News', feed_url: 'https://example.com/flutter.xml', category_id: 1, unread_count: 2 },
  { id: 2, title: 'Engineering Notes', feed_url: 'https://example.com/engineering.xml', category_id: 1, unread_count: 1 },
  { id: 3, title: 'Design Weekly', feed_url: 'https://example.com/design.xml', category_id: 2, unread_count: 1 },
];

const entries = [
  { id: 101, feed_id: 1, feed_title: 'Flutter News', title: 'Flutterで快適なリーディング体験を作る', url: 'https://example.com/flutter-reader', summary: 'オフライン対応と状態管理を組み合わせた、RSSリーダー実装のポイントを紹介します。', published_at: '2026-07-19T09:00:00Z', read: 0, starred: 1 },
  { id: 102, feed_id: 1, feed_title: 'Flutter News', title: 'Material 3で読みやすいUIを設計する', url: 'https://example.com/material-reader', summary: 'タイポグラフィ、余白、配色から記事一覧の視認性を改善します。', published_at: '2026-07-18T11:30:00Z', read: 0, starred: 0 },
  { id: 201, feed_id: 2, feed_title: 'Engineering Notes', title: '失敗に強いAPIクライアントの設計', url: 'https://example.com/resilient-api-client', summary: 'タイムアウトとフォールバックを利用して、開発中も画面を確認できる構成にします。', published_at: '2026-07-17T04:15:00Z', read: 0, starred: 0 },
  { id: 301, feed_id: 3, feed_title: 'Design Weekly', title: '情報量の多い画面をシンプルに保つ', url: 'https://example.com/simple-information-design', summary: '階層とコントラストを整え、必要な情報へ素早く到達できるレイアウトを考えます。', published_at: '2026-07-16T15:45:00Z', read: 0, starred: 1 },
  { id: 202, feed_id: 2, feed_title: 'Engineering Notes', title: 'ローカル開発環境を再現可能にする', url: 'https://example.com/reproducible-local-dev', summary: 'タスクランナーとエミュレータを使い、チーム全体で同じ起動手順を共有します。', published_at: '2026-07-15T08:00:00Z', read: 1, starred: 0 },
];

const ok = (data) => ({ data, error: null });
const fail = (code, message) => ({ data: null, error: { code, message } });

function send(response, status, payload) {
  response.writeHead(status, {
    'content-type': 'application/json; charset=utf-8',
    'access-control-allow-origin': '*',
  });
  response.end(JSON.stringify(payload));
}

async function readJson(request) {
  const chunks = [];
  for await (const chunk of request) chunks.push(chunk);
  return chunks.length ? JSON.parse(Buffer.concat(chunks).toString('utf8')) : {};
}

const server = createServer(async (request, response) => {
  const url = new URL(request.url ?? '/', `http://${request.headers.host}`);

  if (request.method === 'OPTIONS') return send(response, 204, {});
  if (request.method === 'GET' && url.pathname === '/health') {
    return send(response, 200, ok({ status: 'ok', mode: 'mock' }));
  }
  if (request.method === 'GET' && url.pathname === '/settings') {
    return send(response, 200, ok({ entry_retention_days: entryRetentionDays }));
  }
  if (request.method === 'PATCH' && url.pathname === '/settings') {
    const body = await readJson(request);
    const days = body.entry_retention_days;
    if (!Number.isInteger(days) || days < 30 || days > 365) {
      return send(response, 400, fail('BAD_REQUEST', 'Retention period must be between 30 and 365 days'));
    }
    entryRetentionDays = days;
    return send(response, 200, ok({ entry_retention_days: entryRetentionDays }));
  }
  if (request.method === 'GET' && url.pathname === '/categories') {
    const data = categories.map((category) => ({
      ...category,
      feed_count: feeds.filter((feed) => feed.category_id === category.id).length,
    }));
    return send(response, 200, ok(data));
  }
  if (request.method === 'POST' && url.pathname === '/categories') {
    const body = await readJson(request);
    const category = {
      id: Math.max(0, ...categories.map((item) => item.id)) + 1,
      name: body.name,
      sort_order: body.sort_order ?? categories.length,
    };
    categories.push(category);
    return send(response, 201, ok(category));
  }
  const categoryMatch = url.pathname.match(/^\/categories\/(\d+)$/);
  if (request.method === 'DELETE' && categoryMatch) {
    const categoryId = Number(categoryMatch[1]);
    const index = categories.findIndex((item) => item.id === categoryId);
    if (index < 0) {
      return send(response, 404, fail('NOT_FOUND', 'Category not found'));
    }
    categories.splice(index, 1);
    for (const feed of feeds) {
      if (feed.category_id === categoryId) feed.category_id = null;
    }
    return send(response, 200, ok({ deleted: true }));
  }
  if (request.method === 'GET' && url.pathname === '/feeds') {
    return send(response, 200, ok(feeds));
  }
  if (request.method === 'GET' && url.pathname === '/entries') {
    const view = url.searchParams.get('view') ?? 'all';
    const feedId = Number(url.searchParams.get('feed_id')) || null;
    const items = entries.filter((entry) => {
      if (feedId && entry.feed_id !== feedId) return false;
      if (view === 'unread' && entry.read === 1) return false;
      if (view === 'starred' && entry.starred !== 1) return false;
      return true;
    });
    return send(response, 200, ok({ items, next_cursor: null }));
  }

  if (request.method === 'POST' && url.pathname === '/entries/mark-all-read') {
    const body = await readJson(request);
    let updated = 0;
    for (const entry of entries) {
      if (body.feed_id && entry.feed_id !== body.feed_id) continue;
      if (entry.read === 0) {
        entry.read = 1;
        updated += 1;
      }
    }
    return send(response, 200, ok({ updated }));
  }

  const stateMatch = url.pathname.match(/^\/entries\/(\d+)\/state$/);
  if (request.method === 'PATCH' && stateMatch) {
    const entry = entries.find((item) => item.id === Number(stateMatch[1]));
    if (!entry) return send(response, 404, fail('NOT_FOUND', 'Entry not found'));
    const body = await readJson(request);
    if (typeof body.read === 'boolean') entry.read = body.read ? 1 : 0;
    if (typeof body.starred === 'boolean') entry.starred = body.starred ? 1 : 0;
    return send(response, 200, ok(entry));
  }

  const feedMatch = url.pathname.match(/^\/feeds\/(\d+)$/);
  if (request.method === 'PATCH' && feedMatch) {
    const feed = feeds.find((item) => item.id === Number(feedMatch[1]));
    if (!feed) return send(response, 404, fail('NOT_FOUND', 'Feed not found'));
    const body = await readJson(request);
    if ('category_id' in body) feed.category_id = body.category_id;
    return send(response, 200, ok(feed));
  }
  if (request.method === 'DELETE' && feedMatch) {
    const feedId = Number(feedMatch[1]);
    const index = feeds.findIndex((item) => item.id === feedId);
    if (index < 0) return send(response, 404, fail('NOT_FOUND', 'Feed not found'));
    feeds.splice(index, 1);
    for (let entryIndex = entries.length - 1; entryIndex >= 0; entryIndex -= 1) {
      if (entries[entryIndex].feed_id === feedId) entries.splice(entryIndex, 1);
    }
    return send(response, 200, ok({ deleted: true }));
  }

  if (request.method === 'POST' && url.pathname === '/feeds') {
    const body = await readJson(request);
    const feed = {
      id: Math.max(...feeds.map((item) => item.id)) + 1,
      title: new URL(body.feed_url).hostname,
      feed_url: body.feed_url,
      category_id: body.category_id ?? null,
      unread_count: 0,
    };
    feeds.push(feed);
    return send(response, 201, ok(feed));
  }

  return send(response, 404, fail('NOT_FOUND', 'Mock route not found'));
});

server.listen(port, '0.0.0.0', () => {
  console.log(`Readline mock API listening on http://0.0.0.0:${port}`);
});
