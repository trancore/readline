// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_database.dart';

// ignore_for_file: type=lint
class $CachedCategoriesTable extends CachedCategories
    with TableInfo<$CachedCategoriesTable, CachedCategory> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedCategoriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_categories';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedCategory> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedCategory map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedCategory(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $CachedCategoriesTable createAlias(String alias) {
    return $CachedCategoriesTable(attachedDatabase, alias);
  }
}

class CachedCategory extends DataClass implements Insertable<CachedCategory> {
  final int id;
  final String name;
  const CachedCategory({required this.id, required this.name});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    return map;
  }

  CachedCategoriesCompanion toCompanion(bool nullToAbsent) {
    return CachedCategoriesCompanion(id: Value(id), name: Value(name));
  }

  factory CachedCategory.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedCategory(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
    };
  }

  CachedCategory copyWith({int? id, String? name}) =>
      CachedCategory(id: id ?? this.id, name: name ?? this.name);
  CachedCategory copyWithCompanion(CachedCategoriesCompanion data) {
    return CachedCategory(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedCategory(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedCategory &&
          other.id == this.id &&
          other.name == this.name);
}

class CachedCategoriesCompanion extends UpdateCompanion<CachedCategory> {
  final Value<int> id;
  final Value<String> name;
  const CachedCategoriesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
  });
  CachedCategoriesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
  }) : name = Value(name);
  static Insertable<CachedCategory> custom({
    Expression<int>? id,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
    });
  }

  CachedCategoriesCompanion copyWith({Value<int>? id, Value<String>? name}) {
    return CachedCategoriesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedCategoriesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $CachedFeedsTable extends CachedFeeds
    with TableInfo<$CachedFeedsTable, CachedFeed> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFeedsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unreadMeta = const VerificationMeta('unread');
  @override
  late final GeneratedColumn<int> unread = GeneratedColumn<int>(
    'unread',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryIdMeta = const VerificationMeta(
    'categoryId',
  );
  @override
  late final GeneratedColumn<int> categoryId = GeneratedColumn<int>(
    'category_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _iconUrlMeta = const VerificationMeta(
    'iconUrl',
  );
  @override
  late final GeneratedColumn<String> iconUrl = GeneratedColumn<String>(
    'icon_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    unread,
    categoryId,
    iconUrl,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_feeds';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFeed> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('unread')) {
      context.handle(
        _unreadMeta,
        unread.isAcceptableOrUnknown(data['unread']!, _unreadMeta),
      );
    } else if (isInserting) {
      context.missing(_unreadMeta);
    }
    if (data.containsKey('category_id')) {
      context.handle(
        _categoryIdMeta,
        categoryId.isAcceptableOrUnknown(data['category_id']!, _categoryIdMeta),
      );
    }
    if (data.containsKey('icon_url')) {
      context.handle(
        _iconUrlMeta,
        iconUrl.isAcceptableOrUnknown(data['icon_url']!, _iconUrlMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedFeed map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFeed(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      unread: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unread'],
      )!,
      categoryId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}category_id'],
      ),
      iconUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon_url'],
      ),
    );
  }

  @override
  $CachedFeedsTable createAlias(String alias) {
    return $CachedFeedsTable(attachedDatabase, alias);
  }
}

