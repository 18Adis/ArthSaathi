import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/account_data_service.dart';
import '../../core/services/auth_service.dart';
import '../../l10n/backend_text.dart';
import '../../l10n/generated/app_localizations.dart';

class AccountDataScreen extends StatefulWidget {
  final Future<void> Function(String) onLanguageChanged;
  final Future<void> Function(Map<String, bool>) onAccessibilityChanged;

  const AccountDataScreen({super.key, required this.onLanguageChanged, required this.onAccessibilityChanged});

  @override
  State<AccountDataScreen> createState() => _AccountDataScreenState();
}

class _AccountDataScreenState extends State<AccountDataScreen> {
  static const languages = {'en-IN':'English','hi-IN':'हिन्दी','gu-IN':'ગુજરાતી','mr-IN':'मराठी','ta-IN':'தமிழ்','ml-IN':'മലയാളം'};
  static const settingKeys = ['large_text', 'high_contrast', 'voice_responses', 'simple_language'];
  final _owner = AuthService.session.value?.profile.id;
  Map<String, dynamic>? _preferences;
  Map<String, dynamic>? _progress;
  List<Map<String, dynamic>> _history = [];
  bool _busy = true;
  bool _error = false;
  bool _moreHistory = false;
  AppLocalizations get l => AppLocalizations.of(context);
  bool get _active => mounted && _owner != null && AuthService.session.value?.profile.id == _owner;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (!_active) return;
    setState(() { _busy = true; _error = false; });
    try {
      final prefs = await AccountDataService.preferences();
      final progress = await AccountDataService.progress();
      final history = await AccountDataService.history();
      if (!_active) return;
      setState(() { _preferences = prefs; _progress = progress; _history = history; _moreHistory = history.length == 30; });
    } catch (_) { if (_active) setState(() => _error = true); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy || !_active) return;
    setState(() { _busy = true; _error = false; });
    try { await action(); }
    catch (_) { if (_active) setState(() => _error = true); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _saveDevice() => _run(() async {
    final prefs = SharedPreferencesAsync();
    final language = await prefs.getString('preferred_language') ?? 'en-IN';
    final values = <String, dynamic>{'preferred_language': languages.containsKey(language) ? language : 'en-IN'};
    for (final key in settingKeys) { values[key] = await prefs.getBool(key) ?? false; }
    if (!_active) return;
    final result = await AccountDataService.updatePreferences(values);
    if (!_active) return;
    setState(() => _preferences = result);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.accountSaved)));
  });

  Future<void> _restore() => _run(() async {
    final prefs = await AccountDataService.preferences();
    if (!_active) return;
    final language = prefs['preferred_language'];
    if (language is! String || !languages.containsKey(language)) throw StateError('Invalid language');
    await widget.onLanguageChanged(language);
    if (!_active) return;
    await widget.onAccessibilityChanged({for (final key in settingKeys) key: prefs[key] == true});
    if (!_active) return;
    setState(() => _preferences = prefs);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.accountApplied)));
  });

  Future<void> _changeConsent(bool enabled) => _run(() async {
    final result = await AccountDataService.updatePreferences({'save_chat_history': enabled});
    if (_active) setState(() => _preferences = result);
  });

  Future<void> _loadMore() => _run(() async {
    final next = await AccountDataService.history(offset: _history.length);
    if (_active) setState(() { _history.addAll(next); _moreHistory = next.length == 30; });
  });

  Future<void> _clearHistory() async {
    final yes = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(l.accountClearHistory),
      content: Text(l.accountClearWarning),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.accountCancel)),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l.accountDelete))],
    ));
    if (yes != true || !_active) return;
    await _run(() async {
      await AccountDataService.clearHistory();
      if (_active) setState(() { _history = []; _moreHistory = false; });
    });
  }

  Widget _section(String title, List<Widget> children) => Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [Text(title, style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 12), ...children],
  )));

  String _date(Object? value) {
    final parsed = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (parsed == null) return '';
    return '${MaterialLocalizations.of(context).formatCompactDate(parsed)} · ${TimeOfDay.fromDateTime(parsed).format(context)}';
  }

  Widget _content() {
    final prefs = _preferences;
    final progress = _progress;
    if (prefs == null || progress == null) return Column(children: [
      if (_busy) const LinearProgressIndicator(),
      if (_error) Text(l.authRequestError),
      if (!_busy) OutlinedButton(onPressed: _load, child: Text(l.commonRetry)),
    ]);
    final lessons = (progress['lessons'] as List?) ?? [];
    final completed = (progress['completed'] as num?)?.toInt() ?? 0;
    final total = (progress['total'] as num?)?.toInt() ?? 0;
    final fraction = total > 0 ? (completed / total).clamp(0.0, 1.0).toDouble() : 0.0;
    final settingLabels = {'large_text': l.accessLarge, 'high_contrast': l.accessContrast, 'voice_responses': l.accessVoice, 'simple_language': l.accessSimple};
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_busy) const LinearProgressIndicator(),
      if (_error) ...[Semantics(liveRegion: true, child: Text(l.authRequestError, style: TextStyle(color: Theme.of(context).colorScheme.error))), TextButton(onPressed: _busy ? null : _load, child: Text(l.commonRetry))],
      _section(l.accountSavedSettings, [
        Text('${l.accountSavedLanguage}: ${languages[prefs['preferred_language']] ?? prefs['preferred_language']}'),
        const SizedBox(height: 8),
        for (final key in settingKeys) ListTile(contentPadding: EdgeInsets.zero, title: Text(settingLabels[key]!), trailing: Text(prefs[key] == true ? l.accountOn : l.accountOff)),
        const SizedBox(height: 8),
        FilledButton(onPressed: _busy ? null : _saveDevice, child: Text(l.accountSaveDevice, textAlign: TextAlign.center)),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _busy ? null : _restore, child: Text(l.accountRestoreSettings, textAlign: TextAlign.center)),
      ]),
      const SizedBox(height: 12),
      _section(l.accountProgress, [
        Text('$completed / $total ${l.accountCompleted}'),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: fraction),
        const SizedBox(height: 12),
        for (final lesson in lessons) ListTile(contentPadding: EdgeInsets.zero,
          leading: Icon(lesson['completed'] == true ? Icons.check_circle_outline : Icons.radio_button_unchecked),
          title: Text(localizedBackendText(l, lesson['title'])),
          subtitle: Text('${lesson['completed'] == true ? l.accountCompleted : l.accountNotCompleted} · ${l.accountAttempts}: ${lesson['attempts']}')),
      ]),
      const SizedBox(height: 12),
      _section(l.accountHistory, [
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(l.accountSaveChats), value: prefs['save_chat_history'] == true,
          onChanged: _busy ? null : _changeConsent),
        Text(l.accountConsent),
        const Divider(height: 32),
        if (_history.isEmpty) Text(l.accountNoHistory),
        for (final session in _history) ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.chat_bubble_outline),
          title: Text(l.accountConversation), subtitle: Text(_date(session['created_at'])),
          trailing: const Icon(Icons.chevron_right),
          onTap: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SavedChatScreen(sessionId: session['id'] as String, ownerId: _owner!))),
        ),
        if (_moreHistory) TextButton(onPressed: _busy ? null : _loadMore, child: Text(l.accountLoadMore)),
        if (_history.isNotEmpty) OutlinedButton.icon(onPressed: _busy ? null : _clearHistory, icon: const Icon(Icons.delete_outline), label: Text(l.accountClearHistory, textAlign: TextAlign.center)),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(l.accountDataTitle), actions: [IconButton(tooltip: l.commonRetry, onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh))]),
    body: SafeArea(child: ValueListenableBuilder<AuthSession?>(valueListenable: AuthService.session, builder: (context, session, _) {
      if (session == null || session.profile.id != _owner) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(l.accountSessionExpired)));
      return SingleChildScrollView(padding: const EdgeInsets.all(16), child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: _content())));
    })),
  );
}

