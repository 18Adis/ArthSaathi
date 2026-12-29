// Arth Saathi consolidated localization v1
import '../../l10n/generated/app_localizations.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final Future<void> Function(String) onComplete;

  const OnboardingScreen({super.key, required this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  AppLocalizations get l => AppLocalizations.of(context);
  bool showLanguages = false;
  bool saving = false;
  String selectedLanguage = 'en-IN';

  final languages = {
    'en-IN': 'English',
    'hi-IN': 'हिन्दी - Hindi',
    'gu-IN': 'ગુજરાતી - Gujarati',
    'mr-IN': 'मराठी - Marathi',
    'ta-IN': 'தமிழ் - Tamil',
    'ml-IN': 'മലയാളം - Malayalam',
  };

  Future<void> completeOnboarding() async {
    setState(() => saving = true);

    try {
      await widget.onComplete(selectedLanguage);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.chatConnectionError)));

      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 450),
            child: ListView(
              padding: const EdgeInsets.all(28),
              children: [
                const SizedBox(height: 30),

                const Icon(
                  Icons.currency_rupee,
                  size: 100,
                  color: AppTheme.burgundy,
                ),

                const SizedBox(height: 24),

                Text(
                  showLanguages ? l.onboardLanguage : l.onboardWelcome,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),

                const SizedBox(height: 16),

                if (!showLanguages) ...[
                  Text(
                    l.onboardSubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17),
                  ),

                  const SizedBox(height: 30),

                  FilledButton(
                    onPressed: () {
                      setState(() => showLanguages = true);
                    },
                    child: Text(l.onboardStart),
                  ),
                ] else ...[
                  ...languages.entries.map(
                    (language) => Card(
                      child: ListTile(
                        title: Text(language.value),
                        selected: selectedLanguage == language.key,
                        trailing: selectedLanguage == language.key
                            ? const Icon(
                                Icons.check_circle,
                                color: AppTheme.burgundy,
                              )
                            : const Icon(Icons.circle_outlined),
                        onTap: () {
                          setState(() {
                            selectedLanguage = language.key;
                          });
                        },
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  FilledButton(
                    onPressed: saving ? null : completeOnboarding,
                    child: Text(saving ? l.commonSaving : l.onboardContinue),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
