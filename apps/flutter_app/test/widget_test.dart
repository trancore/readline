import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readline/api.dart';
import 'package:readline/local_database.dart';
import 'package:readline/main.dart';
import 'package:readline/push_registration.dart';

class FakePushRegistration implements PushRegistration {
  final enabledValues = <bool>[];

  @override
  Future<void> setEnabled(bool enabled) async => enabledValues.add(enabled);

  @override
  Future<void> dispose() async {}
}

void main() {
  late LocalDatabase database;
  late FakePushRegistration pushRegistration;

  setUp(() {
    database = LocalDatabase.memory();
    pushRegistration = FakePushRegistration();
  });
  tearDown(() => database.close());

  testWidgets('shows the Readline shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ReadlineApp(database: database, pushRegistration: pushRegistration),
    );
    expect(find.text('Unread'), findsWidgets);
  });

  testWidgets('loads the Today view with the local date range', (tester) async {
    SharedPreferences.setMockInitialValues({});
    Uri? entriesUri;
    final client = MockClient((request) async {
      if (request.url.path == '/categories' || request.url.path == '/feeds') {
        return http.Response('{"data":[],"error":null}', 200);
      }
      if (request.url.path == '/entries') {
        entriesUri = request.url;
        return http.Response(
          '{"data":{"items":[],"next_cursor":null},"error":null}',
          200,
        );
      }
      return http.Response(
        '{"data":null,"error":{"message":"Not found"}}',
        404,
      );
    });

    await tester.pumpWidget(
      ReadlineApp(
        api: Api(baseUrl: 'https://example.test', client: client),
        database: database,
        pushRegistration: pushRegistration,
      ),
    );
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();

    expect(entriesUri?.queryParameters['view'], 'today');
    final startAt = DateTime.parse(entriesUri!.queryParameters['start_at']!);
    final endAt = DateTime.parse(entriesUri!.queryParameters['end_at']!);
    expect(startAt.toLocal().hour, 0);
    expect(startAt.toLocal().minute, 0);
    expect(endAt.difference(startAt), const Duration(days: 1));
  });

  testWidgets('changes and persists the selected theme', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ReadlineApp(database: database, pushRegistration: pushRegistration),
    );
    await tester.pumpAndSettle();

    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('theme_mode'), 'dark');
  });

  testWidgets('changes and persists the notification setting', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ReadlineApp(database: database, pushRegistration: pushRegistration),
    );
    await tester.pumpAndSettle();

    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();

    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getBool('notifications_enabled'), isFalse);
    expect(pushRegistration.enabledValues, contains(false));
  });

  testWidgets('changes and persists the color theme', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ReadlineApp(database: database, pushRegistration: pushRegistration),
    );
    await tester.pumpAndSettle();

    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme?.colorScheme.primary, isNot(const Color(0xff176b55)));
    final preferences = await SharedPreferences.getInstance();
    expect(preferences.getString('color_theme'), 'ocean');
  });

  testWidgets('changes the article retention setting through the API', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    int? savedDays;
    final client = MockClient((request) async {
      if (request.url.path == '/categories' || request.url.path == '/feeds') {
        return http.Response('{"data":[],"error":null}', 200);
      }
      if (request.url.path == '/entries') {
        return http.Response(
          '{"data":{"items":[],"next_cursor":null},"error":null}',
          200,
        );
      }
      if (request.url.path == '/settings' && request.method == 'GET') {
        return http.Response(
          '{"data":{"entry_retention_days":90},"error":null}',
          200,
        );
      }
      if (request.url.path == '/settings' && request.method == 'PATCH') {
        savedDays =
            (jsonDecode(request.body)
                    as Map<String, dynamic>)['entry_retention_days']
                as int;
        return http.Response(
          '{"data":{"entry_retention_days":120},"error":null}',
          200,
        );
      }
      return http.Response(
        '{"data":null,"error":{"message":"Not found"}}',
        404,
      );
    });

    await tester.pumpWidget(
      ReadlineApp(
        api: Api(baseUrl: 'https://example.test', client: client),
        database: database,
        pushRegistration: pushRegistration,
      ),
    );
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Article retention'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Article retention'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '120');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(savedDays, 120);
    expect(find.text('120 days (read and unstarred)'), findsOneWidget);
  });

  testWidgets('shows cached articles when the API is unavailable', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await database.storeSnapshot(
      categories: const [FeedCategory(1, 'Cached category')],
      feeds: const [Feed(2, 'Cached feed', 1, 1)],
      view: 'unread',
      entries: [
        Entry(
          id: 3,
          feedId: 2,
          title: 'Cached article',
          url: 'https://example.com/cached',
          feedTitle: 'Cached feed',
          read: false,
          starred: false,
        ),
      ],
    );
    final client = MockClient(
      (_) async =>
          http.Response('{"data":null,"error":{"message":"Offline"}}', 503),
    );

    await tester.pumpWidget(
      ReadlineApp(
        api: Api(baseUrl: 'https://example.test', client: client),
        database: database,
        pushRegistration: pushRegistration,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cached article'), findsOneWidget);
    expect(find.text('Offline'), findsNothing);
  });

  testWidgets('edits a category name', (tester) async {
    SharedPreferences.setMockInitialValues({});
    String categoryName = 'Technology';
    String? updatedName;
    final client = MockClient((request) async {
      if (request.url.path == '/categories' && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 1, 'name': categoryName},
            ],
            'error': null,
          }),
          200,
        );
      }
      if (request.url.path == '/categories/1' && request.method == 'PATCH') {
        updatedName =
            (jsonDecode(request.body) as Map<String, dynamic>)['name']
                as String;
        categoryName = updatedName!;
        return http.Response(
          jsonEncode({
            'data': {'id': 1, 'name': categoryName},
            'error': null,
          }),
          200,
        );
      }
      if (request.url.path == '/feeds') {
        return http.Response('{"data":[],"error":null}', 200);
      }
      if (request.url.path == '/entries') {
        return http.Response(
          '{"data":{"items":[],"next_cursor":null},"error":null}',
          200,
        );
      }
      return http.Response(
        '{"data":null,"error":{"message":"Not found"}}',
        404,
      );
    });

    await tester.pumpWidget(
      ReadlineApp(
        api: Api(baseUrl: 'https://example.test', client: client),
        database: database,
        pushRegistration: pushRegistration,
      ),
    );
    await tester.pumpAndSettle();
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit Technology'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Development');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(updatedName, 'Development');
    expect(find.text('DEVELOPMENT'), findsOneWidget);
  });

  testWidgets('updates the star icon in entry detail', (tester) async {
    final entry = Entry(
      id: 1,
      title: 'Article',
      url: 'https://example.com/article',
      feedTitle: 'Example Feed',
      read: false,
      starred: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryDetail(
            entry: entry,
            onState: (entry, {read, starred}) async {
              if (read != null) entry.read = read;
              if (starred != null) entry.starred = starred;
            },
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.star_border), findsOneWidget);
    await tester.tap(find.byIcon(Icons.star_border));
    await tester.pump();
    expect(find.byIcon(Icons.star), findsOneWidget);
  });

  testWidgets('moves between entries with floating buttons', (tester) async {
    final entry = Entry(
      id: 1,
      title: 'Article',
      url: 'https://example.com/article',
      feedTitle: 'Example Feed',
      read: false,
      starred: false,
    );
    var previousCount = 0;
    var nextCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryDetail(
            entry: entry,
            onState: (_, {read, starred}) async {},
            onPrevious: () => previousCount += 1,
            onNext: () => nextCount += 1,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('次の記事'));
    await tester.pumpAndSettle();
    expect(nextCount, 1);
    expect(previousCount, 0);

    await tester.tap(find.byTooltip('前の記事'));
    await tester.pumpAndSettle();
    expect(previousCount, 1);
  });

  testWidgets('keeps entry navigation buttons fixed while scrolling', (
    tester,
  ) async {
    final entry = Entry(
      id: 1,
      title: 'Long article',
      url: 'https://example.com/article',
      feedTitle: 'Example Feed',
      summary: List.filled(100, 'Long description').join(' '),
      read: false,
      starred: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryDetail(
            entry: entry,
            onState: (_, {read, starred}) async {},
            onPrevious: () {},
            onNext: () {},
          ),
        ),
      ),
    );

    final nextButton = find.byTooltip('次の記事');
    final initialPosition = tester.getCenter(nextButton);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();

    expect(tester.getCenter(nextButton), initialPosition);
  });

  testWidgets('shares the selected entry URL', (tester) async {
    final entry = Entry(
      id: 1,
      title: 'Article',
      url: 'https://example.com/article',
      feedTitle: 'Example Feed',
      read: false,
      starred: false,
    );
    Entry? sharedEntry;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryDetail(
            entry: entry,
            onState: (_, {read, starred}) async {},
            onShare: (entry) async => sharedEntry = entry,
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Share article'));
    await tester.pumpAndSettle();

    expect(sharedEntry?.url, 'https://example.com/article');
  });

  testWidgets('opens the selected entry in the in-app browser', (tester) async {
    final entry = Entry(
      id: 1,
      title: 'Article',
      url: 'https://example.com/article',
      feedTitle: 'Example Feed',
      read: false,
      starred: false,
    );
    Entry? openedEntry;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryDetail(
            entry: entry,
            onState: (_, {read, starred}) async {},
            onOpenOriginal: (entry) async => openedEntry = entry,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open original'));
    await tester.pumpAndSettle();

    expect(openedEntry?.url, 'https://example.com/article');
  });

  testWidgets('copies the URL when the share plugin is unavailable', (
    tester,
  ) async {
    final entry = Entry(
      id: 1,
      title: 'Article',
      url: 'https://example.com/article',
      feedTitle: 'Example Feed',
      read: false,
      starred: false,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryDetail(
            entry: entry,
            onState: (_, {read, starred}) async {},
            onShare: (_) async => throw MissingPluginException('share'),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('Share article'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();

    expect(find.text('共有機能を利用できないため、URLをコピーしました'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
  });
}