class CachedFeed extends DataClass implements Insertable<CachedFeed> {
  final int id;
  final String title;
  final int unread;
  final int? categoryId;
  final String? iconUrl;
  const CachedFeed({
    required this.id,
    required this.title,
    required this.unread,
    this.categoryId,
    this.iconUrl,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['title'] = Variable<String>(title);
    map['unread'] = Variable<int>(unread);
    if (!nullToAbsent || categoryId != null) {
      map['category_id'] = Variable<int>(categoryId);
    }
    if (!nullToAbsent || iconUrl != null) {
      map['icon_url'] = Variable<String>(iconUrl);
    }
    return map;
  }

  CachedFeedsCompanion toCompanion(bool nullToAbsent) {
    return CachedFeedsCompanion(
      id: Value(id),
      title: Value(title),
      unread: Value(unread),
      categoryId: categoryId == null && nullToAbsent
          ? const Value.absent()
          : Value(categoryId),
      iconUrl: iconUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(iconUrl),
    );
  }

  factory CachedFeed.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFeed(
      id: serializer.fromJson<int>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      unread: serializer.fromJson<int>(json['unread']),
      categoryId: serializer.fromJson<int?>(json['categoryId']),
      iconUrl: serializer.fromJson<String?>(json['iconUrl']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'title': serializer.toJson<String>(title),
      'unread': serializer.toJson<int>(unread),
      'categoryId': serializer.toJson<int?>(categoryId),
      'iconUrl': serializer.toJson<String?>(iconUrl),
    };
  }

  CachedFeed copyWith({
    int? id,
    String? title,
    int? unread,
    Value<int?> categoryId = const Value.absent(),
    Value<String?> iconUrl = const Value.absent(),
  }) => CachedFeed(
    id: id ?? this.id,
    title: title ?? this.title,
    unread: unread ?? this.unread,
    categoryId: categoryId.present ? categoryId.value : this.categoryId,
    iconUrl: iconUrl.present ? iconUrl.value : this.iconUrl,
  );
  CachedFeed copyWithCompanion(CachedFeedsCompanion data) {
    return CachedFeed(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      unread: data.unread.present ? data.unread.value : this.unread,
      categoryId: data.categoryId.present
          ? data.categoryId.value
          : this.categoryId,
      iconUrl: data.iconUrl.present ? data.iconUrl.value : this.iconUrl,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFeed(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('unread: $unread, ')
          ..write('categoryId: $categoryId, ')
          ..write('iconUrl: $iconUrl')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, title, unread, categoryId, iconUrl);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFeed &&
          other.id == this.id &&
          other.title == this.title &&
          other.unread == this.unread &&
          other.categoryId == this.categoryId &&
          other.iconUrl == this.iconUrl);
}

class CachedFeedsCompanion extends UpdateCompanion<CachedFeed> {
  final Value<int> id;
  final Value<String> title;
  final Value<int> unread;
  final Value<int?> categoryId;
  final Value<String?> iconUrl;
  const CachedFeedsCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.unread = const Value.absent(),
    this.categoryId = const Value.absent(),
    this.iconUrl = const Value.absent(),
  });
  CachedFeedsCompanion.insert({
    this.id = const Value.absent(),
    required String title,
    required int unread,
    this.categoryId = const Value.absent(),
    this.iconUrl = const Value.absent(),
  }) : title = Value(title),
       unread = Value(unread);
  static Insertable<CachedFeed> custom({
    Expression<int>? id,
    Expression<String>? title,
    Expression<int>? unread,
    Expression<int>? categoryId,
    Expression<String>? iconUrl,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (unread != null) 'unread': unread,
      if (categoryId != null) 'category_id': categoryId,
      if (iconUrl != null) 'icon_url': iconUrl,
    });
  }

  CachedFeedsCompanion copyWith({
    Value<int>? id,
    Value<String>? title,
    Value<int>? unread,
    Value<int?>? categoryId,
    Value<String?>? iconUrl,
  }) {
    return CachedFeedsCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      unread: unread ?? this.unread,
      categoryId: categoryId ?? this.categoryId,
      iconUrl: iconUrl ?? this.iconUrl,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (unread.present) {
      map['unread'] = Variable<int>(unread.value);
    }
    if (categoryId.present) {
      map['category_id'] = Variable<int>(categoryId.value);
    }
    if (iconUrl.present) {
      map['icon_url'] = Variable<String>(iconUrl.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFeedsCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('unread: $unread, ')
          ..write('categoryId: $categoryId, ')
          ..write('iconUrl: $iconUrl')
          ..write(')'))
        .toString();
  }
}

