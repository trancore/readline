import { XMLParser } from 'fast-xml-parser';
import type { ParsedEntry } from './types';

const parser = new XMLParser({ ignoreAttributes: false, attributeNamePrefix: '@_', textNodeName: '#text' });
const array = <T>(value: T | T[] | undefined): T[] => value == null ? [] : Array.isArray(value) ? value : [value];
const text = (value: unknown): string => {
  if (typeof value === 'string' || typeof value === 'number') return String(value);
  if (value && typeof value === 'object' && '#text' in value) return String((value as {'#text': unknown})['#text']);
  return '';
};
const link = (value: unknown): string => {
  if (typeof value === 'string') return value;
  const links = array(value as Record<string, unknown> | Record<string, unknown>[]);
  const preferred = links.find(v => !v['@_rel'] || v['@_rel'] === 'alternate') ?? links[0];
  return preferred ? String(preferred['@_href'] ?? preferred['#text'] ?? '') : '';
};
const iso = (value: unknown): string | undefined => {
  const raw = text(value); if (!raw) return undefined;
  const date = new Date(raw); return Number.isNaN(date.valueOf()) ? undefined : date.toISOString();
};
const image = (value: unknown): string => {
  if (!value || typeof value !== 'object') return text(value);
  const record = value as Record<string, unknown>;
  return text(record.url ?? record['@_href'] ?? record['@_url'] ?? record);
};
const stableGuid = async (parts: string[]): Promise<string> => {
  const bytes = new TextEncoder().encode(parts.join('|'));
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return [...new Uint8Array(digest)].map(v => v.toString(16).padStart(2, '0')).join('');
};

export async function parseFeed(xml: string) {
  const root = parser.parse(xml);
  const channel = root?.rss?.channel ?? root?.['rdf:RDF'];
  const atom = root?.feed;
  if (!channel && !atom) throw new Error('Unsupported RSS/Atom document');
  const source = channel ?? atom;
  const rawItems = array(channel ? source.item : source.entry);
  const entries: ParsedEntry[] = [];
  for (const item of rawItems) {
    const title = text(item.title).trim() || 'Untitled';
    const url = link(item.link).trim();
    const publishedAt = iso(item.pubDate ?? item.published ?? item.updated ?? item['dc:date']);
    const guidValue = text(item.guid ?? item.id).trim();
    const guid = guidValue || url || await stableGuid([title, publishedAt ?? '', url]);
    entries.push({
      guid, title, url,
      summary: text(item.description ?? item.summary ?? item.content ?? item['content:encoded']) || undefined,
      author: text(item.author?.name ?? item.author ?? item['dc:creator']) || undefined,
      imageUrl: item.enclosure?.['@_type']?.startsWith('image/') ? item.enclosure['@_url'] : item['media:content']?.['@_url'],
      publishedAt,
    });
  }
  const iconUrl = channel
    ? image(source.image) || image(source['itunes:image'])
    : text(source.icon).trim() || text(source.logo).trim();
  return {
    title: text(source.title).trim() || 'Untitled feed',
    siteUrl: link(source.link) || undefined,
    iconUrl: iconUrl || undefined,
    entries,
  };
}
