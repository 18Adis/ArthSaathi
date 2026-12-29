import 'package:material_ui/material_ui.dart';

import '../../core/services/money_service.dart';
import '../../core/widgets/saathi_widgets.dart';
import '../../l10n/money_tools_copy.dart';
import 'loan_math.dart';
import 'money_format.dart';

class EmiLink extends StatelessWidget {
  const EmiLink({super.key});
  @override
  Widget build(BuildContext context) {
    final copy = MoneyToolsCopy.of(context);
    return SaathiServiceRow(
      icon: Icons.calculate_outlined,
      title: copy['emi'],
      subtitle: copy['emiHint'],
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const EmiScreen()),
      ),
    );
  }
}

class EmiScreen extends StatefulWidget {
  const EmiScreen({super.key});
  @override
  State<EmiScreen> createState() => _EmiScreenState();
}

class _EmiScreenState extends State<EmiScreen> {
  final form = GlobalKey<FormState>();
  final principal = TextEditingController();
  final rate = TextEditingController();
  final months = TextEditingController();
  LoanEstimate? result;
  @override
  void dispose() {
    principal.dispose();
    rate.dispose();
    months.dispose();
    super.dispose();
  }

  void _clearResult(String _) {
    if (result != null) setState(() => result = null);
  }

  void _calculate() {
    if (!(form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(
      () => result = estimateLoan(
        parseGoalPaise(principal.text)!,
        parseAnnualRate(rate.text)!,
        parseTerm(months.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = MoneyToolsCopy.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final estimate = result;
    return Scaffold(
      appBar: AppBar(title: Text(copy['emi'])),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(copy['emiHint'], style: t.titleLarge),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: principal,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: _clearResult,
                          decoration: InputDecoration(
                            labelText: copy['principal'],
                          ),
                          validator: (value) =>
                              parseGoalPaise(value ?? '') == null
                              ? copy['loanAmountError']
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: rate,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: _clearResult,
                          decoration: InputDecoration(
                            labelText: copy['annualRate'],
                          ),
                          validator: (value) =>
                              parseAnnualRate(value ?? '') == null
                              ? copy['rateError']
                              : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: months,
                          keyboardType: TextInputType.number,
                          onChanged: _clearResult,
                          decoration: InputDecoration(
                            labelText: copy['tenure'],
                          ),
                          validator: (value) => parseTerm(value ?? '') == null
                              ? copy['tenureError']
                              : null,
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _calculate,
                          icon: const Icon(Icons.calculate_outlined),
                          label: Text(copy['calculate']),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (estimate != null) ...[
                const SizedBox(height: 16),
                Card(
                  color: c.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          copy['monthlyEmi'],
                          style: t.titleMedium?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          moneyAmount(estimate.monthlyPaise),
                          style: t.headlineLarge?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          copy['principal'],
                          style: t.bodyMedium?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        SelectableText(
                          moneyAmount(estimate.principalPaise),
                          style: t.titleMedium?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          copy['totalInterest'],
                          style: t.bodyMedium?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        SelectableText(
                          moneyAmount(estimate.interestPaise),
                          style: t.titleMedium?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        const Divider(),
                        Text(
                          copy['totalPayment'],
                          style: t.bodyMedium?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                        SelectableText(
                          moneyAmount(estimate.totalPaise),
                          style: t.titleLarge?.copyWith(
                            color: c.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              Text(
                copy['emiDisclaimer'],
                style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
