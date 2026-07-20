const maxHtmlBytes = 256 * 1024;

export function resolveHttpUrl(value: string | undefined, base?: string): string | undefined {
  if (!value) return undefined;
  try {
    const url = base ? new URL(value, base) : new URL(value);
    if (!['http:', 'https:'].includes(url.protocol) || url.username || url.password) return undefined;
    return url.href;
  } catch {
    return undefined;
  }
}

function attribute(tag: string, name: string): string | undefined {
  const match = tag.match(new RegExp(`\\s${name}\\s*=\\s*(?:"([^"]*)"|'([^']*)'|([^\\s>]+))`, 'i'));
  return match?.[1] ?? match?.[2] ?? match?.[3];
}

export function iconFromHtml(html: string, siteUrl: string): string | undefined {
  const links = html.match(/<link\b[^>]*>/gi) ?? [];
  const candidates = links.flatMap(tag => {
    const rel = attribute(tag, 'rel')?.toLowerCase().split(/\s+/) ?? [];
    const href = attribute(tag, 'href');
    if (!href || (!rel.includes('icon') && !rel.includes('apple-touch-icon'))) return [];
    return [{ href, priority: rel.includes('icon') ? 0 : 1 }];
  });
  candidates.sort((a, b) => a.priority - b.priority);
  return resolveHttpUrl(candidates[0]?.href, siteUrl);
}

async function limitedText(response: Response, maxBytes: number): Promise<string> {
  const declared = Number(response.headers.get('content-length'));
  if (Number.isFinite(declared) && declared > maxBytes) throw new Error('Response is too large');
  if (!response.body) return '';
  const reader = response.body.getReader();
  const chunks: Uint8Array[] = [];
  let size = 0;
  while (true) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.byteLength;
    if (size > maxBytes) {
      await reader.cancel();
      throw new Error('Response is too large');
    }
    chunks.push(value);
  }
  const bytes = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return new TextDecoder().decode(bytes);
}

export async function fetchText(
  url: string,
  maxBytes: number,
  fetcher: typeof fetch = fetch,
): Promise<string> {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), 12_000);
  try {
    const response = await fetcher(url, {
      signal: controller.signal,
      headers: { 'user-agent': 'Readline/0.1 RSS Reader' },
    });
    if (!response.ok) throw new Error(`Remote server returned HTTP ${response.status}`);
    return await limitedText(response, maxBytes);
  } finally {
    clearTimeout(timeout);
  }
}

export async function discoverFeedIcon(
  metadataIconUrl: string | undefined,
  siteUrl: string | undefined,
  feedUrl: string,
  fetcher: typeof fetch = fetch,
): Promise<string | undefined> {
  const direct = resolveHttpUrl(metadataIconUrl, siteUrl ?? feedUrl);
  if (direct) return direct;
  const site = resolveHttpUrl(siteUrl, feedUrl);
  if (!site) return undefined;
  try {
    const fromHtml = iconFromHtml(await fetchText(site, maxHtmlBytes, fetcher), site);
    if (fromHtml) return fromHtml;
  } catch {
    // A conventional favicon is still a useful fallback when HTML discovery fails.
  }
  return new URL('/favicon.ico', site).href;
}
