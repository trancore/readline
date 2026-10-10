typedef JsonMap = Map<String, dynamic>;

class Feed {
  const Feed(this.id, this.title, this.unread, this.categoryId, [this.iconUrl]);

  factory Feed.fromJson(JsonMap json) => Feed(
    json['id'] as int,
    json['title'] as String,
    json['unread_count'] as int? ?? 0,
    json['category_id'] as int?,
    json['icon_url'] as String?,
  );

  final int id;
  final String title;
  final int unread;
  final int? categoryId;
  final String? iconUrl;
}

class FeedCategory {
  const FeedCategory(this.id, this.name);

  factory FeedCategory.fromJson(JsonMap json) =>
      FeedCategory(json['id'] as int, json['name'] as String);

  final int id;
  final String name;
}

class Entry {
  Entry({
    required this.id,
    this.feedId = 0,
    required this.title,
    required this.url,
    required this.feedTitle,
    this.summary,
    this.publishedAt,
    required this.read,
    required this.starred,
  });

  factory Entry.fromJson(JsonMap json) => Entry(
    id: json['id'] as int,
    feedId: json['feed_id'] as int? ?? 0,
    title: json['title'] as String,
    url: json['url'] as String,
    feedTitle: json['feed_title'] as String,
    summary: json['summary'] as String?,
    publishedAt:
        (json['published_at'] ?? json['effective_published_at']) as String?,
    read: json['read'] == 1,
    starred: json['starred'] == 1,
  );

  final int id;
  final int feedId;
  final String title;
  final String url;
  final String feedTitle;
  final String? summary;
  final String? publishedAt;
  bool read;
  bool starred;
}
