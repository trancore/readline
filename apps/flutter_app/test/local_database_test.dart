import 'package:flutter_test/flutter_test.dart';
import 'package:readline/local_database.dart';
import 'package:readline/models.dart';

void main() {
  late LocalDatabase database;

  setUp(() => database = LocalDatabase.memory());
  tearDown(() => database.close());

  test('stores and restores a reader snapshot', () async {
    await database.storeSnapshot(
      categories: const [FeedCategory(1, 'Development')],
      feeds: const [
        Feed(2, 'Flutter News', 1, 1, 'https://example.com/icon.png'),
      ],
      view: 'all',
      entries: [
        Entry(
          id: 3,
          feedId: 2,
          title: 'Offline article',
          url: 'https://example.com/article',
          feedTitle: 'Flutter News',
          read: false,
          starred: true,
        ),
      ],
    );

    expect((await database.loadCategories()).single.name, 'Development');
    final feed = (await database.loadFeeds()).single;
    expect(feed.title, 'Flutter News');
    expect(feed.iconUrl, 'https://example.com/icon.png');
    final entries = await database.loadEntries(view: 'starred');
    expect(entries.single.title, 'Offline article');
    expect(entries.single.feedId, 2);
  });

  test('updates cached state and filters unread entries', () async {
    final entry = Entry(
      id: 1,
      feedId: 2,
      title: 'Article',
      url: 'https://example.com/article',
      feedTitle: 'Feed',
      read: false,
      starred: false,
    );
    await database.storeSnapshot(
      categories: [],
      feeds: [],
      entries: [entry],
      view: 'all',
    );

    expect(await database.loadEntries(view: 'unread'), hasLength(1));
    await database.updateEntryState(1, read: true, starred: true);
    expect(await database.loadEntries(view: 'unread'), isEmpty);
    expect(await database.loadEntries(view: 'starred'), hasLength(1));
  });

  test('loads only cached entries within the Today date range', () async {
    await database.storeSnapshot(
      categories: [],
      feeds: [],
      entries: [
        Entry(
          id: 1,
          title: 'Today',
          url: 'https://example.com/today',
          feedTitle: 'Feed',
          publishedAt: '2026-10-10T00:00:00.000Z',
          read: false,
          starred: false,
        ),
        Entry(
          id: 2,
          title: 'Yesterday',
          url: 'https://example.com/yesterday',
          feedTitle: 'Feed',
          publishedAt: '2026-10-09T23:59:59.000Z',
          read: false,
          starred: false,
        ),
      ],
      view: 'all',
    );

    final today = await database.loadEntries(
      view: 'today',
      startAt: DateTime.utc(2026, 10, 10),
      endAt: DateTime.utc(2026, 10, 11),
    );

    expect(today.map((entry) => entry.id), [1]);
  });

  test('marks all cached entries in a feed as read', () async {
    await database.storeSnapshot(
      categories: [],
      feeds: [],
      entries: [
        Entry(
          id: 1,
          feedId: 10,
          title: 'Target',
          url: 'https://example.com/target',
          feedTitle: 'Target feed',
          read: false,
          starred: false,
        ),
        Entry(
          id: 2,
          feedId: 20,
          title: 'Other',
          url: 'https://example.com/other',
          feedTitle: 'Other feed',
          read: false,
          starred: false,
        ),
      ],
      view: 'all',
    );

    await database.markAllEntriesRead(feedId: 10);

    final unread = await database.loadEntries(view: 'unread');
    expect(unread.map((entry) => entry.id), [2]);
  });
}
