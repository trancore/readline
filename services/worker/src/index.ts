import { Hono } from 'hono';
import { z } from 'zod';
import { cleanupOldEntries } from './cleanup';
import { fetchAndStoreFeed, fetchDueFeeds } from './fetcher';
import {
  getAppSettings,
  MAX_ENTRY_RETENTION_DAYS,
  MIN_ENTRY_RETENTION_DAYS,
  updateAppSettings,
} from './settings';
import { sendUnreadDigestIfDue } from './messaging';
import {
  fail,
  ok,
  parseBody as body,
  parseId as id,
  type AppEnv,
  verifyBearerToken,
} from './http';
import type { Bindings, FeedRow } from './types';

type EntryListRow = Record<string, unknown> & {
  id: number;
  published_at: string | null;
  created_at: string;
};
type OpmlFeedRow = {
  title: string;
  feed_url: string;
  site_url: string | null;
};

const app = new Hono<AppEnv>();

app.use('*', async (c, next) => {
  if (!await verifyBearerToken(c.req.header('authorization'), c.env.APP_API_TOKEN)) {
    return c.json(fail('UNAUTHORIZED', 'A valid bearer token is required'), 401);
  }
  await next();
});

app.onError((error, c) => {
  if (error instanceof z.ZodError) return c.json(fail('BAD_REQUEST', error.issues.map(v => v.message).join(', ')), 400);
  if (error.message === 'Invalid id') return c.json(fail('BAD_REQUEST', error.message), 400);
  console.error(JSON.stringify({
    message: 'request failed',
    method: c.req.method,
    path: c.req.path,
    error: error.message,
  }));
  return c.json(fail('INTERNAL_ERROR', 'The request could not be completed'), 500);
});

app.get('/health', c => c.json(ok({ status: 'ok' })));

const settingsInput = z.object({
  entry_retention_days: z.number().int()
    .min(MIN_ENTRY_RETENTION_DAYS)
    .max(MAX_ENTRY_RETENTION_DAYS).optional(),
  notification_mode: z.enum(['interval', 'daily']).optional(),
  notification_interval_hours: z.number().int().min(1).max(24).optional(),
  notification_time_minutes: z.number().int().min(0).max(1439).optional(),
  notification_timezone_offset_minutes: z.number().int().min(-720).max(840).optional(),
}).refine(value => Object.keys(value).length > 0);
app.get('/settings', async c => c.json(ok(await getAppSettings(c.env.DB))));
app.patch('/settings', async c => {
  const value = await body(c, settingsInput);
  return c.json(ok(await updateAppSettings(c.env.DB, value)));
});

const categoryInput = z.object({ name: z.string().trim().min(1).max(100), sort_order: z.number().int().optional() });
app.get('/categories', async c => c.json(ok((await c.env.DB.prepare(`SELECT c.*,
  (SELECT count(*) FROM feeds f WHERE f.category_id=c.id) feed_count FROM categories c ORDER BY sort_order,name`).all()).results)));
app.post('/categories', async c => {
  const v = await body(c, categoryInput); const r = await c.env.DB.prepare('INSERT INTO categories(name,sort_order) VALUES(?,?)').bind(v.name,v.sort_order ?? 0).run();
  return c.json(ok(await c.env.DB.prepare('SELECT * FROM categories WHERE id=?').bind(r.meta.last_row_id).first()), 201);
});
app.patch('/categories/:id', async c => {
  const v = await body(c, categoryInput.partial().refine(v => Object.keys(v).length > 0));
  await c.env.DB.prepare('UPDATE categories SET name=coalesce(?,name),sort_order=coalesce(?,sort_order),updated_at=CURRENT_TIMESTAMP WHERE id=?').bind(v.name ?? null,v.sort_order ?? null,id(c.req.param('id'))).run();
  return c.json(ok(await c.env.DB.prepare('SELECT * FROM categories WHERE id=?').bind(id(c.req.param('id'))).first()));
});
app.delete('/categories/:id', async c => { await c.env.DB.prepare('DELETE FROM categories WHERE id=?').bind(id(c.req.param('id'))).run(); return c.json(ok({ deleted: true })); });

