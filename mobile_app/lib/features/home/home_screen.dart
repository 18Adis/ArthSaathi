import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/services/auth_service.dart';
import '../../core/widgets/saathi_widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/v2_strings.dart';
import '../accessibility/accessibility_screen.dart';
import '../auth/account_screen.dart';
import '../money/money_screen.dart';
import '../chat/chat_screen.dart';
import '../fraud/fraud_screen.dart';
import '../documents/document_screen.dart';
import '../../l10n/batch_copy.dart';
import '../learning/learning_screen.dart';
import '../schemes/scheme_screen.dart';
import '../updates/updates_screen.dart';
import '../../l10n/plus_copy.dart';
import '../../l10n/plan_copy.dart';
import '../../l10n/backend_text.dart';
import '../../core/services/account_data_service.dart';
import '../personalization/personalization_screen.dart';

/// Keeps the original constructor and connects the new design to existing routes.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.currentLanguage,
    required this.onLanguageChanged,
    required this.onAccessibilityChanged,
  });

  final String currentLanguage;
  final Future<void> Function(String) onLanguageChanged;
  final Future<void> Function(Map<String, bool>) onAccessibilityChanged;

  static const languages = <String, String>{
    'en-IN': 'English',
    'hi-IN': 'हिन्दी',
    'gu-IN': 'ગુજરાતી',
    'mr-IN': 'मराठी',
    'ta-IN': 'தமிழ்',
    'ml-IN': 'മലയാളം',
  };

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selected = 0;
  bool _switching = false;
  final Set<int> _visited = {0};
  Future<Map<String, dynamic>>? _personalization;

  @override
  void initState() {
    super.initState();
    _personalization = _loadPersonalization();
  }

  Future<Map<String, dynamic>> _loadPersonalization() async {
    if (AuthService.accessToken == null) return {};
    try {
      return await AccountDataService.personalization();
    } catch (_) {
      return {};
    }
  }

  Future<void> _openPersonalization() async {
    if (AuthService.accessToken == null) {
      _openAccount();
      return;
    }
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const PersonalizationScreen()));
    if (!mounted) return;

final updatedPersonalization = _loadPersonalization();