class SavedChatScreen extends StatefulWidget {
  final String sessionId;
  final String ownerId;
  const SavedChatScreen({super.key, required this.sessionId, required this.ownerId});
  @override
  State<SavedChatScreen> createState() => _SavedChatScreenState();
}

class _SavedChatScreenState extends State<SavedChatScreen> {
  final List<Map<String, dynamic>> _messages = [];
  bool _busy = false;
  bool _error = false;
  bool _more = true;
  AppLocalizations get l => AppLocalizations.of(context);
  bool get _active => mounted && AuthService.session.value?.profile.id == widget.ownerId;
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    if (_busy || !_active || !_more) return;
    setState(() { _busy = true; _error = false; });
    try {
      final data = await AccountDataService.messages(widget.sessionId, offset: _messages.length);
      if (_active) setState(() { _messages.addAll(data); _more = data.length == 100; });
    } catch (_) { if (_active) setState(() => _error = true); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(l.accountConversation)),
    body: SafeArea(child: ValueListenableBuilder<AuthSession?>(valueListenable: AuthService.session, builder: (context, auth, _) {
      if (auth == null || auth.profile.id != widget.ownerId) return Center(child: Text(l.accountSessionExpired));
      return ListView(padding: const EdgeInsets.all(16), children: [
        for (final message in _messages) Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(message['role'] == 'user' ? l.accountYou : l.accountAssistant, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8), SelectableText(message['content']?.toString() ?? ''),
        ]))),
        if (_busy) const LinearProgressIndicator(),
        if (_error) Text(l.authRequestError),
        if (_more && !_busy) TextButton(onPressed: _load, child: Text(_error ? l.commonRetry : l.accountLoadMore)),
      ]);
    })),
  );
}
