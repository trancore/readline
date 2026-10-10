import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'app_preferences.dart';
import 'app_toast.dart';
import 'entry_detail.dart';
import 'local_database.dart';
import 'models.dart';
import 'push_registration.dart';

export 'models.dart';
export 'app_preferences.dart';
export 'entry_detail.dart';

void main() => runApp(const ReadlineApp());

class ReadlineApp extends StatefulWidget {
  const ReadlineApp({
    super.key,
    this.api,
    this.database,
    this.pushRegistration,
  });

  final Api? api;
  final LocalDatabase? database;
  final PushRegistration? pushRegistration;

  @override
  State<ReadlineApp> createState() => _ReadlineAppState();
}

class _ReadlineAppState extends State<ReadlineApp> {
  final preferences = AppPreferences();
  ThemeMode themeMode = ThemeMode.system;
  AppColorTheme colorTheme = AppColorTheme.forest;
  bool notificationsEnabled = true;
  late final Api api = widget.api ?? Api();
  late final LocalDatabase database = widget.database ?? LocalDatabase();
  late final PushRegistration pushRegistration =
      widget.pushRegistration ?? PushRegistrationService(api: api);

  @override
  void dispose() {
    if (widget.database == null) database.close();
    if (widget.pushRegistration == null) unawaited(pushRegistration.dispose());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final saved = await preferences.load();
    if (!mounted) return;
    setState(() {
      themeMode = saved.themeMode;
      colorTheme = saved.colorTheme;
      notificationsEnabled = saved.notificationsEnabled;
    });
    await pushRegistration.setEnabled(notificationsEnabled);
  }

  Future<void> _changeTheme(ThemeMode mode) async {
    setState(() => themeMode = mode);
    await preferences.saveThemeMode(mode);
  }

  Future<void> _changeColorTheme(AppColorTheme theme) async {
    setState(() => colorTheme = theme);
    await preferences.saveColorTheme(theme);
  }

  Future<void> _changeNotifications(bool enabled) async {
    setState(() => notificationsEnabled = enabled);
    await preferences.saveNotificationsEnabled(enabled);
    await pushRegistration.setEnabled(enabled);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Readline',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: colorTheme.seedColor,
        brightness: Brightness.light,
      ),
      scaffoldBackgroundColor: const Color(0xfff7f8f5),
      useMaterial3: true,
    ),
    darkTheme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: colorTheme.seedColor,
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    themeMode: themeMode,
    home: ReaderScreen(
      api: api,
      database: database,
      themeMode: themeMode,
      onThemeChanged: _changeTheme,
      colorTheme: colorTheme,
      onColorThemeChanged: _changeColorTheme,
      notificationsEnabled: notificationsEnabled,
      onNotificationsChanged: _changeNotifications,
    ),
  );
}