setState(() {
  _personalization = updatedPersonalization;
});
  }

  Future<void> _select(int index) async {
    if (_selected == index || _switching) return;
    // The original chat owns audio recording/playback resources. Disposing it
    // on tab exit ensures no hidden microphone session can continue.
    if (_selected == 1) {
      final s = V2Strings.of(context);
      _switching = true;
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(s['leaveChat']),
          content: Text(s['leaveWarning']),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(s['stay']),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s['leave']),
            ),
          ],
        ),
      );
      _switching = false;
      if (!mounted || leave != true) return;
    }
    setState(() {
      _selected = index;
      _visited.add(index);
      if (index == 0) _personalization = _loadPersonalization();
    });
  }

  void _open(WidgetBuilder builder) =>
      Navigator.of(context).push(MaterialPageRoute(builder: builder));

  Future<void> _changeLanguage(String language) async {
    try {
      await widget.onLanguageChanged(language);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).saveLanguageError)),
      );
    }
  }

  void _openAccount() => _open(
    (_) => AccountScreen(
      onLanguageChanged: widget.onLanguageChanged,
      onAccessibilityChanged: widget.onAccessibilityChanged,
    ),
  );

  Future<void> _openAccessibility() async {
    final prefs = SharedPreferencesAsync();
    final settings = <String, bool>{};
    try {
      for (final key in [
        'large_text',
        'high_contrast',
        'voice_responses',
        'simple_language',
      ]) {
        settings[key] = await prefs.getBool(key) ?? false;
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).chatConnectionError),
        ),
      );
      return;
    }
    if (!mounted) return;
    _open(
      (routeContext) => AccessibilityScreen(
        initialSettings: settings,
        onSave: (updated) async {
          await widget.onAccessibilityChanged(updated);
          if (routeContext.mounted) Navigator.of(routeContext).pop();
        },
      ),
    );
  }

  Widget _languagePicker(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = HomeScreen.languages[widget.currentLanguage] ?? 'English';
    return PopupMenuButton<String>(
      tooltip: l.changeLanguage,
      initialValue: widget.currentLanguage,
      onSelected: _changeLanguage,
      itemBuilder: (_) => HomeScreen.languages.entries
          .map(
            (e) => PopupMenuItem(
              value: e.key,
              child: Row(
                children: [
                  Expanded(child: Text(e.value)),
                  if (e.key == widget.currentLanguage) const Icon(Icons.check),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outline),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
            const Icon(Icons.keyboard_arrow_down, size: 17),
          ],
        ),
      ),
    );
  }

  Widget _avatar(BuildContext context, {AuthSession? session}) {
    final s = V2Strings.of(context);
    final name = session?.profile.name.trim() ?? '';
    return Tooltip(
      message: s['profile'],
      child: IconButton(
        onPressed: () => _select(4),
        icon: CircleAvatar(
          radius: 19,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
          child: name.isEmpty
              ? const Icon(Icons.person_outline, size: 23)
              : Text(name.characters.first.toUpperCase()),
        ),
      ),
    );
  }

  Widget _dashboard(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = V2Strings.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            SaathiMark(),
            SizedBox(width: 7),
            Flexible(
              child: Text(
                'Arth Saathi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 115),
            child: _languagePicker(context),
          ),
          ValueListenableBuilder<AuthSession?>(
            valueListenable: AuthService.session,
            builder: (context, session, _) =>
                _avatar(context, session: session),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        key: const PageStorageKey('saathi-home'),
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ValueListenableBuilder<AuthSession?>(
                  valueListenable: AuthService.session,
                  builder: (context, session, _) => Text(
                    s.greeting(session?.profile.name),
                    style: theme.textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 18),
                SaathiHero(
                  title: s['hero'],
                  subtitle: s['heroSubtitle'],
                  actionLabel: s['askAnything'],
                  onPressed: () => _select(1),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final largeText =
                        MediaQuery.textScalerOf(context).scale(16) > 23;
                    final width = constraints.maxWidth < 320 || largeText
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        SizedBox(
                          width: width,
                          child: SaathiActionCard(
                            icon: Icons.shield_outlined,
                            title: s['scan'],
                            subtitle: s['scanHint'],
                            onTap: () => _open((_) => const FraudScreen()),
                          ),
                        ),
                        SizedBox(
                          width: width,
                          child: SaathiActionCard(
                            icon: Icons.description_outlined,
                            title: s['document'],
                            subtitle: BatchCopy.of(context)['documentHint'],
                            onTap: () => _open((_) => const DocumentScreen()),
                          ),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 13),
                FutureBuilder<Map<String, dynamic>>(
                  future: _personalization,
                  builder: (context, snapshot) {
                    final plan = PlanCopy.of(context);
                    final lesson = snapshot.data?['lesson'] as Map?;
                    return SaathiServiceRow(
                      icon: Icons.insights_outlined,
                      title: plan['forYou'],
                      subtitle: lesson == null
                          ? plan['hint']
                          : localizedBackendText(l, lesson['title']),
                      onTap: _openPersonalization,
                    );
                  },
                ),
                const SizedBox(height: 11),
                SaathiServiceRow(
                  icon: Icons.account_balance_outlined,
                  title: s['schemes'],
                  subtitle: l.schemeSubtitle,
                  onTap: () => _open((_) => const SchemeScreen()),
                ),
                const SizedBox(height: 11),
                SaathiServiceRow(
                  icon: Icons.menu_book_outlined,
                  title: s['lesson'],
                  subtitle: l.learningExplore,
                  onTap: () => _select(3),
                ),
                const SizedBox(height: 11),
                SaathiServiceRow(
                  icon: Icons.newspaper_outlined,
                  title: PlusCopy.of(context)['updates'],
                  subtitle: PlusCopy.of(context)['updatesHint'],
                  onTap: () => _open((_) => const UpdatesScreen()),
                ),
                const SizedBox(height: 11),
                SaathiServiceRow(
                  icon: Icons.account_balance_wallet_outlined,
                  title: s['money'],
                  subtitle: s['moneyHint'],
                  onTap: () => _select(2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _profile(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = V2Strings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s['profile'])),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ValueListenableBuilder<AuthSession?>(
                valueListenable: AuthService.session,
                builder: (context, session, _) => SaathiServiceRow(
                  icon: Icons.person_outline,
                  title: session?.profile.name ?? s['guest'],
                  subtitle: session == null ? s['signInHint'] : l.authSignedIn,
                  onTap: _openAccount,
                ),
              ),
              const SizedBox(height: 18),
              SaathiServiceRow(
                icon: Icons.person_search_outlined,
                title: PlanCopy.of(context)['profile'],
                subtitle: PlanCopy.of(context)['hint'],
                onTap: _openPersonalization,
              ),
              const SizedBox(height: 18),
              Text(
                s['settings'],
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      const SaathiIconTile(icon: Icons.language),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l.changeLanguage,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 130),
                        child: _languagePicker(context),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SaathiServiceRow(
                icon: Icons.accessibility_new,
                title: l.accessTitle,
                subtitle: l.accessSubtitle,
                onTap: _openAccessibility,
              ),
              const SizedBox(height: 10),
              SaathiServiceRow(
                icon: Icons.account_circle_outlined,
                title: l.authAccount,
                subtitle: l.accountDataTitle,
                onTap: _openAccount,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Budget and learning are built only when first visited, and retain their
  // in-progress forms/lesson state while the user uses the other tabs.
  Widget _pages(BuildContext context) => IndexedStack(
    index: _selected,
    children: [
      _dashboard(context),
      _selected == 1
          ? ChatScreen(
              currentLanguage: widget.currentLanguage,
              onLanguageChanged: widget.onLanguageChanged,
              onBack: () => _select(0),
              onSignIn: _openAccount,
            )
          : const SizedBox.shrink(),
      _visited.contains(2)
          ? MoneyScreen(onSignIn: _openAccount)
          : const SizedBox.shrink(),
      _visited.contains(3) ? const LearningScreen() : const SizedBox.shrink(),
      _profile(context),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final s = V2Strings.of(context);
    final destinations = [
      (Icons.home_outlined, Icons.home, s['home']),
      (Icons.chat_bubble_outline, Icons.chat_bubble, s['ask']),
      (
        Icons.account_balance_wallet_outlined,
        Icons.account_balance_wallet,
        s['money'],
      ),
      (Icons.menu_book_outlined, Icons.menu_book, s['learn']),
      (Icons.person_outline, Icons.person, s['profile']),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 950;
    final compactLabels =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(16) > 22;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope<Object?>(
      canPop: _selected == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          top: wide,
          bottom: wide,
          child: Row(
            children: [
              if (wide)
                NavigationRail(
                  selectedIndex: _selected,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  destinations: destinations
                      .map(
                        (d) => NavigationRailDestination(
                          icon: Icon(d.$1),
                          selectedIcon: Icon(d.$2),
                          label: Text(d.$3),
                        ),
                      )
                      .toList(),
                )
              else
                const SizedBox.shrink(),
              if (wide)
                const VerticalDivider(width: 1)
              else
                const SizedBox.shrink(),
              Expanded(
                key: const ValueKey('saathi-tab-pages'),
                child: _pages(context),
              ),
            ],
          ),
        ),
        bottomNavigationBar: wide || keyboardVisible
            ? null
            : NavigationBar(
                selectedIndex: _selected,
                onDestinationSelected: _select,
                labelBehavior: compactLabels
                    ? NavigationDestinationLabelBehavior.onlyShowSelected
                    : NavigationDestinationLabelBehavior.alwaysShow,
                destinations: destinations
                    .map(
                      (d) => NavigationDestination(
                        icon: Icon(d.$1),
                        selectedIcon: Icon(d.$2),
                        label: d.$3,
                      ),
                    )
                    .toList(),
              ),
      ),
    );
  }
}