const feedInput = z.object({ feed_url: z.string().url(), category_id: z.number().int().positive().nullable().optional(), fetch_interval_minutes: z.number().int().min(15).max(1440).optional(), enabled: z.boolean().optional(), title: z.string().min(1).optional() });
app.get('/feeds', async c => c.json(ok((await c.env.DB.prepare(`SELECT f.*,c.name category_name,
  (SELECT count(*) FROM entries e JOIN entry_states s ON s.entry_id=e.id WHERE e.feed_id=f.id AND s.read=0) unread_count
  FROM feeds f LEFT JOIN categories c ON c.id=f.category_id ORDER BY coalesce(c.sort_order,9999),f.title`).all()).results)));
app.post('/feeds', async c => {
  const v = await body(c, feedInput); const r = await c.env.DB.prepare(`INSERT INTO feeds(title,feed_url,category_id,fetch_interval_minutes,enabled) VALUES(?,?,?,?,?)`)
    .bind(v.title ?? new URL(v.feed_url).hostname,v.feed_url,v.category_id ?? null,v.fetch_interval_minutes ?? 60,v.enabled === false ? 0 : 1).run();
  const feed = await c.env.DB.prepare('SELECT id,title,feed_url,site_url,icon_url,category_id,fetch_interval_minutes FROM feeds WHERE id=?').bind(r.meta.last_row_id).first<FeedRow>();
  if (feed) await fetchAndStoreFeed(c.env, feed);
  return c.json(ok(await c.env.DB.prepare('SELECT * FROM feeds WHERE id=?').bind(r.meta.last_row_id).first()), 201);
});
app.patch('/feeds/:id', async c => {
  const v = await body(c, feedInput.partial().refine(v => Object.keys(v).length > 0)); const feedId=id(c.req.param('id'));
  await c.env.DB.prepare(`UPDATE feeds SET title=coalesce(?,title),feed_url=coalesce(?,feed_url),category_id=CASE WHEN ? THEN ? ELSE category_id END,
    fetch_interval_minutes=coalesce(?,fetch_interval_minutes),enabled=coalesce(?,enabled),updated_at=CURRENT_TIMESTAMP WHERE id=?`)
    .bind(v.title ?? null,v.feed_url ?? null,'category_id' in v ? 1 : 0,v.category_id ?? null,v.fetch_interval_minutes ?? null,v.enabled == null ? null : v.enabled ? 1 : 0,feedId).run();
  return c.json(ok(await c.env.DB.prepare('SELECT * FROM feeds WHERE id=?').bind(feedId).first()));
});
app.delete('/feeds/:id', async c => { await c.env.DB.prepare('DELETE FROM feeds WHERE id=?').bind(id(c.req.param('id'))).run(); return c.json(ok({deleted:true})); });
app.post('/feeds/:id/fetch', async c => {
  const feed=await c.env.DB.prepare('SELECT id,title,feed_url,site_url,icon_url,category_id,fetch_interval_minutes FROM feeds WHERE id=?').bind(id(c.req.param('id'))).first<FeedRow>();
  if (!feed) return c.json(fail('NOT_FOUND','Feed not found'),404); return c.json(ok(await fetchAndStoreFeed(c.env,feed)));
});

