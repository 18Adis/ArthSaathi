// Arth Saathi consolidated localization v1
import '../../l10n/backend_text.dart';

import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';

import 'package:material_ui/material_ui.dart';

import '../../core/services/budget_service.dart';
import '../../core/theme/app_theme.dart';

class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  AppLocalizations get l => AppLocalizations.of(context);
  final _formKey = GlobalKey<FormState>();

  final _income = TextEditingController();
  final _essentials = TextEditingController();
  final _discretionary = TextEditingController();
  final _debt = TextEditingController();
  final _savings = TextEditingController();

  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _result;

  int amount(TextEditingController controller) {
    return int.tryParse(controller.text.trim()) ?? 0;
  }

  String money(num value) => NumberFormat.currency(
    locale: 'en_IN',
    symbol: '\u20B9',
    decimalDigits: 0,
  ).format(value);

  Future<void> calculate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
      _result = null;
    });

    try {
      final result = await BudgetService.calculateBudget({
        'monthly_income': amount(_income),
        'essential_expenses': amount(_essentials),
        'discretionary_expenses': amount(_discretionary),
        'debt_payments': amount(_debt),
        'savings_target': amount(_savings),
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

  Widget moneyField(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool optional = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !_loading,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          prefixText: '\u20B9 ',
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) {
          if (_result != null) {
            setState(() {
              _result = null;
            });
          }
        },
        validator: (value) {
          final text = value?.trim() ?? '';

          if (optional && text.isEmpty) return null;

          final number = int.tryParse(text);

          if (number == null || number < 0 || number > 100000000) {
            return l.budgetInvalid;
          }

          return null;
        },
      ),
    );
  }

  Widget summaryRow(String label, num value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(
            money(value),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget expenseBar(String label, num value, num total, Color color) {
    final progress = total > 0 ? (value / total).toDouble() : 0.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          summaryRow(label, value),
          LinearProgressIndicator(
            value: progress,
            minHeight: 12,
            backgroundColor: Colors.grey.shade200,
            color: color,
            borderRadius: BorderRadius.circular(8),
            semanticsLabel: label,
            semanticsValue: '${(progress * 100).toStringAsFixed(0)}%',
          ),
        ],
      ),
    );
  }

  Widget buildResult() {
    final result = _result!;
    final expenses = result['expense_breakdown'];
    final savings = result['savings'];

    final num balance = result['remaining_balance'];
    final num total = result['total_expenses'];

    final color = balance < 0 ? Colors.red.shade700 : Colors.green.shade700;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.budgetSummary,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                summaryRow(l.budgetMonthlyIncome, result['monthly_income']),

                summaryRow(l.budgetTotalExpenses, total),

                const Divider(),

                Text(balance < 0 ? l.budgetShortfall : l.budgetBalance),

                Text(
                  money(balance.abs()),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),

                Text(
                  (result['budget_status'] == 'SURPLUS'
                      ? l.budgetSurplus
                      : result['budget_status'] == 'DEFICIT'
                      ? l.budgetDeficit
                      : l.budgetBreakEven),
                  style: TextStyle(color: color),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.budgetBreakdown,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 16),

                expenseBar(
                  l.budgetEssentials,
                  expenses['essentials'],
                  total,
                  AppTheme.navy,
                ),

                expenseBar(
                  l.budgetDiscretionary,
                  expenses['discretionary'],
                  total,
                  AppTheme.burgundy,
                ),

                expenseBar(
                  l.budgetDebt,
                  expenses['debt'],
                  total,
                  Colors.orange.shade700,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.budgetGoal,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),

                summaryRow(l.budgetTarget, savings['target']),

                summaryRow(l.budgetPossible, savings['possible_savings']),

                summaryRow(l.budgetGap, savings['target_gap']),

                summaryRow(
                  l.budgetUnallocated,
                  savings['remaining_after_savings'],
                ),

                const Divider(),

                Text(
                  savings['status'] == 'ACHIEVABLE'
                      ? l.budgetFits
                      : savings['status'] == 'SHORTFALL'
                      ? l.budgetExceeds
                      : l.budgetNoTarget,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 16),

        Text(localizedBackendText(l, result['disclaimer'])),
      ],
    );
  }

  @override
  void dispose() {
    _income.dispose();
    _essentials.dispose();
    _discretionary.dispose();
    _debt.dispose();
    _savings.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(l.budgetPlanner)),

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
                          Icons.account_balance_wallet_outlined,
                          color: Colors.white,
                          size: 38,
                        ),

                        SizedBox(height: 12),

                        Text(
                          l.budgetHero,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        SizedBox(height: 8),

                        Text(
                          l.budgetSubtitle,
                          style: TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        moneyField(
                          l.budgetIncome,
                          _income,
                          Icons.payments_outlined,
                        ),

                        moneyField(
                          l.budgetEssentials,
                          _essentials,
                          Icons.home_outlined,
                        ),

                        moneyField(
                          l.budgetDiscretionary,
                          _discretionary,
                          Icons.shopping_bag_outlined,
                        ),

                        moneyField(
                          l.budgetDebtInput,
                          _debt,
                          Icons.credit_card_outlined,
                        ),

                        moneyField(
                          l.budgetGoalInput,
                          _savings,
                          Icons.savings_outlined,
                          optional: true,
                        ),

                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.burgundy,
                            ),

                            onPressed: _loading ? null : calculate,

                            icon: const Icon(Icons.calculate_outlined),

                            label: Text(
                              _loading
                                  ? l.budgetCalculating
                                  : l.budgetCalculate,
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

                  if (_result != null) buildResult(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
