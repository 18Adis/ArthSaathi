// Arth Saathi consolidated localization v1
import '../../l10n/backend_text.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../l10n/plus_copy.dart';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/services/scheme_service.dart';
import '../../core/theme/app_theme.dart';

class SchemeScreen extends StatefulWidget {
  const SchemeScreen({super.key});

  @override
  State<SchemeScreen> createState() => _SchemeScreenState();
}

class _SchemeScreenState extends State<SchemeScreen> {
  AppLocalizations get l => AppLocalizations.of(context);
  final _formKey = GlobalKey<FormState>();
  final _ageController = TextEditingController();

  final Map<String, String> _answers = {};

  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _result;
  String _filter = 'all';

  bool? answer(String key) {
    final value = _answers[key];

    if (value == 'yes') return true;
    if (value == 'no') return false;
    return null;
  }

  Future<void> findSchemes() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
      _filter = 'all';
    });

    try {
      final result = await SchemeService.matchSchemes({
        'age': int.tryParse(_ageController.text.trim()),
        'landholding_farmer_family': answer('landholding_farmer_family'),
        'bank_account': answer('bank_account'),
        'bpl': answer('bpl'),
        'indian_citizen': answer('indian_citizen'),
        'any_bank_account': answer('any_bank_account'),
        'unorganised_worker': answer('unorganised_worker'),
        'income_at_most_15000': answer('income_at_most_15000'),
        'covered_epfo_esic_nps': answer('covered_epfo_esic_nps'),
        'pays_income_tax': answer('pays_income_tax'),
      });

      if (!mounted) return;

      setState(() {
        _result = result;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error = l.chatConnectionError;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Widget question(String key, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<String>(
        initialValue: _answers[key] ?? 'unknown',
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: [
          DropdownMenuItem(value: 'unknown', child: Text(l.schemeUnknown)),
          DropdownMenuItem(value: 'yes', child: Text(l.schemeYes)),
          DropdownMenuItem(value: 'no', child: Text(l.schemeNo)),
        ],
        onChanged: _loading
            ? null
            : (value) {
                setState(() {
                  _answers[key] = value ?? 'unknown';
                  _result = null;
                });
              },
      ),
    );
  }

  Future<void> openWebsite(String url) async {
    try {
      final uri = Uri.parse(url);

      if (uri.scheme != 'https' ||
          uri.userInfo.isNotEmpty ||
          uri.port != 443 ||
          !const {
            'pmkisan.gov.in',
            'www.pmkisan.gov.in',
            'financialservices.gov.in',
            'www.financialservices.gov.in',
            'nsap.nic.in',
            'pmjdy.gov.in',
            'www.pmjdy.gov.in',
            'maandhan.in',
            'www.maandhan.in',
          }.contains(uri.host) ||
          !await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        throw Exception('Unable to open website');
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.schemeWebError)));
    }
  }

  Widget schemeCard(Map<String, dynamic> scheme) {
    final status = scheme['match_status'];

    String label;
    Color color;
    IconData icon;

    if (status == 'MATCHES_BASIC_CRITERIA') {
      label = l.schemeMatch;
      color = Colors.green.shade700;
      icon = Icons.check_circle_outline;
    } else if (status == 'NEEDS_INFORMATION') {
      label = l.schemeMissing;
      color = Colors.orange.shade800;
      icon = Icons.help_outline;
    } else {
      label = l.schemeNoMatch;
      color = Colors.red.shade700;
      icon = Icons.info_outline;
    }

    final checks = scheme['checks'] as List? ?? [];

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              scheme['name'] ?? '',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(localizedBackendText(l, scheme['category'])),
            const SizedBox(height: 12),
            Text(localizedBackendText(l, scheme['description'])),
            const SizedBox(height: 12),
            Text(
              l.schemeBenefits,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(localizedBackendText(l, scheme['benefits'])),
            if (scheme['premium'] != null) ...[
              const SizedBox(height: 8),
              Text(
                '${l.schemePremium}: ${localizedBackendText(l, scheme['premium'])}',
              ),
            ],
            const Divider(height: 30),
            Text(l.schemeChecks, style: TextStyle(fontWeight: FontWeight.bold)),
            ...checks.map<Widget>((check) {
              final checkStatus = check['status'];

              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  checkStatus == 'PASSED'
                      ? Icons.check_circle_outline
                      : checkStatus == 'FAILED'
                      ? Icons.cancel_outlined
                      : Icons.help_outline,
                ),
                title: Text(localizedBackendText(l, check['criterion'])),
                subtitle: Text(
                  checkStatus == 'PASSED'
                      ? l.schemePassed
                      : checkStatus == 'FAILED'
                      ? l.schemeFailed
                      : l.schemeUnknownCheck,
                ),
              );
            }),
            const SizedBox(height: 8),
            Text(localizedBackendText(l, scheme['notes'])),
            const SizedBox(height: 12),
            Text(localizedBackendText(l, scheme['application'])),
            if (scheme['reviewed_on'] != null) ...[
              const SizedBox(height: 7),
              Text(
                '${PlusCopy.of(context)['review']}: ${scheme['reviewed_on']}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                openWebsite(scheme['official_url']);
              },
              icon: const Icon(Icons.open_in_new),
              label: Text(l.schemeWebsite),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = PlusCopy.of(context);
    final all = _result?['schemes'] as List? ?? [];
    final schemes = _filter == 'all'
        ? all
        : all.where((item) => item['match_status'] == _filter).toList();

    return Scaffold(
      appBar: AppBar(title: Text(l.governmentSchemes)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppTheme.navy,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.account_balance_outlined,
                          color: Colors.white,
                          size: 36,
                        ),
                        SizedBox(height: 12),
                        Text(
                          l.schemeHero,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          l.schemeSubtitle,
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l.schemeProfile,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    copy['privacy'],
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 10),
                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _ageController,
                          enabled: !_loading,
                          onChanged: (_) {
                            if (_result != null) setState(() => _result = null);
                          },
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l.schemeAge,
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) return null;

                            final age = int.tryParse(text);

                            if (age == null || age < 0 || age > 120) {
                              return l.schemeAgeError;
                            }

                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        question('landholding_farmer_family', l.schemeLand),
                        question('bank_account', l.schemeBank),
                        question('any_bank_account', copy['bankAny']),
                        question('bpl', l.schemeBpl),
                        question('indian_citizen', l.schemeCitizen),
                        Card(
                          child: ExpansionTile(
                            leading: const Icon(Icons.person_search_outlined),
                            title: Text(copy['extra']),
                            childrenPadding: const EdgeInsets.all(12),
                            children: [
                              question('unorganised_worker', copy['work']),
                              question('income_at_most_15000', copy['income']),
                              question(
                                'covered_epfo_esic_nps',
                                copy['covered'],
                              ),
                              question('pays_income_tax', copy['tax']),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.burgundy,
                            ),
                            onPressed: _loading ? null : findSchemes,
                            icon: const Icon(Icons.search),
                            label: Text(
                              _loading ? l.schemeSearching : l.schemeFind,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        _error!,
                        style: TextStyle(color: Colors.red.shade700),
                      ),
                    ),
                  if (_result != null) ...[
                    const SizedBox(height: 24),
                    Text(
                      '${_result!['basic_matches']} ${l.schemeCount}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final (key, label, count) in [
                          ('all', copy['all'], all.length),
                          (
                            'MATCHES_BASIC_CRITERIA',
                            copy['matched'],
                            _result!['basic_matches'] ?? 0,
                          ),
                          (
                            'NEEDS_INFORMATION',
                            copy['unknown'],
                            _result!['needs_information'] ?? 0,
                          ),
                          (
                            'DOES_NOT_MATCH_BASIC_CRITERIA',
                            copy['noMatch'],
                            _result!['not_matches'] ?? 0,
                          ),
                        ])
                          ChoiceChip(
                            label: Text('$label ($count)'),
                            selected: _filter == key,
                            onSelected: (_) => setState(() => _filter = key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(localizedBackendText(l, _result!['disclaimer'])),
                    Text(l.contentNotice),
                    const SizedBox(height: 16),
                    ...schemes.map<Widget>(
                      (scheme) => schemeCard(Map<String, dynamic>.from(scheme)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
