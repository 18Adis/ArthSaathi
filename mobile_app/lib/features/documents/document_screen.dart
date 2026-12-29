import 'package:material_ui/material_ui.dart';

import '../../core/services/upload_service.dart';
import '../../l10n/batch_copy.dart';
import '../../l10n/batch7_copy.dart';
import '../../l10n/generated/app_localizations.dart';
import 'upload_panel.dart';

const termTitles = <String, String>{
  'principal': 'Principal',
  'interest': 'Interest',
  'apr': 'APR',
  'emi': 'EMI',
  'tenure': 'Tenure',
  'processing_fee': 'Processing fee',
  'penalty': 'Late / penal charge',
  'prepayment': 'Prepayment',
  'collateral': 'Collateral',
  'premium': 'Insurance premium',
};

class DocumentScreen extends StatefulWidget {
  const DocumentScreen({super.key});
  @override
  State<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<DocumentScreen> {
  ExtractedDocument? document;
  final excerpt = TextEditingController();
  bool consent = false, busy = false;
  String? answer, error;
  @override
  void dispose() {
    excerpt.dispose();
    super.dispose();
  }

  Future<void> _explain() async {
    final copy = BatchCopy.of(context);
    final copy7 = Batch7Copy.of(context);
    final text = excerpt.text.trim();
    if (busy || !consent || text.length < 20 || text.length > 2500) return;
    setState(() {
      busy = true;
      answer = null;
      error = null;
    });
    try {
      final response = await UploadService.explain(
        text,
        copy.languageCode,
        consent: consent,
      );
      if (mounted) setState(() => answer = response);
    } on UploadFailure catch (failure) {
      if (mounted)
        setState(
          () => error = failure.code == 'sensitive_excerpt'
              ? copy7['sensitive']
              : copy['aiError'],
        );
    } catch (_) {
      if (mounted) setState(() => error = copy['aiError']);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _resetConsent() {
    if (consent || answer != null || error != null)
      setState(() {
        consent = false;
        answer = null;
        error = null;
      });
  }

  @override
  Widget build(BuildContext context) {
    final copy = BatchCopy.of(context);
    final copy7 = Batch7Copy.of(context);
    final l = AppLocalizations.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final extracted = document;
    return Scaffold(
      appBar: AppBar(title: Text(copy['documents'])),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(copy['documentHint'], style: t.titleLarge),
              const SizedBox(height: 14),
              UploadPanel(
                purpose: 'document',
                disabled: busy,
                onExtracted: (value) => setState(() {
                  document = value;
                  excerpt.clear();
                  consent = false;
                  answer = null;
                  error = null;
                }),
              ),
              if (extracted != null) ...[
                const SizedBox(height: 16),
                if (extracted.truncated)
                  Text(copy['truncated'], style: TextStyle(color: c.error)),
                if (extracted.warnings.isNotEmpty)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      copy7['partial'],
                      style: TextStyle(color: c.error),
                    ),
                  ),
                if (extracted.pages.any((page) => page.method == 'ocr'))
                  Text(copy7['ocrReview'], style: t.bodySmall),
                Text(copy['terms'], style: t.titleLarge),
                const SizedBox(height: 8),
                if (extracted.terms.isEmpty)
                  Text(copy['noTerms'])
                else
                  ...extracted.terms.map(
                    (term) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                termTitles[term.id] ?? term.id,
                                style: t.titleMedium,
                              ),
                              const SizedBox(height: 5),
                              Text(
                                copy[term.id == 'emi' ? 'emi_term' : term.id],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${l.pageLabel} ${term.page}',
                                style: t.labelSmall,
                              ),
                              SelectableText(term.excerpt, style: t.bodySmall),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  '${copy['pages']} (${extracted.pages.length}/${extracted.pageCount})',
                  style: t.titleLarge,
                ),
                const SizedBox(height: 8),
                ...extracted.pages.map(
                  (page) => Card(
                    child: ExpansionTile(
                      title: Text('${l.pageLabel} ${page.page}'),
                      subtitle: page.method == 'ocr'
                          ? const Text('OCR')
                          : page.method == 'unread'
                          ? Text(copy['noText'])
                          : null,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SelectableText(
                                page.text.isEmpty ? copy['noText'] : page.text,
                              ),
                              if (page.text.trim().isNotEmpty)
                                OutlinedButton.icon(
                                  onPressed: busy
                                      ? null
                                      : () {
                                          excerpt.text = String.fromCharCodes(
                                            page.text.runes.take(2500),
                                          );
                                          _resetConsent();
                                        },
                                  icon: const Icon(Icons.note_add_outlined),
                                  label: Text(copy['excerpt']),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => setState(() {
                          document = null;
                          excerpt.clear();
                          answer = null;
                          consent = false;
                          error = null;
                        }),
                  child: Text(copy['clear']),
                ),
              ],
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(copy['aiExplain'], style: t.titleLarge),
                      const SizedBox(height: 10),
                      Text(copy['excerpt'], style: t.bodyMedium),
                      const SizedBox(height: 8),
                      TextField(
                        controller: excerpt,
                        enabled: !busy,
                        maxLines: 6,
                        maxLength: 2500,
                        onChanged: (_) => _resetConsent(),
                        decoration: InputDecoration(hintText: copy['excerpt']),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: consent,
                        onChanged: busy
                            ? null
                            : (value) =>
                                  setState(() => consent = value ?? false),
                        title: Text(copy['aiConsent']),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      Text(
                        copy['aiNotice'],
                        style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: excerpt,
                        builder: (context, value, _) => FilledButton.icon(
                          onPressed:
                              !busy &&
                                  consent &&
                                  value.text.trim().length >= 20 &&
                                  value.text.trim().length <= 2500
                              ? _explain
                              : null,
                          icon: const Icon(Icons.auto_awesome_outlined),
                          label: Text(busy ? copy['busy'] : copy['aiExplain']),
                        ),
                      ),
                      if (busy)
                        const Padding(
                          padding: EdgeInsets.only(top: 10),
                          child: LinearProgressIndicator(),
                        ),
                      if (error != null)
                        Text(error!, style: TextStyle(color: c.error)),
                      if (answer != null) ...[
                        const Divider(),
                        Text(copy['aiResult'], style: t.titleMedium),
                        SelectableText(answer!),
                        Text(copy['aiNotice'], style: t.bodySmall),
                      ],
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
