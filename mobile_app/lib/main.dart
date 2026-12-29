// Arth Saathi account data integration v1
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'core/services/auth_service.dart';
import 'features/auth/account_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/accessibility/accessibility_screen.dart';
import 'l10n/generated/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = SharedPreferencesAsync();

  final language = await prefs.getString('preferred_language');

  final completed = await prefs.getBool('accessibility_completed') ?? false;

  final settings = <String, bool>{
    'large_text': await prefs.getBool('large_text') ?? false,
    'high_contrast': await prefs.getBool('high_contrast') ?? false,
    'voice_responses': await prefs.getBool('voice_responses') ?? false,
    'simple_language': await prefs.getBool('simple_language') ?? false,
  };

  runApp(
    ArthSaathiApp(
      prefs: prefs,
      initialLanguage: language,
      initialCompleted: completed,
      initialSettings: settings,
    ),
  );
}

class ArthSaathiApp extends StatefulWidget {
  final SharedPreferencesAsync prefs;
  final String? initialLanguage;
  final bool initialCompleted;
  final Map<String, bool> initialSettings;

  const ArthSaathiApp({
    super.key,
    required this.prefs,
    required this.initialLanguage,
    required this.initialCompleted,
    required this.initialSettings,
  });

  @override
  State<ArthSaathiApp> createState() => _ArthSaathiAppState();
}

class _ArthSaathiAppState extends State<ArthSaathiApp> {
  String? language;
  late bool completed;
  late Map<String, bool> settings;

  @override
  void initState() {
    super.initState();

    language = widget.initialLanguage;
    completed = widget.initialCompleted;
    settings = Map.of(widget.initialSettings);
  }

  Future<void> saveLanguage(String selectedLanguage) async {
    await widget.prefs.setString('preferred_language', selectedLanguage);

    if (!mounted) return;

    setState(() {
      language = selectedLanguage;
    });
  }

  Future<void> saveAccessibility(Map<String, bool> newSettings) async {
    for (final item in newSettings.entries) {
      await widget.prefs.setBool(item.key, item.value);
    }

    await widget.prefs.setBool('accessibility_completed', true);

    if (!mounted) return;

    setState(() {
      settings = Map.of(newSettings);
      completed = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AuthSession?>(
      valueListenable: AuthService.session,
      builder: (context, session, _) => MaterialApp(
        // A fresh navigator prevents private pages from lingering after logout
        // or expiry, and removes login from the authenticated back stack.
        key: ValueKey(session == null),
        title: 'Arth Saathi',
        debugShowCheckedModeBanner: false,
        locale: Locale((language ?? 'en-IN').split('-').first),

        localizationsDelegates: AppLocalizations.localizationsDelegates,

        supportedLocales: AppLocalizations.supportedLocales,

        theme: settings['high_contrast'] == true
            ? AppTheme.highContrastTheme
            : AppTheme.lightTheme,

        builder: (context, child) {
          final media = MediaQuery.of(context);
          final currentScale = media.textScaler.scale(16) / 16;

          return MediaQuery(
            data: settings['large_text'] == true
                ? media.copyWith(
                    textScaler: TextScaler.linear(
                      currentScale < 1.2 ? 1.2 : currentScale,
                    ),
                  )
                : media,
            child: child!,
          );
        },

        home: session == null
            ? AccountScreen(
                startup: true,
                onLanguageChanged: saveLanguage,
                onAccessibilityChanged: saveAccessibility,
              )
            : language == null
            ? OnboardingScreen(onComplete: saveLanguage)
            : !completed
            ? AccessibilityScreen(
                initialSettings: settings,
                onSave: saveAccessibility,
              )
            : HomeScreen(
                currentLanguage: language!,
                onLanguageChanged: saveLanguage,
                onAccessibilityChanged: saveAccessibility,
              ),
      ),
    );
  }
}