class $CachedEntriesTable extends CachedEntries
    with TableInfo<$CachedEntriesTable, CachedEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _feedIdMeta = const VerificationMeta('feedId');
  @override
  late final GeneratedColumn<int> feedId = GeneratedColumn<int>(
    'feed_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _feedTitleMeta = const VerificationMeta(
    'feedTitle',
  );
  @override
  late final GeneratedColumn<String> feedTitle = GeneratedColumn<String>(
    'feed_title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publishedAtMeta = const VerificationMeta(
    'publishedAt',
  );
  @override
  late final GeneratedColumn<String> publishedAt = GeneratedColumn<String>(
    'published_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readMeta = const VerificationMeta('read');
  @override
  late final GeneratedColumn<bool> read = GeneratedColumn<bool>(
    'read',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("read" IN (0, 1))',
    ),
  );
  static const VerificationMeta _starredMeta = const VerificationMeta(
    'starred',
  );
  @override
  late final GeneratedColumn<bool> starred = GeneratedColumn<bool>(
    'starred',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("starred" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    feedId,
    title,
    url,
    feedTitle,
    summary,
    publishedAt,
    read,
    starred,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('feed_id')) {
      context.handle(
        _feedIdMeta,
        feedId.isAcceptableOrUnknown(data['feed_id']!, _feedIdMeta),
      );
    } else if (isInserting) {
      context.missing(_feedIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('feed_title')) {
      context.handle(
        _feedTitleMeta,
        feedTitle.isAcceptableOrUnknown(data['feed_title']!, _feedTitleMeta),
      );
    } else if (isInserting) {
      context.missing(_feedTitleMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('published_at')) {
      context.handle(
        _publishedAtMeta,
        publishedAt.isAcceptableOrUnknown(
          data['published_at']!,
          _publishedAtMeta,
        ),
      );
    }
    if (data.containsKey('read')) {
      context.handle(
        _readMeta,
        read.isAcceptableOrUnknown(data['read']!, _readMeta),
      );
    } else if (isInserting) {
      context.missing(_readMeta);
    }
    if (data.containsKey('starred')) {
      context.handle(
        _starredMeta,
        starred.isAcceptableOrUnknown(data['starred']!, _starredMeta),
      );
    } else if (isInserting) {
      context.missing(_starredMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CachedEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedEntry(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      feedId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}feed_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      feedTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}feed_title'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      ),
      publishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}published_at'],
      ),
      read: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}read'],
      )!,
      starred: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}starred'],
      )!,
    );
  }

  @override
  $CachedEntriesTable createAlias(String alias) {
    return $CachedEntriesTable(attachedDatabase, alias);
  }
}

