// Arth Saathi consolidated localization v1
import '../../l10n/generated/app_localizations.dart';

import 'package:material_ui/material_ui.dart';

class AccessibilityScreen extends StatefulWidget {
  final Map<String, bool> initialSettings;
  final Future<void> Function(Map<String, bool>) onSave;

  const AccessibilityScreen({
    super.key,
    required this.initialSettings,
    required this.onSave,
  });

  @override
  State<AccessibilityScreen> createState() => _AccessibilityScreenState();
}

class _AccessibilityScreenState extends State<AccessibilityScreen> {
  AppLocalizations get l => AppLocalizations.of(context);
  late Map<String, bool> settings;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    settings = Map.of(widget.initialSettings);
  }

  Widget settingTile(String key, String title, String subtitle, IconData icon) {
    return Card(
      child: SwitchListTile(
        secondary: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        value: settings[key] ?? false,
        onChanged: (value) {
          setState(() {
            settings[key] = value;
          });
        },
      ),
    );
  }

  Future<void> saveSettings() async {
    setState(() => saving = true);

    try {
      await widget.onSave(settings);
    } catch (_) {
      if (!mounted) return;

      setState(() => saving = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.chatConnectionError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(l.accessTitle)),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),

          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                l.accessHeading,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              Text(l.accessSubtitle),

              const SizedBox(height: 20),

              settingTile(
                'large_text',
                l.accessLarge,
                l.accessLargeHint,
                Icons.text_fields,
              ),

              settingTile(
                'high_contrast',
                l.accessContrast,
                l.accessContrastHint,
                Icons.contrast,
              ),

              settingTile(
                'voice_responses',
                l.accessVoice,
                l.accessVoiceHint,
                Icons.volume_up,
              ),

              settingTile(
                'simple_language',
                l.accessSimple,
                l.accessSimpleHint,
                Icons.translate,
              ),

              const SizedBox(height: 24),

              FilledButton(
                onPressed: saving ? null : saveSettings,
                child: Text(saving ? l.commonSaving : l.commonSave),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