enum ReaderView { all, today, unread, starred }

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({
    super.key,
    required this.api,
    required this.database,
    required this.themeMode,
    required this.onThemeChanged,
    required this.colorTheme,
    required this.onColorThemeChanged,
    required this.notificationsEnabled,
    required this.onNotificationsChanged,
  });

  final Api api;
  final LocalDatabase database;
  final ThemeMode themeMode;
  final Future<void> Function(ThemeMode) onThemeChanged;
  final AppColorTheme colorTheme;
  final Future<void> Function(AppColorTheme) onColorThemeChanged;
  final bool notificationsEnabled;
  final Future<void> Function(bool) onNotificationsChanged;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  Api get api => widget.api;
  List<FeedCategory> categories = [];
  List<Feed> feeds = [];
  List<Entry> entries = [];
  Entry? selected;
  ReaderView view = ReaderView.unread;
  int? feedId;
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    refresh(showLoader: true);
  }

  Future<void> refresh({bool showLoader = false}) async {
    final todayRange = view == ReaderView.today ? _todayRange() : null;
    setState(() {
      loading = showLoader;
      error = null;
    });
    var hasCache = false;
    try {
      final cached = await Future.wait([
        widget.database.loadCategories(),
        widget.database.loadFeeds(),
        widget.database.loadEntries(
          view: view.name,
          feedId: feedId,
          startAt: todayRange?.$1,
          endAt: todayRange?.$2,
        ),
      ]);
      hasCache = cached.any((items) => items.isNotEmpty);
      if (hasCache && mounted) {
        _applySnapshot(
          cached[0] as List<FeedCategory>,
          cached[1] as List<Feed>,
          cached[2] as List<Entry>,
        );
        setState(() => loading = false);
      }
    } catch (_) {}

    try {
      final values = await Future.wait([
        api.request('GET', '/categories'),
        api.request('GET', '/feeds'),
        api.request(
          'GET',
          Uri(
            path: '/entries',
            queryParameters: {
              'view': view.name,
              if (feedId != null) 'feed_id': '$feedId',
              if (todayRange != null) 'start_at': todayRange.$1.toIso8601String(),
              if (todayRange != null) 'end_at': todayRange.$2.toIso8601String(),
            },
          ).toString(),
        ),
      ]);
      final freshCategories = (values[0] as List)
          .map((v) => FeedCategory.fromJson(v))
          .toList();
      final freshFeeds = (values[1] as List)
          .map((v) => Feed.fromJson(v))
          .toList();
      final freshEntries = ((values[2]['items']) as List)
          .map((v) => Entry.fromJson(v))
          .toList();
      if (!mounted) return;
      _applySnapshot(freshCategories, freshFeeds, freshEntries);
      try {
        await widget.database.storeSnapshot(
          categories: freshCategories,
          feeds: freshFeeds,
          entries: freshEntries,
          view: view.name,
          feedId: feedId,
          startAt: todayRange?.$1,
          endAt: todayRange?.$2,
        );
      } catch (_) {}
    } catch (e) {
      if (!hasCache && mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  (DateTime, DateTime) _todayRange() {
    final now = DateTime.now();
    final localStart = DateTime(now.year, now.month, now.day);
    final localEnd = DateTime(now.year, now.month, now.day + 1);
    return (localStart.toUtc(), localEnd.toUtc());
  }

  void _applySnapshot(
    List<FeedCategory> newCategories,
    List<Feed> newFeeds,
    List<Entry> newEntries,
  ) {
    setState(() {
      categories = newCategories;
      feeds = newFeeds;
      entries = newEntries;
      if (selected != null) {
        selected = entries.where((e) => e.id == selected!.id).firstOrNull;
      }
    });
  }

  Future<void> updateState(Entry entry, {bool? read, bool? starred}) async {
    final oldRead = entry.read, oldStarred = entry.starred;
    setState(() {
      if (read != null) entry.read = read;
      if (starred != null) entry.starred = starred;
    });
    try {
      await widget.database.updateEntryState(
        entry.id,
        read: read,
        starred: starred,
      );
    } catch (_) {}
    try {
      final stateBody = <String, bool>{};
      if (read != null) {
        stateBody['read'] = read;
      }
      if (starred != null) {
        stateBody['starred'] = starred;
      }
      await api.request('PATCH', '/entries/${entry.id}/state', body: stateBody);
    } catch (e) {
      setState(() {
        entry.read = oldRead;
        entry.starred = oldStarred;
      });
      try {
        await widget.database.updateEntryState(
          entry.id,
          read: oldRead,
          starred: oldStarred,
        );
      } catch (_) {}
      if (mounted) {
        showAppToast(context, '$e');
      }
    }
  }

  Future<void> markAllRead() async {
    final target = feedId == null
        ? 'すべての記事'
        : '「${feeds.where((feed) => feed.id == feedId).firstOrNull?.title ?? 'このフィード'}」の記事';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('すべて既読にしますか？'),
        content: Text('$targetを既読にします。この操作は取り消せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('すべて既読にする'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await api.request<Map<String, dynamic>>(
        'POST',
        '/entries/mark-all-read',
        body: {if (feedId != null) 'feed_id': feedId},
      );
      try {
        await widget.database.markAllEntriesRead(feedId: feedId);
      } catch (_) {}
      await refresh();
      if (mounted) {
        showAppToast(context, 'すべて既読にしました');
      }
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'すべて既読にできませんでした: $e');
      }
    }
  }

  void chooseView(ReaderView value, {int? feed}) {
    setState(() {
      view = value;
      feedId = feed;
      selected = null;
    });
    refresh(showLoader: true);
  }

  Future<void> addFeed() async {
    final controller = TextEditingController();
    var selectedCategoryId = 0;
    final result = await showDialog<({String url, int? categoryId})>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add a feed'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'RSS or Atom URL',
                    hintText: 'https://example.com/feed.xml',
                  ),
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  initialValue: selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(value: 0, child: Text('UNCATEGORY')),
                    ...categories.map(
                      (category) => DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => selectedCategoryId = value ?? 0),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, (
                url: controller.text.trim(),
                categoryId: selectedCategoryId == 0 ? null : selectedCategoryId,
              )),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    if (result == null || result.url.isEmpty) return;
    try {
      if (mounted) {
        showAppToast(context, 'Fetching feed…');
      }
      await api.request(
        'POST',
        '/feeds',
        body: {'feed_url': result.url, 'category_id': result.categoryId},
      );
      await refresh();
    } catch (e) {
      if (mounted) {
        showAppToast(context, '$e');
      }
    }
  }

  Future<void> addCategory() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Category name',
            hintText: 'Technology',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      await api.request('POST', '/categories', body: {'name': name});
      await refresh();
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'Category could not be added: $e');
      }
    }
  }

  Future<void> changeFeedCategory(Feed feed) async {
    final categoryId = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('Move ${feed.title}'),
        children: [
          ListTile(
            leading: const Icon(Icons.folder_off_outlined),
            title: const Text('UNCATEGORY'),
            trailing: feed.categoryId == null ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, 0),
          ),
          ...categories.map(
            (category) => ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: Text(category.name),
              trailing: feed.categoryId == category.id
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.pop(context, category.id),
            ),
          ),
        ],
      ),
    );
    if (categoryId == null) return;
    try {
      await api.request(
        'PATCH',
        '/feeds/${feed.id}',
        body: {'category_id': categoryId == 0 ? null : categoryId},
      );
      await refresh();
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'Feed could not be moved: $e');
      }
    }
  }

  Future<void> editCategory(FeedCategory category) async {
    final controller = TextEditingController(text: category.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit category'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 100,
          decoration: const InputDecoration(labelText: 'Category name'),
          onSubmitted: (_) => Navigator.pop(context, controller.text.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty || name == category.name) return;
    try {
      await api.request(
        'PATCH',
        '/categories/${category.id}',
        body: {'name': name},
      );
      await refresh();
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'Category could not be updated: $e');
      }
    }
  }

  Future<void> deleteFeed(Feed feed) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Feedを削除しますか？'),
        content: Text('「${feed.title}」と、その記事をすべて削除します。この操作は取り消せません。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await api.request<Map<String, dynamic>>('DELETE', '/feeds/${feed.id}');
      if (feedId == feed.id) {
        setState(() {
          feedId = null;
          view = ReaderView.unread;
          selected = null;
        });
      }
      await refresh();
      if (mounted) {
        showAppToast(context, 'Feedを削除しました');
      }
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'Feedを削除できませんでした: $e');
      }
    }
  }

  Future<void> deleteCategory(FeedCategory category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text('「${category.name}」を削除します。所属するFeedはUNCATEGORYへ移動します。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await api.request('DELETE', '/categories/${category.id}');
      await refresh();
    } catch (e) {
      if (mounted) {
        showAppToast(context, 'Category could not be deleted: $e');
      }
    }
  }

  Future<void> openSettings() async {
    await Navigator.maybePop(context);
    if (!mounted) return;
    var retentionDays = 90;
    var notificationMode = 'interval';
    var notificationIntervalHours = 6;
    var notificationTimeMinutes = 9 * 60;
    try {
      final settings = await api.request<Map<String, dynamic>>(
        'GET',
        '/settings',
      );
      retentionDays = settings['entry_retention_days'] as int;
      notificationMode = settings['notification_mode'] as String? ?? 'interval';
      notificationIntervalHours =
          settings['notification_interval_hours'] as int? ?? 6;
      notificationTimeMinutes =
          settings['notification_time_minutes'] as int? ?? 9 * 60;
    } catch (_) {}
    if (!mounted) return;
    var notificationsEnabled = widget.notificationsEnabled;
    var colorTheme = widget.colorTheme;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => SimpleDialog(
          title: const Text('Settings'),
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Text('THEME'),
            ),
            _themeOption(
              context,
              mode: ThemeMode.system,
              icon: Icons.brightness_auto_outlined,
              title: 'System',
              subtitle: '端末の設定に合わせる',
            ),
            _themeOption(
              context,
              mode: ThemeMode.light,
              icon: Icons.light_mode_outlined,
              title: 'Light',
              subtitle: 'ライトテーマを使用',
            ),
            _themeOption(
              context,
              mode: ThemeMode.dark,
              icon: Icons.dark_mode_outlined,
              title: 'Dark',
              subtitle: 'ダークテーマを使用',
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 16, 24, 8),
              child: Text('COLOR'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppColorTheme.values
                    .map(
                      (theme) => ChoiceChip(
                        avatar: CircleAvatar(backgroundColor: theme.seedColor),
                        label: Text(theme.label),
                        selected: colorTheme == theme,
                        onSelected: (_) async {
                          setDialogState(() => colorTheme = theme);
                          await widget.onColorThemeChanged(theme);
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(Icons.notifications_outlined),
              title: const Text('Notifications'),
              subtitle: const Text('新着記事の通知を受け取る'),
              value: notificationsEnabled,
              onChanged: (value) async {
                setDialogState(() => notificationsEnabled = value);
                await widget.onNotificationsChanged(value);
              },
            ),
            if (notificationsEnabled) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 8,
                ),
                child: DropdownButtonFormField<String>(
                  initialValue: notificationMode,
                  decoration: const InputDecoration(
                    labelText: '通知タイミング',
                    prefixIcon: Icon(Icons.schedule_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'interval', child: Text('一定間隔')),
                    DropdownMenuItem(value: 'daily', child: Text('毎日、指定時刻')),
                  ],
                  onChanged: (value) async {
                    if (value == null) return;
                    setDialogState(() => notificationMode = value);
                    await api.request<Map<String, dynamic>>(
                      'PATCH',
                      '/settings',
                      body: {
                        'notification_mode': value,
                        'notification_timezone_offset_minutes':
                            DateTime.now().timeZoneOffset.inMinutes,
                      },
                    );
                  },
                ),
              ),
              if (notificationMode == 'interval')
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 8,
                  ),
                  child: DropdownButtonFormField<int>(
                    initialValue: notificationIntervalHours,
                    decoration: const InputDecoration(labelText: '通知間隔'),
                    items: const [1, 3, 6, 12, 24]
                        .map(
                          (hours) => DropdownMenuItem(
                            value: hours,
                            child: Text('$hours時間ごと'),
                          ),
                        )
                        .toList(),
                    onChanged: (value) async {
                      if (value == null) return;
                      setDialogState(() => notificationIntervalHours = value);
                      await api.request<Map<String, dynamic>>(
                        'PATCH',
                        '/settings',
                        body: {'notification_interval_hours': value},
                      );
                    },
                  ),
                )
              else
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: const Text('通知時刻'),
                  subtitle: Text(
                    TimeOfDay(
                      hour: notificationTimeMinutes ~/ 60,
                      minute: notificationTimeMinutes % 60,
                    ).format(context),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final selected = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: notificationTimeMinutes ~/ 60,
                        minute: notificationTimeMinutes % 60,
                      ),
                    );
                    if (selected == null) return;
                    final minutes = selected.hour * 60 + selected.minute;
                    setDialogState(() => notificationTimeMinutes = minutes);
                    await api.request<Map<String, dynamic>>(
                      'PATCH',
                      '/settings',
                      body: {
                        'notification_time_minutes': minutes,
                        'notification_timezone_offset_minutes':
                            DateTime.now().timeZoneOffset.inMinutes,
                      },
                    );
                  },
                ),
              const Padding(
                padding: EdgeInsets.fromLTRB(24, 4, 24, 12),
                child: Text('新しい未読記事がある場合に、まとめて1件だけ通知します。'),
              ),
            ],
            const Divider(),
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Text('STORAGE'),
            ),
            ListTile(
              leading: const Icon(Icons.auto_delete_outlined),
              title: const Text('Article retention'),
              subtitle: Text('$retentionDays days (read and unstarred)'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                final days = await _editRetentionDays(context, retentionDays);
                if (days == null) return;
                try {
                  final updated = await api.request<Map<String, dynamic>>(
                    'PATCH',
                    '/settings',
                    body: {'entry_retention_days': days},
                  );
                  setDialogState(
                    () =>
                        retentionDays = updated['entry_retention_days'] as int,
                  );
                } catch (e) {
                  if (context.mounted) {
                    showAppToast(
                      context,
                      'Retention period could not be saved: $e',
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<int?> _editRetentionDays(BuildContext context, int current) async {
    var value = '$current';
    String? errorText;
    return showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Article retention'),
          content: TextFormField(
            initialValue: value,
            onChanged: (newValue) => value = newValue,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Days',
              helperText: '30–365 days',
              errorText: errorText,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final days = int.tryParse(value);
                if (days == null || days < 30 || days > 365) {
                  setDialogState(
                    () => errorText = 'Enter a value from 30 to 365',
                  );
                  return;
                }
                Navigator.pop(context, days);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeOption(
    BuildContext dialogContext, {
    required ThemeMode mode,
    required IconData icon,
    required String title,
    required String subtitle,
  }) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: widget.themeMode == mode
        ? const Icon(Icons.check, semanticLabel: 'Selected')
        : null,
    onTap: () async {
      await widget.onThemeChanged(mode);
      if (dialogContext.mounted) Navigator.pop(dialogContext);
    },
  );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    if (!wide) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_title()),
          actions: [
            if (view != ReaderView.starred &&
                entries.any((entry) => !entry.read))
              IconButton(
                tooltip: 'すべて既読にする',
                onPressed: markAllRead,
                icon: const Icon(Icons.done_all),
              ),
            IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
          ],
        ),
        drawer: Drawer(child: SafeArea(child: _sidebar())),
        floatingActionButton: FloatingActionButton(
          onPressed: addFeed,
          child: const Icon(Icons.add),
        ),
        body: _list(navigate: true),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            SizedBox(width: 240, child: _sidebar()),
            const VerticalDivider(width: 1),
            SizedBox(width: 380, child: _list()),
            const VerticalDivider(width: 1),
            Expanded(child: _detail()),
          ],
        ),
      ),
    );
  }

  String _title() => feedId == null
      ? switch (view) {
          ReaderView.all => 'All articles',
          ReaderView.today => 'Today',
          ReaderView.unread => 'Unread',
          ReaderView.starred => 'Starred',
        }
      : feeds.where((f) => f.id == feedId).firstOrNull?.title ?? 'Feed';
  Widget _sidebar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
        child: Row(
          children: [
            Icon(
              Icons.horizontal_rule_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            const Text(
              'Readline',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
            ),
            const Spacer(),
            IconButton(onPressed: addFeed, icon: const Icon(Icons.add)),
          ],
        ),
      ),
      _nav(Icons.inbox_outlined, 'All', ReaderView.all),
      _nav(Icons.today_outlined, 'Today', ReaderView.today),
      _nav(Icons.mark_email_unread_outlined, 'Unread', ReaderView.unread),
      _nav(Icons.star_border, 'Starred', ReaderView.starred),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 8, 4),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'FEEDS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Add category',
              visualDensity: VisualDensity.compact,
              onPressed: addCategory,
              icon: const Icon(Icons.create_new_folder_outlined, size: 20),
            ),
          ],
        ),
      ),
      Expanded(child: ListView(children: _categorizedFeeds())),
      ListTile(
        leading: const Icon(Icons.settings_outlined),
        title: const Text('Settings'),
        onTap: openSettings,
      ),
    ],
  );

  List<Widget> _categorizedFeeds() {
    final widgets = <Widget>[];
    for (final category in categories) {
      final categoryFeeds = feeds
          .where((feed) => feed.categoryId == category.id)
          .toList();
      widgets.add(
        _categoryAccordion(category.name, categoryFeeds, category: category),
      );
    }
    final uncategorized = feeds
        .where((feed) => feed.categoryId == null)
        .toList();
    widgets.add(_categoryAccordion('UNCATEGORY', uncategorized));
    return widgets;
  }

  Widget _categoryAccordion(
    String title,
    List<Feed> categoryFeeds, {
    FeedCategory? category,
  }) => ExpansionTile(
    key: PageStorageKey('category-${category?.id ?? 'none'}'),
    initiallyExpanded: true,
    maintainState: true,
    shape: const Border(),
    collapsedShape: const Border(),
    backgroundColor: Colors.transparent,
    collapsedBackgroundColor: Colors.transparent,
    controlAffinity: ListTileControlAffinity.leading,
    tilePadding: const EdgeInsets.only(left: 8, right: 4),
    childrenPadding: const EdgeInsets.only(left: 8),
    title: Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
    trailing: category == null
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Edit ${category.name}',
                visualDensity: VisualDensity.compact,
                onPressed: () => editCategory(category),
                icon: const Icon(Icons.edit_outlined, size: 17),
              ),
              IconButton(
                tooltip: 'Delete ${category.name}',
                visualDensity: VisualDensity.compact,
                onPressed: () => deleteCategory(category),
                icon: const Icon(Icons.delete_outline, size: 17),
              ),
            ],
          ),
    children: categoryFeeds.isEmpty
        ? [
            Padding(
              padding: const EdgeInsets.fromLTRB(48, 4, 16, 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'なし',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ]
        : categoryFeeds.map(_feedTile).toList(),
  );

  Widget _feedTile(Feed feed) => ListTile(
    dense: true,
    selected: feedId == feed.id,
    leading: _feedIcon(feed),
    title: Text(feed.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (feed.unread > 0)
          Text('${feed.unread}', style: Theme.of(context).textTheme.labelSmall),
        PopupMenuButton<String>(
          tooltip: 'Feed options',
          icon: const Icon(Icons.more_vert, size: 18),
          onSelected: (value) {
            if (value == 'category') changeFeedCategory(feed);
            if (value == 'delete') deleteFeed(feed);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'category',
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.drive_file_move_outline),
                title: Text('Change category'),
              ),
            ),
            PopupMenuItem(
              value: 'delete',
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(
                  'Delete feed',
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
    onTap: () {
      Navigator.maybePop(context);
      chooseView(ReaderView.all, feed: feed.id);
    },
  );
  Widget _feedIcon(Feed feed) {
    final fallback = Icon(
      Icons.rss_feed,
      size: 19,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    if (feed.iconUrl == null || feed.iconUrl!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: Image.network(
        feed.iconUrl!,
        width: 24,
        height: 24,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
            wasSynchronouslyLoaded || frame != null
            ? child
            : SizedBox(width: 24, height: 24, child: Center(child: fallback)),
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  Widget _nav(IconData icon, String label, ReaderView value) => ListTile(
    dense: true,
    selected: feedId == null && view == value,
    leading: Icon(icon),
    title: Text(label),
    onTap: () {
      Navigator.maybePop(context);
      chooseView(value);
    },
  );

  Entry? _adjacentEntry(Entry entry, int offset) {
    final index = entries.indexWhere((candidate) => candidate.id == entry.id);
    final targetIndex = index + offset;
    if (index == -1 || targetIndex < 0 || targetIndex >= entries.length) {
      return null;
    }
    return entries[targetIndex];
  }

  void _showMobileDetail(Entry entry, {bool replace = false}) {
    updateState(entry, read: true);
    final route = MaterialPageRoute<void>(
      builder: (_) {
        final previous = _adjacentEntry(entry, -1);
        final next = _adjacentEntry(entry, 1);
        return Scaffold(
          appBar: AppBar(),
          body: EntryDetail(
            entry: entry,
            onState: updateState,
            onPrevious: previous == null
                ? null
                : () => _showMobileDetail(previous, replace: true),
            onNext: next == null
                ? null
                : () => _showMobileDetail(next, replace: true),
          ),
        );
      },
    );
    if (replace) {
      Navigator.pushReplacement(context, route);
    } else {
      Navigator.push(context, route);
    }
  }

  void _selectAdjacent(Entry entry, int offset) {
    final target = _adjacentEntry(entry, offset);
    if (target == null) return;
    updateState(target, read: true);
    setState(() => selected = target);
  }

  Widget _list({bool navigate = false}) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 44),
              const SizedBox(height: 16),
              Text(error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: refresh,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }
    if (entries.isEmpty) {
      return const Center(child: Text('You’re all caught up.'));
    }
    return Column(
      children: [
        if (!navigate)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 15, 8, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _title(),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (view != ReaderView.starred &&
                    entries.any((entry) => !entry.read))
                  IconButton(
                    tooltip: 'すべて既読にする',
                    onPressed: markAllRead,
                    icon: const Icon(Icons.done_all),
                  ),
                IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: refresh,
            child: ListView.separated(
              itemCount: entries.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, indent: 20, endIndent: 20),
              itemBuilder: (context, index) {
                final e = entries[index];
                return ListTile(
                  selected: selected?.id == e.id,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  leading: Icon(
                    e.read ? Icons.circle_outlined : Icons.circle,
                    color: e.read
                        ? Colors.grey
                        : Theme.of(context).colorScheme.primary,
                    size: 12,
                  ),
                  title: Text(
                    e.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: e.read ? FontWeight.w400 : FontWeight.w700,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${e.feedTitle}${e.publishedAt == null ? '' : ' · ${e.publishedAt!.substring(0, 10)}'}',
                      maxLines: 1,
                    ),
                  ),
                  trailing: IconButton(
                    icon: Icon(
                      e.starred ? Icons.star : Icons.star_border,
                      color: e.starred ? Colors.amber : null,
                    ),
                    onPressed: () => updateState(e, starred: !e.starred),
                  ),
                  onTap: () {
                    if (navigate) {
                      _showMobileDetail(e);
                    } else {
                      updateState(e, read: true);
                      setState(() => selected = e);
                    }
                  },
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _detail() => selected == null
      ? const Center(child: Text('Select an article to start reading'))
      : EntryDetail(
          entry: selected!,
          onState: updateState,
          onPrevious: _adjacentEntry(selected!, -1) == null
              ? null
              : () => _selectAdjacent(selected!, -1),
          onNext: _adjacentEntry(selected!, 1) == null
              ? null
              : () => _selectAdjacent(selected!, 1),
        );
}

extension FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
