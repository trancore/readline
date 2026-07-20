import { describe, expect, it, vi } from 'vitest';
import { discoverFeedIcon, iconFromHtml, resolveHttpUrl } from '../src/feed-icon';

describe('feed icon discovery', () => {
  it('resolves relative metadata and HTML icon URLs', () => {
    expect(resolveHttpUrl('/feed.png', 'https://example.com/blog/')).toBe('https://example.com/feed.png');
    expect(iconFromHtml('<link rel="icon" href="../icon.svg">', 'https://example.com/blog/')).toBe('https://example.com/icon.svg');
  });

  it('prefers feed metadata without fetching the site', async () => {
    const fetcher = vi.fn<typeof fetch>();
    await expect(discoverFeedIcon('/feed.png', 'https://example.com', 'https://example.com/rss', fetcher)).resolves.toBe('https://example.com/feed.png');
    expect(fetcher).not.toHaveBeenCalled();
  });

  it('discovers a favicon from the site HTML', async () => {
    const fetcher = vi.fn<typeof fetch>().mockResolvedValue(new Response(
      '<html><head><link rel="shortcut icon" href="/favicon-32.png"></head></html>',
      { status: 200 },
    ));
    await expect(discoverFeedIcon(undefined, 'https://example.com/articles', 'https://example.com/rss', fetcher)).resolves.toBe('https://example.com/favicon-32.png');
  });
});