app.get('/entries', async c => {
  const q=c.req.query(); const limit=Math.min(Math.max(Number(q.limit)||50,1),200); const view=q.view ?? 'all';
  const clauses=['1=1']; const values: unknown[]=[];
  if(view==='unread') clauses.push('s.read=0'); else if(view==='starred') clauses.push('s.starred=1');
  const startAt = q.start_at ? z.string().datetime({ offset: true }).parse(q.start_at) : undefined;
  const endAt = q.end_at ? z.string().datetime({ offset: true }).parse(q.end_at) : undefined;
  if ((startAt == null) !== (endAt == null) || (view === 'today' && startAt == null)) {
    return c.json(fail('BAD_REQUEST', 'A complete date range is required'), 400);
  }
  if (startAt && endAt) {
    if (Date.parse(startAt) >= Date.parse(endAt)) {
      return c.json(fail('BAD_REQUEST', 'The date range must be increasing'), 400);
    }
    clauses.push('datetime(coalesce(e.published_at,e.created_at)) >= datetime(?)'); values.push(startAt);
    clauses.push('datetime(coalesce(e.published_at,e.created_at)) < datetime(?)'); values.push(endAt);
  }
  if(q.feed_id){clauses.push('e.feed_id=?');values.push(id(q.feed_id));}
  if(q.category_id){clauses.push('f.category_id=?');values.push(id(q.category_id));}
  if(q.cursor){ const [date,rawId]=decodeURIComponent(q.cursor).split('|'); clauses.push("(coalesce(e.published_at,e.created_at) < ? OR (coalesce(e.published_at,e.created_at)=? AND e.id < ?))"); values.push(date,date,id(rawId)); }
  const {results}=await c.env.DB.prepare(`SELECT e.*,coalesce(e.published_at,e.created_at) effective_published_at,f.title feed_title,s.read,s.starred,s.updated_at state_updated_at FROM entries e
    JOIN feeds f ON f.id=e.feed_id JOIN entry_states s ON s.entry_id=e.id WHERE ${clauses.join(' AND ')}
    ORDER BY coalesce(e.published_at,e.created_at) DESC,e.id DESC LIMIT ?`).bind(...values,limit+1).all<EntryListRow>();
  const hasMore=results.length>limit; const items=results.slice(0,limit); const last=items.at(-1);
  return c.json(ok({items,next_cursor:hasMore&&last?`${last.published_at ?? last.created_at}|${last.id}`:null}));
});
app.get('/entries/:id', async c => { const row=await c.env.DB.prepare(`SELECT e.*,f.title feed_title,s.read,s.starred FROM entries e JOIN feeds f ON f.id=e.feed_id JOIN entry_states s ON s.entry_id=e.id WHERE e.id=?`).bind(id(c.req.param('id'))).first(); return row?c.json(ok(row)):c.json(fail('NOT_FOUND','Entry not found'),404); });
const stateInput=z.object({read:z.boolean().optional(),starred:z.boolean().optional()}).refine(v=>v.read!=null||v.starred!=null);
app.patch('/entries/:id/state', async c => { const v=await body(c,stateInput); const entryId=id(c.req.param('id'));
  await c.env.DB.prepare(`UPDATE entry_states SET read=coalesce(?,read),starred=coalesce(?,starred),
    read_at=CASE WHEN ?=1 THEN CURRENT_TIMESTAMP WHEN ?=0 THEN NULL ELSE read_at END,
    starred_at=CASE WHEN ?=1 THEN CURRENT_TIMESTAMP WHEN ?=0 THEN NULL ELSE starred_at END,updated_at=CURRENT_TIMESTAMP WHERE entry_id=?`)
    .bind(v.read==null?null:v.read?1:0,v.starred==null?null:v.starred?1:0,v.read==null?null:v.read?1:0,v.read==null?null:v.read?1:0,v.starred==null?null:v.starred?1:0,v.starred==null?null:v.starred?1:0,entryId).run();
  return c.json(ok(await c.env.DB.prepare('SELECT * FROM entry_states WHERE entry_id=?').bind(entryId).first())); });
app.post('/entries/mark-read', async c => { const v=await body(c,z.object({ids:z.array(z.number().int().positive()).min(1).max(200),read:z.boolean().default(true)}));
  const stmts=v.ids.map(entryId=>c.env.DB.prepare(`UPDATE entry_states SET read=?,read_at=${v.read?'CURRENT_TIMESTAMP':'NULL'},updated_at=CURRENT_TIMESTAMP WHERE entry_id=?`).bind(v.read?1:0,entryId)); await c.env.DB.batch(stmts); return c.json(ok({updated:v.ids.length})); });
app.post('/entries/mark-all-read', async c => { const v=await body(c,z.object({feed_id:z.number().int().positive().optional(),category_id:z.number().int().positive().optional()}));
  const clauses=['read=0'];const vals:unknown[]=[];if(v.feed_id){clauses.push('entry_id IN (SELECT id FROM entries WHERE feed_id=?)');vals.push(v.feed_id);}if(v.category_id){clauses.push('entry_id IN (SELECT e.id FROM entries e JOIN feeds f ON f.id=e.feed_id WHERE f.category_id=?)');vals.push(v.category_id);}
  const r=await c.env.DB.prepare(`UPDATE entry_states SET read=1,read_at=CURRENT_TIMESTAMP,updated_at=CURRENT_TIMESTAMP WHERE ${clauses.join(' AND ')}`).bind(...vals).run();return c.json(ok({updated:r.meta.changes})); });

