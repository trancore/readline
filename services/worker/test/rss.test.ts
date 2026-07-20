import { describe, expect, it } from 'vitest';
import { parseFeed } from '../src/rss';

describe('parseFeed', () => {
  it('normalizes RSS items', async () => {
    const result = await parseFeed(`<rss><channel><title>Example</title><link>https://example.com</link><item><guid>a</guid><title>Hello</title><link>https://example.com/a</link><pubDate>Sat, 19 Jul 2025 12:00:00 GMT</pubDate></item></channel></rss>`);
    expect(result.title).toBe('Example'); expect(result.entries[0]).toMatchObject({guid:'a',title:'Hello',url:'https://example.com/a'});
  });
  it('normalizes Atom entries', async () => {
    const result = await parseFeed(`<feed><title>Atom</title><link href="https://example.com"/><icon>/icon.png</icon><entry><id>x</id><title>Post</title><link href="https://example.com/x"/><updated>2025-07-19T12:00:00Z</updated></entry></feed>`);
    expect(result.entries[0].guid).toBe('x'); expect(result.entries[0].publishedAt).toBe('2025-07-19T12:00:00.000Z');
    expect(result.iconUrl).toBe('/icon.png');
  });

  it('extracts an RSS channel image', async () => {
    const result = await parseFeed(`<rss><channel><title>RSS</title><link>https://example.com</link><image><url>https://example.com/feed.png</url></image></channel></rss>`);
    expect(result.iconUrl).toBe('https://example.com/feed.png');
  });
});
