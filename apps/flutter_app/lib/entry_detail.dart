import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_toast.dart';
import 'models.dart';

class EntryDetail extends StatefulWidget {
  const EntryDetail({
    super.key,
    required this.entry,
    required this.onState,
    this.onOpenOriginal,
    this.onShare,
    this.onPrevious,
    this.onNext,
  });

  final Entry entry;
  final Future<void> Function(Entry, {bool? read, bool? starred}) onState;
  final Future<void> Function(Entry)? onOpenOriginal;
  final Future<void> Function(Entry)? onShare;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<EntryDetail> createState() => _EntryDetailState();
}

class _EntryDetailState extends State<EntryDetail> {
  Future<void> _openOriginal() async {
    if (widget.onOpenOriginal case final openOriginal?) {
      await openOriginal(widget.entry);
      return;
    }

    await launchUrl(
      Uri.parse(widget.entry.url),
      mode: LaunchMode.inAppBrowserView,
    );
  }

  Future<void> _updateState({bool? read, bool? starred}) async {
    final update = widget.onState(widget.entry, read: read, starred: starred);
    setState(() {});
    await update;
    if (mounted) setState(() {});
  }

  Future<void> _share() async {
    try {
      if (widget.onShare case final share?) {
        await share(widget.entry);
        return;
      }

      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      await SharePlus.instance.share(
        ShareParams(text: widget.entry.url, sharePositionOrigin: origin),
      );
    } on MissingPluginException {
      try {
        await Clipboard.setData(ClipboardData(text: widget.entry.url));
      } on MissingPluginException {
        // Clipboard is also platform-backed and can be unavailable in tests.
      }
      if (!mounted) return;
      showAppToast(context, '共有機能を利用できないため、URLをコピーしました');
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(32, 36, 32, 176),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.feedTitle,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                entry.title,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _openOriginal,
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open original'),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Share article',
                    onPressed: _share,
                    icon: const Icon(Icons.share_outlined),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => _updateState(starred: !entry.starred),
                    icon: Icon(entry.starred ? Icons.star : Icons.star_border),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => _updateState(read: !entry.read),
                    icon: Icon(
                      entry.read
                          ? Icons.mark_email_unread_outlined
                          : Icons.done,
                    ),
                  ),
                ],
              ),
              const Divider(height: 48),
              Text(
                _clean(entry.summary) ??
                    'No summary is available for this article.',
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(height: 1.7),
              ),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 32),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FloatingActionButton.large(
              heroTag: null,
              tooltip: '前の記事',
              onPressed: widget.onPrevious,
              child: const Icon(Icons.arrow_back),
            ),
            const SizedBox(width: 40),
            FloatingActionButton.large(
              heroTag: null,
              tooltip: '次の記事',
              onPressed: widget.onNext,
              child: const Icon(Icons.arrow_forward),
            ),
          ],
        ),
      ),
    );
  }

  String? _clean(String? value) => value
      ?.replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