const ruleInput=z.object({name:z.string().min(1),keyword:z.string().nullable().optional(),feed_id:z.number().int().positive().nullable().optional(),category_id:z.number().int().positive().nullable().optional(),enabled:z.boolean().optional()});
app.get('/notification-rules',async c=>c.json(ok((await c.env.DB.prepare('SELECT * FROM notification_rules ORDER BY name').all()).results)));
app.post('/notification-rules',async c=>{const v=await body(c,ruleInput);const r=await c.env.DB.prepare('INSERT INTO notification_rules(name,keyword,feed_id,category_id,enabled) VALUES(?,?,?,?,?)').bind(v.name,v.keyword??null,v.feed_id??null,v.category_id??null,v.enabled===false?0:1).run();return c.json(ok(await c.env.DB.prepare('SELECT * FROM notification_rules WHERE id=?').bind(r.meta.last_row_id).first()),201);});
app.patch('/notification-rules/:id',async c=>{const v=await body(c,ruleInput.partial());const ruleId=id(c.req.param('id'));await c.env.DB.prepare('UPDATE notification_rules SET name=coalesce(?,name),keyword=coalesce(?,keyword),feed_id=coalesce(?,feed_id),category_id=coalesce(?,category_id),enabled=coalesce(?,enabled),updated_at=CURRENT_TIMESTAMP WHERE id=?').bind(v.name??null,v.keyword??null,v.feed_id??null,v.category_id??null,v.enabled==null?null:v.enabled?1:0,ruleId).run();return c.json(ok(await c.env.DB.prepare('SELECT * FROM notification_rules WHERE id=?').bind(ruleId).first()));});
app.delete('/notification-rules/:id',async c=>{await c.env.DB.prepare('DELETE FROM notification_rules WHERE id=?').bind(id(c.req.param('id'))).run();return c.json(ok({deleted:true}));});
app.post('/devices',async c=>{const v=await body(c,z.object({platform:z.enum(['ios','android','macos']),push_token:z.string().min(8)}));await c.env.DB.prepare(`INSERT INTO devices(platform,push_token) VALUES(?,?) ON CONFLICT(push_token) DO UPDATE SET platform=excluded.platform,enabled=1,updated_at=CURRENT_TIMESTAMP`).bind(v.platform,v.push_token).run();return c.json(ok(await c.env.DB.prepare('SELECT * FROM devices WHERE push_token=?').bind(v.push_token).first()),201);});
app.delete('/devices/:id',async c=>{await c.env.DB.prepare('DELETE FROM devices WHERE id=?').bind(id(c.req.param('id'))).run();return c.json(ok({deleted:true}));});

app.post('/opml/import',async c=>{const xml=await c.req.text();const urls=[...xml.matchAll(/xmlUrl=["']([^"']+)["']/gi)].map(m=>m[1].replaceAll('&amp;','&'));let added=0;for(const url of [...new Set(urls)].slice(0,500)){try{const r=await c.env.DB.prepare('INSERT OR IGNORE INTO feeds(title,feed_url) VALUES(?,?)').bind(new URL(url).hostname,url).run();added+=r.meta.changes;}catch{}}return c.json(ok({discovered:urls.length,added}));});
app.get('/opml/export',async c=>{const {results}=await c.env.DB.prepare('SELECT title,feed_url,site_url FROM feeds ORDER BY title').all<OpmlFeedRow>();const esc=(s:string)=>s.replaceAll('&','&amp;').replaceAll('"','&quot;');const outlines=results.map(f=>`<outline type="rss" text="${esc(f.title)}" xmlUrl="${esc(f.feed_url)}"${f.site_url?` htmlUrl="${esc(f.site_url)}"`:''}/>`).join('');return c.body(`<?xml version="1.0"?><opml version="2.0"><head><title>Readline subscriptions</title></head><body>${outlines}</body></opml>`,200,{'content-type':'application/xml'});});

async function runScheduledTasks(env: Bindings) {
  const cleanupPromise = cleanupOldEntries(env);
  const feeds = await fetchDueFeeds(env);
  const [cleanup, notification] = await Promise.all([
    cleanupPromise,
    sendUnreadDigestIfDue(env),
  ]);
  return { feeds, cleanup, notification };
}

export default { fetch: app.fetch, scheduled: (_event:ScheduledEvent,env:Bindings,ctx:ExecutionContext)=>ctx.waitUntil(runScheduledTasks(env)) };
export { app };
