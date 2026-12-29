import 'package:material_ui/material_ui.dart';

import '../../core/services/account_data_service.dart';
import '../../core/services/auth_service.dart';
import '../../core/widgets/saathi_widgets.dart';
import '../../l10n/backend_text.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/plan_copy.dart';
import '../learning/learning_screen.dart';
import '../schemes/scheme_screen.dart';
import '../updates/updates_screen.dart';

class PersonalizationScreen extends StatefulWidget {
  const PersonalizationScreen({super.key});
  @override
  State<PersonalizationScreen> createState() => _PersonalizationScreenState();
}

class _PersonalizationScreenState extends State<PersonalizationScreen> {
  static const roles = [
    'student',
    'salaried',
    'farmer',
    'self_employed',
    'retired',
    'other',
  ];
  static const goals = [
    'basics',
    'budget',
    'saving',
    'safe_borrowing',
    'fraud_safety',
    'schemes',
  ];
  final String? _ownerToken = AuthService.accessToken;
  String? role, focus;
  Map<String, dynamic>? data;
  bool busy = true, error = false;
  bool get active =>
      mounted && AuthService.accessToken == _ownerToken && _ownerToken != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _request(
    Future<Map<String, dynamic>> Function() operation,
  ) async {
    if (!mounted) return;
    setState(() {
      busy = true;
      error = false;
    });
    try {
      final result = await operation();
      if (!active) return;
      final profile = result['profile'] as Map?;
      setState(() {
        data = result;
        role = profile?['life_stage'] as String?;
        focus = profile?['focus'] as String?;
      });
    } catch (_) {
      if (active) setState(() => error = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _load() => _request(AccountDataService.personalization);
  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (active) await _load();
  }

  Future<void> _remove() async {
    final c = PlanCopy.of(context);
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(c['reset']),
        content: Text(c['confirm']),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.accountCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(c['reset']),
          ),
        ],
      ),
    );
    if (active && confirmed == true)
      await _request(AccountDataService.clearPersonalization);
  }

  Widget _choices(
    String label,
    List<String> options,
    String? selected,
    ValueChanged<String> change,
    PlanCopy c,
  ) => InputDecorator(
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        isExpanded: true,
        value: selected,
        items: options
            .map((id) => DropdownMenuItem(value: id, child: Text(c[id])))
            .toList(),
        onChanged: busy
            ? null
            : (value) {
                if (value != null) change(value);
              },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = PlanCopy.of(context);
    final l = AppLocalizations.of(context);
    final lesson = data?['lesson'] as Map?;
    final schemes = data?['schemes'] as List? ?? [];
    final topics = (data?['topics'] as List? ?? [])
        .whereType<String>()
        .toList();
    final hasProfile = data?['profile'] != null;
    return Scaffold(
      appBar: AppBar(title: Text(c['profile'])),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(c['hint']),
              if (busy)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: LinearProgressIndicator(),
                ),
              if (error) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    c['loadError'],
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: busy ? null : _load,
                  child: Text(c['retry']),
                ),
              ],
              const SizedBox(height: 16),
              _choices(
                c['role'],
                roles,
                role,
                (v) => setState(() => role = v),
                c,
              ),
              const SizedBox(height: 12),
              _choices(
                c['focus'],
                goals,
                focus,
                (v) => setState(() => focus = v),
                c,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy || role == null || focus == null || data == null
                    ? null
                    : () => _request(
                        () => AccountDataService.savePersonalization(
                          role!,
                          focus!,
                        ),
                      ),
                child: Text(c['save']),
              ),
              if (hasProfile)
                TextButton(
                  onPressed: busy ? null : _remove,
                  child: Text(c['reset']),
                ),
              if (hasProfile) ...[
                const SizedBox(height: 24),
                Text(
                  c['forYou'],
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                if (lesson != null)
                  SaathiServiceRow(
                    icon: Icons.menu_book_outlined,
                    title: c[lesson['review'] == true ? 'review' : 'lesson'],
                    subtitle: localizedBackendText(l, lesson['title']),
                    onTap: () {
                      if (!busy)
                        _open(
                          LearningScreen(
                            initialLessonId: lesson['id'] as String,
                          ),
                        );
                    },
                  ),
                const SizedBox(height: 12),
                if (schemes.isNotEmpty)
                  SaathiServiceRow(
                    icon: Icons.account_balance_outlined,
                    title: c['explore'],
                    subtitle:
                        '${schemes.map((s) => s['name']).join('\n')}\n\n${c['disclaimer']}',
                    onTap: () {
                      if (!busy) _open(const SchemeScreen());
                    },
                  ),
                const SizedBox(height: 12),
                SaathiServiceRow(
                  icon: Icons.newspaper_outlined,
                  title: c['updates'],
                  subtitle:
                      c[(data?['profile'] as Map?)?['focus'] as String? ??
                          'basics'],
                  onTap: () {
                    if (!busy) _open(UpdatesScreen(initialTopics: topics));
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
