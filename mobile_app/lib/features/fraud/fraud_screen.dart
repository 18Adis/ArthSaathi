// Arth Saathi consolidated localization v1
import '../../l10n/backend_text.dart';
import '../../l10n/batch_copy.dart';
import '../../l10n/batch7_copy.dart';
import '../../core/services/upload_service.dart';
import '../documents/upload_panel.dart';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/fraud_service.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/generated/app_localizations.dart';

class FraudScreen extends StatefulWidget {
  const FraudScreen({super.key, this.initialMessage});
  final String? initialMessage;

  @override
  State<FraudScreen> createState() => _FraudScreenState();
}

class _FraudScreenState extends State<FraudScreen> {
  AppLocalizations get l => AppLocalizations.of(context);
  final controller = TextEditingController();

  Map<String, dynamic>? result;
  bool loading = false;
  bool extracted = false, truncated = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialMessage != null) {
      controller.text = String.fromCharCodes(
        widget.initialMessage!.runes.take(3000),
      );
    }
  }

  Future<void> _applyExtraction(ExtractedDocument document) async {
    final copy = BatchCopy.of(context);
    final text = document.pages.map((page) => page.text).join('\n');
    if (controller.text.trim().isNotEmpty) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(copy['review']),
          content: SingleChildScrollView(child: SelectableText(text)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(copy['extract']),
            ),
          ],
        ),
      );
      if (!mounted || replace != true) return;
    }
    setState(() {
      controller.text = text;
      result = null;
      extracted = true;
      truncated = document.truncated;
    });
  }

  Future<void> analyzeMessage() async {
    if (controller.text.trim().isEmpty ||
        controller.text.runes.length > 3000 ||
        loading)
      return;

    setState(() {
      loading = true;
      result = null;
    });

    try {
      final response = await FraudService.checkMessage(controller.text.trim());

      if (!mounted) return;
      setState(() => result = response);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.fraudError)));
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  String get riskTitle {
    switch (result?['risk_level']) {
      case 'HIGH_RISK_INDICATORS':
        return l.fraudHighRisk;
      case 'CAUTION':
        return l.fraudCaution;
      default:
        return l.fraudUnverified;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = BatchCopy.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.fraudGuard)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 70,
                color: AppTheme.burgundy,
              ),
              const SizedBox(height: 16),
              Text(
                l.fraudHeading,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(l.fraudPrivacy + '\n' + l.fraudSupportedLanguages),
              const SizedBox(height: 16),
              UploadPanel(
                purpose: 'fraud',
                disabled: loading,
                onExtracted: _applyExtraction,
              ),
              const SizedBox(height: 16),
              Text(
                copy['paste'],
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              if (extracted)
                Semantics(
                  liveRegion: true,
                  child: Text(Batch7Copy.of(context)['ocrReview']),
                ),
              if (truncated)
                Text(
                  copy['truncated'],
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              TextField(
                controller: controller,
                enabled: !loading,
                onChanged: (_) {
                  if (result != null) setState(() => result = null);
                },
                maxLines: 6,
                maxLength: 3000,
                decoration: InputDecoration(
                  hintText: l.fraudHint,
                  border: OutlineInputBorder(),
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.burgundy,
                ),
                onPressed: loading ? null : analyzeMessage,
                icon: const Icon(Icons.security),
                label: Text(loading ? l.fraudAnalyzing : l.fraudAnalyze),
              ),
              const SizedBox(height: 20),
              if (loading) const LinearProgressIndicator(),
              if (result != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          riskTitle,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.burgundy,
                          ),
                        ),
                        const Divider(),
                        Text(l.fraudIndicators),
                        if (((result!['indicators'] as List?) ?? []).isEmpty)
                          Text(l.fraudNoIndicators),
                        ...((result!['indicators'] as List?) ?? []).map(
                          (item) => ListTile(
                            leading: const Icon(Icons.warning_amber),
                            title: Text(
                              localizedBackendText(l, item['reason']),
                            ),
                          ),
                        ),
                        const Divider(),
                        Text(l.fraudActions),
                        ...((result!['recommended_actions'] as List?) ?? [])
                            .map(
                              (item) => ListTile(
                                leading: const Icon(Icons.info_outline),
                                title: Text(localizedBackendText(l, item)),
                              ),
                            ),
                        Text(localizedBackendText(l, result!['disclaimer'])),
                        const SizedBox(height: 15),
                        Text(l.fraudHelpline),
                        OutlinedButton(
                          onPressed: () => launchUrl(
                            Uri.parse('https://cybercrime.gov.in/'),
                            webOnlyWindowName: '_blank',
                          ),
                          child: Text(l.fraudPortal),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