class CachedEntry extends DataClass implements Insertable<CachedEntry> {
  final int id;
  final int feedId;
  final String title;
  final String url;
  final String feedTitle;
  final String? summary;
  final String? publishedAt;
  final bool read;
  final bool starred;
  const CachedEntry({
    required this.id,
    required this.feedId,
    required this.title,
    required this.url,
    required this.feedTitle,
    this.summary,
    this.publishedAt,
    required this.read,
    required this.starred,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['feed_id'] = Variable<int>(feedId);
    map['title'] = Variable<String>(title);
    map['url'] = Variable<String>(url);
    map['feed_title'] = Variable<String>(feedTitle);
    if (!nullToAbsent || summary != null) {
      map['summary'] = Variable<String>(summary);
    }
    if (!nullToAbsent || publishedAt != null) {
      map['published_at'] = Variable<String>(publishedAt);
    }
    map['read'] = Variable<bool>(read);
    map['starred'] = Variable<bool>(starred);
    return map;
  }

  CachedEntriesCompanion toCompanion(bool nullToAbsent) {
    return CachedEntriesCompanion(
      id: Value(id),
      feedId: Value(feedId),
      title: Value(title),
      url: Value(url),
      feedTitle: Value(feedTitle),
      summary: summary == null && nullToAbsent
          ? const Value.absent()
          : Value(summary),
      publishedAt: publishedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(publishedAt),
      read: Value(read),
      starred: Value(starred),
    );
  }

  factory CachedEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedEntry(
      id: serializer.fromJson<int>(json['id']),
      feedId: serializer.fromJson<int>(json['feedId']),
      title: serializer.fromJson<String>(json['title']),
      url: serializer.fromJson<String>(json['url']),
      feedTitle: serializer.fromJson<String>(json['feedTitle']),
      summary: serializer.fromJson<String?>(json['summary']),
      publishedAt: serializer.fromJson<String?>(json['publishedAt']),
      read: serializer.fromJson<bool>(json['read']),
      starred: serializer.fromJson<bool>(json['starred']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'feedId': serializer.toJson<int>(feedId),
      'title': serializer.toJson<String>(title),
      'url': serializer.toJson<String>(url),
      'feedTitle': serializer.toJson<String>(feedTitle),
      'summary': serializer.toJson<String?>(summary),
      'publishedAt': serializer.toJson<String?>(publishedAt),
      'read': serializer.toJson<bool>(read),
      'starred': serializer.toJson<bool>(starred),
    };
  }

  CachedEntry copyWith({
    int? id,
    int? feedId,
    String? title,
    String? url,
    String? feedTitle,
    Value<String?> summary = const Value.absent(),
    Value<String?> publishedAt = const Value.absent(),
    bool? read,
    bool? starred,
  }) => CachedEntry(
    id: id ?? this.id,
    feedId: feedId ?? this.feedId,
    title: title ?? this.title,
    url: url ?? this.url,
    feedTitle: feedTitle ?? this.feedTitle,
    summary: summary.present ? summary.value : this.summary,
    publishedAt: publishedAt.present ? publishedAt.value : this.publishedAt,
    read: read ?? this.read,
    starred: starred ?? this.starred,
  );
  CachedEntry copyWithCompanion(CachedEntriesCompanion data) {
    return CachedEntry(
      id: data.id.present ? data.id.value : this.id,
      feedId: data.feedId.present ? data.feedId.value : this.feedId,
      title: data.title.present ? data.title.value : this.title,
      url: data.url.present ? data.url.value : this.url,
      feedTitle: data.feedTitle.present ? data.feedTitle.value : this.feedTitle,
      summary: data.summary.present ? data.summary.value : this.summary,
      publishedAt: data.publishedAt.present
          ? data.publishedAt.value
          : this.publishedAt,
      read: data.read.present ? data.read.value : this.read,
      starred: data.starred.present ? data.starred.value : this.starred,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedEntry(')
          ..write('id: $id, ')
          ..write('feedId: $feedId, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('feedTitle: $feedTitle, ')
          ..write('summary: $summary, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('read: $read, ')
          ..write('starred: $starred')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    feedId,
    title,
    url,
    feedTitle,
    summary,
    publishedAt,
    read,
    starred,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedEntry &&
          other.id == this.id &&
          other.feedId == this.feedId &&
          other.title == this.title &&
          other.url == this.url &&
          other.feedTitle == this.feedTitle &&
          other.summary == this.summary &&
          other.publishedAt == this.publishedAt &&
          other.read == this.read &&
          other.starred == this.starred);
}

class CachedEntriesCompanion extends UpdateCompanion<CachedEntry> {
  final Value<int> id;
  final Value<int> feedId;
  final Value<String> title;
  final Value<String> url;
  final Value<String> feedTitle;
  final Value<String?> summary;
  final Value<String?> publishedAt;
  final Value<bool> read;
  final Value<bool> starred;
  const CachedEntriesCompanion({
    this.id = const Value.absent(),
    this.feedId = const Value.absent(),
    this.title = const Value.absent(),
    this.url = const Value.absent(),
    this.feedTitle = const Value.absent(),
    this.summary = const Value.absent(),
    this.publishedAt = const Value.absent(),
    this.read = const Value.absent(),
    this.starred = const Value.absent(),
  });
  CachedEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int feedId,
    required String title,
    required String url,
    required String feedTitle,
    this.summary = const Value.absent(),
    this.publishedAt = const Value.absent(),
    required bool read,
    required bool starred,
  }) : feedId = Value(feedId),
       title = Value(title),
       url = Value(url),
       feedTitle = Value(feedTitle),
       read = Value(read),
       starred = Value(starred);
  static Insertable<CachedEntry> custom({
    Expression<int>? id,
    Expression<int>? feedId,
    Expression<String>? title,
    Expression<String>? url,
    Expression<String>? feedTitle,
    Expression<String>? summary,
    Expression<String>? publishedAt,
    Expression<bool>? read,
    Expression<bool>? starred,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (feedId != null) 'feed_id': feedId,
      if (title != null) 'title': title,
      if (url != null) 'url': url,
      if (feedTitle != null) 'feed_title': feedTitle,
      if (summary != null) 'summary': summary,
      if (publishedAt != null) 'published_at': publishedAt,
      if (read != null) 'read': read,
      if (starred != null) 'starred': starred,
    });
  }

  CachedEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? feedId,
    Value<String>? title,
    Value<String>? url,
    Value<String>? feedTitle,
    Value<String?>? summary,
    Value<String?>? publishedAt,
    Value<bool>? read,
    Value<bool>? starred,
  }) {
    return CachedEntriesCompanion(
      id: id ?? this.id,
      feedId: feedId ?? this.feedId,
      title: title ?? this.title,
      url: url ?? this.url,
      feedTitle: feedTitle ?? this.feedTitle,
      summary: summary ?? this.summary,
      publishedAt: publishedAt ?? this.publishedAt,
      read: read ?? this.read,
      starred: starred ?? this.starred,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (feedId.present) {
      map['feed_id'] = Variable<int>(feedId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (feedTitle.present) {
      map['feed_title'] = Variable<String>(feedTitle.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (publishedAt.present) {
      map['published_at'] = Variable<String>(publishedAt.value);
    }
    if (read.present) {
      map['read'] = Variable<bool>(read.value);
    }
    if (starred.present) {
      map['starred'] = Variable<bool>(starred.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedEntriesCompanion(')
          ..write('id: $id, ')
          ..write('feedId: $feedId, ')
          ..write('title: $title, ')
          ..write('url: $url, ')
          ..write('feedTitle: $feedTitle, ')
          ..write('summary: $summary, ')
          ..write('publishedAt: $publishedAt, ')
          ..write('read: $read, ')
          ..write('starred: $starred')
          ..write(')'))
        .toString();
  }
}

abstract class _$LocalDatabase extends GeneratedDatabase {
  _$LocalDatabase(QueryExecutor e) : super(e);
  $LocalDatabaseManager get managers => $LocalDatabaseManager(this);
  late final $CachedCategoriesTable cachedCategories = $CachedCategoriesTable(
    this,
  );
  late final $CachedFeedsTable cachedFeeds = $CachedFeedsTable(this);
  late final $CachedEntriesTable cachedEntries = $CachedEntriesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    cachedCategories,
    cachedFeeds,
    cachedEntries,
  ];
}

typedef $$CachedCategoriesTableCreateCompanionBuilder =
    CachedCategoriesCompanion Function({Value<int> id, required String name});
typedef $$CachedCategoriesTableUpdateCompanionBuilder =
    CachedCategoriesCompanion Function({Value<int> id, Value<String> name});

class $$CachedCategoriesTableFilterComposer
    extends Composer<_$LocalDatabase, $CachedCategoriesTable> {
  $$CachedCategoriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedCategoriesTableOrderingComposer
    extends Composer<_$LocalDatabase, $CachedCategoriesTable> {
  $$CachedCategoriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedCategoriesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $CachedCategoriesTable> {
  $$CachedCategoriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$CachedCategoriesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $CachedCategoriesTable,
          CachedCategory,
          $$CachedCategoriesTableFilterComposer,
          $$CachedCategoriesTableOrderingComposer,
          $$CachedCategoriesTableAnnotationComposer,
          $$CachedCategoriesTableCreateCompanionBuilder,
          $$CachedCategoriesTableUpdateCompanionBuilder,
          (
            CachedCategory,
            BaseReferences<
              _$LocalDatabase,
              $CachedCategoriesTable,
              CachedCategory
            >,
          ),
          CachedCategory,
          PrefetchHooks Function()
        > {
  $$CachedCategoriesTableTableManager(
    _$LocalDatabase db,
    $CachedCategoriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedCategoriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedCategoriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedCategoriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
              }) => CachedCategoriesCompanion(id: id, name: name),
          createCompanionCallback:
              ({Value<int> id = const Value.absent(), required String name}) =>
                  CachedCategoriesCompanion.insert(id: id, name: name),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedCategoriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $CachedCategoriesTable,
      CachedCategory,
      $$CachedCategoriesTableFilterComposer,
      $$CachedCategoriesTableOrderingComposer,
      $$CachedCategoriesTableAnnotationComposer,
      $$CachedCategoriesTableCreateCompanionBuilder,
      $$CachedCategoriesTableUpdateCompanionBuilder,
      (
        CachedCategory,
        BaseReferences<_$LocalDatabase, $CachedCategoriesTable, CachedCategory>,
      ),
      CachedCategory,
      PrefetchHooks Function()
    >;
typedef $$CachedFeedsTableCreateCompanionBuilder =
    CachedFeedsCompanion Function({
      Value<int> id,
      required String title,
      required int unread,
      Value<int?> categoryId,
      Value<String?> iconUrl,
    });
typedef $$CachedFeedsTableUpdateCompanionBuilder =
    CachedFeedsCompanion Function({
      Value<int> id,
      Value<String> title,
      Value<int> unread,
      Value<int?> categoryId,
      Value<String?> iconUrl,
    });

class $$CachedFeedsTableFilterComposer
    extends Composer<_$LocalDatabase, $CachedFeedsTable> {
  $$CachedFeedsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get unread => $composableBuilder(
    column: $table.unread,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get iconUrl => $composableBuilder(
    column: $table.iconUrl,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFeedsTableOrderingComposer
    extends Composer<_$LocalDatabase, $CachedFeedsTable> {
  $$CachedFeedsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unread => $composableBuilder(
    column: $table.unread,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get iconUrl => $composableBuilder(
    column: $table.iconUrl,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFeedsTableAnnotationComposer
    extends Composer<_$LocalDatabase, $CachedFeedsTable> {
  $$CachedFeedsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<int> get unread =>
      $composableBuilder(column: $table.unread, builder: (column) => column);

  GeneratedColumn<int> get categoryId => $composableBuilder(
    column: $table.categoryId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get iconUrl =>
      $composableBuilder(column: $table.iconUrl, builder: (column) => column);
}

class $$CachedFeedsTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $CachedFeedsTable,
          CachedFeed,
          $$CachedFeedsTableFilterComposer,
          $$CachedFeedsTableOrderingComposer,
          $$CachedFeedsTableAnnotationComposer,
          $$CachedFeedsTableCreateCompanionBuilder,
          $$CachedFeedsTableUpdateCompanionBuilder,
          (
            CachedFeed,
            BaseReferences<_$LocalDatabase, $CachedFeedsTable, CachedFeed>,
          ),
          CachedFeed,
          PrefetchHooks Function()
        > {
  $$CachedFeedsTableTableManager(_$LocalDatabase db, $CachedFeedsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFeedsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFeedsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFeedsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<int> unread = const Value.absent(),
                Value<int?> categoryId = const Value.absent(),
                Value<String?> iconUrl = const Value.absent(),
              }) => CachedFeedsCompanion(
                id: id,
                title: title,
                unread: unread,
                categoryId: categoryId,
                iconUrl: iconUrl,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String title,
                required int unread,
                Value<int?> categoryId = const Value.absent(),
                Value<String?> iconUrl = const Value.absent(),
              }) => CachedFeedsCompanion.insert(
                id: id,
                title: title,
                unread: unread,
                categoryId: categoryId,
                iconUrl: iconUrl,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFeedsTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $CachedFeedsTable,
      CachedFeed,
      $$CachedFeedsTableFilterComposer,
      $$CachedFeedsTableOrderingComposer,
      $$CachedFeedsTableAnnotationComposer,
      $$CachedFeedsTableCreateCompanionBuilder,
      $$CachedFeedsTableUpdateCompanionBuilder,
      (
        CachedFeed,
        BaseReferences<_$LocalDatabase, $CachedFeedsTable, CachedFeed>,
      ),
      CachedFeed,
      PrefetchHooks Function()
    >;
typedef $$CachedEntriesTableCreateCompanionBuilder =
    CachedEntriesCompanion Function({
      Value<int> id,
      required int feedId,
      required String title,
      required String url,
      required String feedTitle,
      Value<String?> summary,
      Value<String?> publishedAt,
      required bool read,
      required bool starred,
    });
typedef $$CachedEntriesTableUpdateCompanionBuilder =
    CachedEntriesCompanion Function({
      Value<int> id,
      Value<int> feedId,
      Value<String> title,
      Value<String> url,
      Value<String> feedTitle,
      Value<String?> summary,
      Value<String?> publishedAt,
      Value<bool> read,
      Value<bool> starred,
    });

class $$CachedEntriesTableFilterComposer
    extends Composer<_$LocalDatabase, $CachedEntriesTable> {
  $$CachedEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get feedId => $composableBuilder(
    column: $table.feedId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get feedTitle => $composableBuilder(
    column: $table.feedTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get read => $composableBuilder(
    column: $table.read,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get starred => $composableBuilder(
    column: $table.starred,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedEntriesTableOrderingComposer
    extends Composer<_$LocalDatabase, $CachedEntriesTable> {
  $$CachedEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get feedId => $composableBuilder(
    column: $table.feedId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get feedTitle => $composableBuilder(
    column: $table.feedTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get read => $composableBuilder(
    column: $table.read,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get starred => $composableBuilder(
    column: $table.starred,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedEntriesTableAnnotationComposer
    extends Composer<_$LocalDatabase, $CachedEntriesTable> {
  $$CachedEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get feedId =>
      $composableBuilder(column: $table.feedId, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<String> get feedTitle =>
      $composableBuilder(column: $table.feedTitle, builder: (column) => column);

  GeneratedColumn<String> get summary =>
      $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumn<String> get publishedAt => $composableBuilder(
    column: $table.publishedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get read =>
      $composableBuilder(column: $table.read, builder: (column) => column);

  GeneratedColumn<bool> get starred =>
      $composableBuilder(column: $table.starred, builder: (column) => column);
}

class $$CachedEntriesTableTableManager
    extends
        RootTableManager<
          _$LocalDatabase,
          $CachedEntriesTable,
          CachedEntry,
          $$CachedEntriesTableFilterComposer,
          $$CachedEntriesTableOrderingComposer,
          $$CachedEntriesTableAnnotationComposer,
          $$CachedEntriesTableCreateCompanionBuilder,
          $$CachedEntriesTableUpdateCompanionBuilder,
          (
            CachedEntry,
            BaseReferences<_$LocalDatabase, $CachedEntriesTable, CachedEntry>,
          ),
          CachedEntry,
          PrefetchHooks Function()
        > {
  $$CachedEntriesTableTableManager(
    _$LocalDatabase db,
    $CachedEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> feedId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> url = const Value.absent(),
                Value<String> feedTitle = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                Value<String?> publishedAt = const Value.absent(),
                Value<bool> read = const Value.absent(),
                Value<bool> starred = const Value.absent(),
              }) => CachedEntriesCompanion(
                id: id,
                feedId: feedId,
                title: title,
                url: url,
                feedTitle: feedTitle,
                summary: summary,
                publishedAt: publishedAt,
                read: read,
                starred: starred,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int feedId,
                required String title,
                required String url,
                required String feedTitle,
                Value<String?> summary = const Value.absent(),
                Value<String?> publishedAt = const Value.absent(),
                required bool read,
                required bool starred,
              }) => CachedEntriesCompanion.insert(
                id: id,
                feedId: feedId,
                title: title,
                url: url,
                feedTitle: feedTitle,
                summary: summary,
                publishedAt: publishedAt,
                read: read,
                starred: starred,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$LocalDatabase,
      $CachedEntriesTable,
      CachedEntry,
      $$CachedEntriesTableFilterComposer,
      $$CachedEntriesTableOrderingComposer,
      $$CachedEntriesTableAnnotationComposer,
      $$CachedEntriesTableCreateCompanionBuilder,
      $$CachedEntriesTableUpdateCompanionBuilder,
      (
        CachedEntry,
        BaseReferences<_$LocalDatabase, $CachedEntriesTable, CachedEntry>,
      ),
      CachedEntry,
      PrefetchHooks Function()
    >;

class $LocalDatabaseManager {
  final _$LocalDatabase _db;
  $LocalDatabaseManager(this._db);
  $$CachedCategoriesTableTableManager get cachedCategories =>
      $$CachedCategoriesTableTableManager(_db, _db.cachedCategories);
  $$CachedFeedsTableTableManager get cachedFeeds =>
      $$CachedFeedsTableTableManager(_db, _db.cachedFeeds);
  $$CachedEntriesTableTableManager get cachedEntries =>
      $$CachedEntriesTableTableManager(_db, _db.cachedEntries);
}
