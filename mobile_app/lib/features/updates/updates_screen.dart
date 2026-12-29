import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/learning_service.dart';
import '../../core/services/updates_service.dart';
import '../../l10n/backend_text.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/plus_copy.dart';

class UpdatesScreen extends StatefulWidget {
  const UpdatesScreen({super.key, this.initialTopics});
  final List<String>? initialTopics;
  @override
  State<UpdatesScreen> createState() => _UpdatesScreenState();
}

class _UpdatesScreenState extends State<UpdatesScreen> {
  static const topics = ['banking', 'loans', 'fraud', 'schemes'];
  static const hosts = {
    'rbi.org.in',
    'www.rbi.org.in',
    'website.rbi.org.in',
    'pib.gov.in',
    'www.pib.gov.in',
  };
  static const topicCategories = {
    'banking': ['Banking', 'Savings', 'Money Management'],
    'loans': ['Loans'],
    'fraud': ['Digital Safety'],
    'schemes': ['Government Schemes'],
  };
  Set<String> selected = topics.toSet();
  List<Map<String, dynamic>> lessons = [];
  Map<String, dynamic>? data;
  bool loading = true, prefsReady = false, saving = false;
  bool feedError = false;
  final prefs = SharedPreferencesAsync();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final saved = await prefs.getStringList('updates_topics_v1');
      if (!mounted) return;
      if (saved != null) {
        final valid = saved.where(topics.contains).toSet();
        if (valid.isNotEmpty) selected = valid;
      }
    } catch (_) {
      // Usable defaults when device preferences are unavailable.
    }
    if (!mounted) return;
    final suggested = widget.initialTopics?.where(topics.contains).toSet();
    if (suggested != null && suggested.isNotEmpty) selected = suggested;
    setState(() => prefsReady = true);
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      feedError = false;
    });
    final feed = () async {
      try {
        final result = await UpdatesService.fetch();
        if (mounted) setState(() => data = result);
      } catch (_) {
        if (mounted)
          setState(() {
            data = null;
            feedError = true;
          });
      }
    }();
    final learn = () async {
      try {
        final result = await LearningService.getAllLessons();
        if (mounted) setState(() => lessons = result);
      } catch (_) {
        if (mounted) setState(() => lessons = []);
      }
    }();
    await Future.wait([feed, learn]);
    if (mounted) setState(() => loading = false);
  }

  Future<void> _toggle(String key) async {
    if (saving ||
        !prefsReady ||
        (selected.contains(key) && selected.length == 1))
      return;
    setState(() {
      saving = true;
      if (selected.contains(key)) {
        selected.remove(key);
      } else {
        selected.add(key);
      }
    });
    try {
      await prefs.setStringList('updates_topics_v1', selected.toList());
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(PlusCopy.of(context)['session'])),
        );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Map<String, dynamic>? get _tip {
    final categories = selected
        .expand((key) => topicCategories[key] ?? const <String>[])
        .toSet();
    final options = lessons
        .where((lesson) => categories.contains(lesson['category']))
        .toList();
    if (options.isEmpty) return null;
    final now = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    final date = DateTime.utc(now.year, now.month, now.day);
    return options[date.difference(DateTime.utc(2026, 1, 1)).inDays %
        options.length];
  }

  Future<void> _open(Object? value) async {
    final uri = Uri.tryParse(value?.toString() ?? '');
    try {
      if (uri == null ||
          uri.scheme != 'https' ||
          !hosts.contains(uri.host) ||
          uri.userInfo.isNotEmpty ||
          uri.port != 443 ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw StateError('Invalid source');
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).schemeWebError)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = PlusCopy.of(context);
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final items = (data?['items'] as List? ?? [])
        .where(
          (item) =>
              item is Map &&
              (item['topics'] as List? ?? []).any(selected.contains),
        )
        .cast<Map>()
        .toList();
    final tip = _tip;
    final status = data?['status'];
    return Scaffold(
      appBar: AppBar(
        title: Text(copy['updates']),
        actions: [
          IconButton(
            tooltip: copy['refresh'],
            onPressed: loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(copy['topics'], style: t.titleLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final key in topics)
                      FilterChip(
                        label: Text(copy[key]),
                        selected: selected.contains(key),
                        onSelected:
                            saving ||
                                !prefsReady ||
                                (selected.contains(key) && selected.length == 1)
                            ? null
                            : (_) => _toggle(key),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(copy['notSaved'], style: t.bodySmall),
                const SizedBox(height: 16),
                if (tip != null)
                  Card(
                    color: c.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            copy['tip'],
                            style: t.labelLarge?.copyWith(
                              color: c.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            localizedBackendText(l, tip['title']),
                            style: t.titleLarge?.copyWith(
                              color: c.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            localizedBackendText(l, tip['content']),
                            style: TextStyle(color: c.onPrimaryContainer),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            copy['tipNotice'],
                            style: t.bodySmall?.copyWith(
                              color: c.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                Text(copy['recent'], style: t.titleLarge),
                const SizedBox(height: 6),
                Text('RBI · PIB', style: t.labelLarge),
                Text(l.contentNotice, style: t.bodySmall),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      onPressed: () =>
                          _open('https://www.rbi.org.in/Scripts/rss.aspx'),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('RBI'),
                    ),
                    TextButton.icon(
                      onPressed: () => _open(
                        'https://www.pib.gov.in/ViewRss.aspx?lang=1&reg=1',
                      ),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('PIB'),
                    ),
                  ],
                ),
                if (loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: LinearProgressIndicator(),
                  )
                else ...[
                  if (feedError || status == 'unavailable')
                    Text(copy['unavailable'])
                  else if (status == 'refreshing')
                    Text(copy['refreshing'])
                  else ...[
                    if (status == 'partial') Text(copy['partial']),
                    if (items.isEmpty) Text(copy['empty']),
                    for (final item in items)
                      Card(
                        margin: const EdgeInsets.only(top: 9),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${item['source']} · ${(item['published_at'] as String? ?? '').split('T').first}',
                                style: t.labelMedium?.copyWith(
                                  color: c.primary,
                                ),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                item['title']?.toString() ?? '',
                                style: t.titleMedium,
                              ),
                              const SizedBox(height: 7),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  for (final topic
                                      in (item['topics'] as List? ?? []))
                                    Text(
                                      copy[topic.toString()],
                                      style: t.bodySmall,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                onPressed: () => _open(item['url']),
                                icon: const Icon(Icons.open_in_new),
                                label: Text(copy['source']),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
