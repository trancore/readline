import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import 'models.dart';

part 'local_database.g.dart';

class CachedCategories extends Table {
  IntColumn get id => integer()();
  TextColumn get name => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedFeeds extends Table {
  IntColumn get id => integer()();
  TextColumn get title => text()();
  IntColumn get unread => integer()();
  IntColumn get categoryId => integer().nullable()();
  TextColumn get iconUrl => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class CachedEntries extends Table {
  IntColumn get id => integer()();
  IntColumn get feedId => integer()();
  TextColumn get title => text()();
  TextColumn get url => text()();
  TextColumn get feedTitle => text()();
  TextColumn get summary => text().nullable()();
  TextColumn get publishedAt => text().nullable()();
  BoolColumn get read => boolean()();
  BoolColumn get starred => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(tables: [CachedCategories, CachedFeeds, CachedEntries])
class LocalDatabase extends _$LocalDatabase {
  LocalDatabase([QueryExecutor? executor])
    : super(executor ?? _openConnection());
  LocalDatabase.memory() : this(NativeDatabase.memory());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await migrator.addColumn(cachedFeeds, cachedFeeds.iconUrl);
    },
  );

  static QueryExecutor _openConnection() => driftDatabase(
    name: 'readline_cache',
    native: const DriftNativeOptions(
      databaseDirectory: getApplicationSupportDirectory,
    ),
  );

  Future<void> storeSnapshot({
    required List<FeedCategory> categories,
    required List<Feed> feeds,
    required List<Entry> entries,
    required String view,
    int? feedId,
    DateTime? startAt,
    DateTime? endAt,
  }) => transaction(() async {
    await delete(cachedCategories).go();
    await delete(cachedFeeds).go();
    final oldEntries = delete(cachedEntries);
    if (view == 'today' && startAt != null && endAt != null) {
      final existing = await select(cachedEntries).get();
      final ids = existing
          .where((row) => _isInRange(row.publishedAt, startAt, endAt))
          .map((row) => row.id)
          .toList();
      if (ids.isNotEmpty) {
        await (delete(cachedEntries)..where((row) => row.id.isIn(ids))).go();
      }
    } else if (view == 'unread') {
      oldEntries.where((row) => row.read.equals(false));
    } else if (view == 'starred') {
      oldEntries.where((row) => row.starred.equals(true));
    }
    if (feedId != null) {
      oldEntries.where((row) => row.feedId.equals(feedId));
    }
    await oldEntries.go();
    await batch((batch) {
      batch.insertAll(
        cachedCategories,
        categories.map(
          (item) => CachedCategoriesCompanion.insert(
            id: Value(item.id),
            name: item.name,
          ),
        ),
      );
      batch.insertAll(
        cachedFeeds,
        feeds.map(
          (item) => CachedFeedsCompanion.insert(
            id: Value(item.id),
            title: item.title,
            unread: item.unread,
            categoryId: Value(item.categoryId),
            iconUrl: Value(item.iconUrl),
          ),
        ),
      );
      batch.insertAllOnConflictUpdate(
        cachedEntries,
        entries.map(_entryCompanion),
      );
    });
  });

  Future<List<FeedCategory>> loadCategories() async => (await select(
    cachedCategories,
  ).get()).map((row) => FeedCategory(row.id, row.name)).toList();

  Future<List<Feed>> loadFeeds() async => (await select(cachedFeeds).get())
      .map(
        (row) =>
            Feed(row.id, row.title, row.unread, row.categoryId, row.iconUrl),
      )
      .toList();

  Future<List<Entry>> loadEntries({
    required String view,
    int? feedId,
    DateTime? startAt,
    DateTime? endAt,
  }) async {
    final query = select(cachedEntries);
    if (view == 'unread') query.where((row) => row.read.equals(false));
    if (view == 'starred') query.where((row) => row.starred.equals(true));
    if (feedId != null) query.where((row) => row.feedId.equals(feedId));
    query.orderBy([
      (row) =>
          OrderingTerm(expression: row.publishedAt, mode: OrderingMode.desc),
      (row) => OrderingTerm(expression: row.id, mode: OrderingMode.desc),
    ]);
    final entries = (await query.get())
        .map(
          (row) => Entry(
            id: row.id,
            feedId: row.feedId,
            title: row.title,
            url: row.url,
            feedTitle: row.feedTitle,
            summary: row.summary,
            publishedAt: row.publishedAt,
            read: row.read,
            starred: row.starred,
          ),
        )
        .toList();
    if (view == 'today' && startAt != null && endAt != null) {
      return entries
          .where((entry) => _isInRange(entry.publishedAt, startAt, endAt))
          .toList();
    }
    return entries;
  }

  bool _isInRange(String? value, DateTime startAt, DateTime endAt) {
    if (value == null) return false;
    final date = DateTime.tryParse(value)?.toUtc();
    if (date == null) return false;
    return !date.isBefore(startAt) && date.isBefore(endAt);
  }

  Future<void> updateEntryState(int entryId, {bool? read, bool? starred}) {
    return (update(
      cachedEntries,
    )..where((row) => row.id.equals(entryId))).write(
      CachedEntriesCompanion(
        read: read == null ? const Value.absent() : Value(read),
        starred: starred == null ? const Value.absent() : Value(starred),
      ),
    );
  }

  Future<void> markAllEntriesRead({int? feedId}) {
    final query = update(cachedEntries);
    if (feedId != null) query.where((row) => row.feedId.equals(feedId));
    return query.write(const CachedEntriesCompanion(read: Value(true)));
  }

  CachedEntriesCompanion _entryCompanion(Entry item) =>
      CachedEntriesCompanion.insert(
        id: Value(item.id),
        feedId: item.feedId,
        title: item.title,
        url: item.url,
        feedTitle: item.feedTitle,
        summary: Value(item.summary),
        publishedAt: Value(item.publishedAt),
        read: item.read,
        starred: item.starred,
      );
}
