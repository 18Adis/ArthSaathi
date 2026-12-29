import 'package:material_ui/material_ui.dart';

import 'money_format.dart';
import 'emi_screen.dart';
import 'savings_goals_panel.dart';
import 'spending_insights.dart';

import '../../core/services/auth_service.dart';
import '../../core/services/money_service.dart';
import '../../core/widgets/saathi_widgets.dart';
import '../../l10n/money_copy.dart';
import '../budget/budget_screen.dart';

IconData expenseIcon(String category) => switch (category) {
  'food' => Icons.shopping_cart_outlined,
  'transport' => Icons.directions_bus_outlined,
  'housing' => Icons.home_outlined,
  'shopping' => Icons.shopping_bag_outlined,
  'health' => Icons.health_and_safety_outlined,
  'education' => Icons.school_outlined,
  _ => Icons.receipt_long_outlined,
};

class MoneyScreen extends StatelessWidget {
  const MoneyScreen({super.key, required this.onSignIn});
  final VoidCallback onSignIn;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<AuthSession?>(
    valueListenable: AuthService.session,
    builder: (context, session, _) {
      final copy = MoneyCopy.of(context);
      if (session != null) {
        return _PrivateMoneyScreen(
          key: ObjectKey(session),
          service: MoneyService(session.accessToken),
        );
      }
      return Scaffold(
        appBar: AppBar(title: Text(copy['title'])),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SaathiIconTile(
                          icon: Icons.account_balance_wallet_outlined,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          copy['guest'],
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 12),
                        Text(copy['privacy']),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: onSignIn,
                          child: Text(copy['signIn']),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const _BudgetLink(),
                const SizedBox(height: 10),
                const EmiLink(),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _BudgetLink extends StatelessWidget {
  const _BudgetLink();
  @override
  Widget build(BuildContext context) => SaathiServiceRow(
    icon: Icons.account_balance_wallet_outlined,
    title: MoneyCopy.of(context)['budget'],
    subtitle: '',
    onTap: () =>
        Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const BudgetScreen())),
  );
}

class _PrivateMoneyScreen extends StatefulWidget {
  const _PrivateMoneyScreen({super.key, required this.service});
  final MoneyService service;
  @override
  State<_PrivateMoneyScreen> createState() => _PrivateMoneyScreenState();
}

class _PrivateMoneyScreenState extends State<_PrivateMoneyScreen> {
  DateTime month = DateTime(indiaToday().year, indiaToday().month);
  MoneyDashboard? data;
  bool loading = true, failed = false, writing = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({int offset = 0, bool append = false}) async {
    final generation = ++_generation;
    setState(() {
      loading = true;
      failed = false;
      if (!append) data = null;
    });
    try {
      final result = await widget.service.dashboard(month, offset: offset);
      if (!mounted || generation != _generation) return;
      if (append && data != null) {
        final merged = <String, ExpenseEntry>{
          for (final entry in data!.expenses) entry.id: entry,
          for (final entry in result.expenses) entry.id: entry,
        };
        result.expenses
          ..clear()
          ..addAll(merged.values);
      }
      setState(() {
        data = result;
        loading = false;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() {
          loading = false;
          failed = true;
        });
      }
    }
  }

  void _shift(int delta) {
    if (loading || writing) return;
    setState(() => month = DateTime(month.year, month.month + delta));
    _load();
  }

  Future<void> _add() async {
    if (writing || loading) return;
    setState(() => writing = true);
    DateTime? added;
    try {
      added = await showDialog<DateTime>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ExpenseDialog(service: widget.service, month: month),
      );
    } finally {
      if (mounted) setState(() => writing = false);
    }
    if (!mounted) return;
    // Even a cancelled uncertain request may have been accepted by the server.
    if (added != null) {
      setState(() => month = DateTime(added!.year, added.month));
    }
    await _load();
  }

  Future<void> _delete(ExpenseEntry entry) async {
    if (writing || loading) return;
    final copy = MoneyCopy.of(context);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(copy['delete']),
        content: Text(copy['deleteConfirm']),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(copy['cancel']),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(copy['delete']),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    setState(() => writing = true);
    try {
      await widget.service.remove(entry.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(copy['deleteError'])));
      }
    } finally {
      if (mounted) {
        setState(() => writing = false);
        await _load();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = MoneyCopy.of(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final now = indiaToday();
    final canNext = month.isBefore(DateTime(now.year, now.month));
    final snapshot = data;
    final isBusy = loading || writing;
    return Scaffold(
      appBar: AppBar(
        title: Text(copy['title']),
        actions: [
          IconButton(
            tooltip: copy['refresh'],
            onPressed: isBusy ? null : () => _load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: copy['previous'],
                    onPressed: !isBusy && month.isAfter(DateTime(2000, 1))
                        ? () => _shift(-1)
                        : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      MaterialLocalizations.of(context).formatMonthYear(month),
                      textAlign: TextAlign.center,
                      style: t.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: copy['next'],
                    onPressed: canNext && !isBusy ? () => _shift(1) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (loading) const LinearProgressIndicator(),
              if (failed) ...[
                const SizedBox(height: 8),
                Text(copy['error'], style: TextStyle(color: c.error)),
                OutlinedButton.icon(
                  onPressed: isBusy ? null : () => _load(),
                  icon: const Icon(Icons.refresh),
                  label: Text(copy['refresh']),
                ),
              ],
              if (snapshot != null) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(copy['spent'], style: t.titleMedium),
                        Semantics(
                          header: true,
                          child: Text(
                            moneyAmount(snapshot.total),
                            style: t.headlineLarge?.copyWith(
                              color: c.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${copy['prior']}: ${moneyAmount(snapshot.previousTotal)}',
                          style: t.bodySmall?.copyWith(
                            color: c.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Text(copy['trend'], style: t.labelLarge),
                        const SizedBox(height: 10),
                        if (snapshot.total == 0)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(child: Text(copy['noSpend'])),
                          )
                        else
                          _SpendingChart(
                            days: canNext
                                ? snapshot.days
                                : snapshot.days.take(now.day).toList(),
                            total: snapshot.total,
                            label: copy['trend'],
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: isBusy ? null : _add,
                  icon: const Icon(Icons.add),
                  label: Text(copy['add']),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    copy['privacy'],
                    style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
                  ),
                ),
                const SizedBox(height: 8),
                Text(copy['categories'], style: t.titleLarge),
                const SizedBox(height: 8),
                if (snapshot.categories.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(copy['empty']),
                    ),
                  )
                else
                  ...snapshot.categories.entries.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(13),
                          child: Row(
                            children: [
                              SaathiIconTile(icon: expenseIcon(item.key)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(copy[item.key], style: t.titleMedium),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${moneyAmount(item.value)}  •  ${(item.value / snapshot.total * 100).round()}%',
                                      style: t.bodyMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    LinearProgressIndicator(
                                      value: item.value / snapshot.total,
                                      borderRadius: BorderRadius.circular(6),
                                      minHeight: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                SpendingInsights(
                  snapshot: snapshot,
                  elapsedDays: canNext ? snapshot.days.length : now.day,
                ),
              ],
              const SizedBox(height: 18),
              SavingsGoalsPanel(
                key: const ValueKey('savings-goals'),
                service: widget.service,
              ),
              const SizedBox(height: 16),
              const _BudgetLink(),
              const SizedBox(height: 10),
              const EmiLink(),
              const SizedBox(height: 18),
              if (snapshot != null) ...[
                Text(copy['recent'], style: t.titleLarge),
                const SizedBox(height: 8),
                if (snapshot.expenses.isEmpty)
                  Text(copy['empty'])
                else
                  ...snapshot.expenses.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              SaathiIconTile(icon: expenseIcon(entry.category)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      copy[entry.category],
                                      style: t.titleMedium,
                                    ),
                                    Text(
                                      MaterialLocalizations.of(context)
                                          .formatShortDate(entry.spentOn),
                                      style: t.bodySmall,
                                    ),
                                    if (entry.note.isNotEmpty)
                                      Text(entry.note, style: t.bodySmall),
                                    Text(
                                      moneyAmount(entry.amountPaise),
                                      style: t.titleMedium,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: isBusy ? null : () => _delete(entry),
                                tooltip: copy['delete'],
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (snapshot.offset + snapshot.limit < snapshot.count)
                  OutlinedButton(
                    onPressed: isBusy
                        ? null
                        : () => _load(
                            offset: snapshot.offset + snapshot.limit,
                            append: true,
                          ),
                    child: Text(copy['more']),
                  ),
              ],
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cumulative daily totals are calculated from persisted expenses, not demo data.
class _SpendingChart extends StatelessWidget {
  const _SpendingChart({
    required this.days,
    required this.total,
    required this.label,
  });
  final List<int> days;
  final int total;
  final String label;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final values = <int>[0];
    for (final day in days) {
      values.add(values.last + day);
    }
    return Semantics(
      label: '$label: ${moneyAmount(total)}',
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Text(moneyAmount(total), style: t.labelMedium),
          ),
          SizedBox(
            height: 155,
            width: double.infinity,
            child: CustomPaint(
              painter: _TrendPainter(values, c.primary, c.outline),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('1'),
              Text('${(days.length / 2).round()}'),
              Text('${days.length}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(this.values, this.color, this.grid);
  final List<int> values;
  final Color color, grid;
  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2 || values.last <= 0 || size.isEmpty) return;
    final h = size.height - 8;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final y = 4 + h * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    final line = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = 4 + h * (1 - values[i] / values.last);
      if (i == 0) {
        line.moveTo(x, y);
      } else {
        line.lineTo(x, y);
      }
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height - 4)
      ..lineTo(0, size.height - 4)
      ..close();
    canvas.drawPath(fill, Paint()..color = color.withAlpha(35));
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(Offset(size.width - 1, 4), 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.color != color ||
      oldDelegate.grid != grid;
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({required this.service, required this.month});
  final MoneyService service;
  final DateTime month;
  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  final form = GlobalKey<FormState>();
  final amount = TextEditingController(), note = TextEditingController();
  String category = 'food';
  late DateTime date;
  ExpenseEntry? pending;
  bool saving = false, failed = false;
  @override
  void initState() {
    super.initState();
    final today = indiaToday();
    date = monthKey(widget.month) == monthKey(today) ? today : widget.month;
  }

  @override
  void dispose() {
    amount.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (saving || !(form.currentState?.validate() ?? false)) return;
    final entry =
        pending ??
        ExpenseEntry(
          id: expenseUuid(),
          amountPaise: parseExpensePaise(amount.text)!,
          category: category,
          spentOn: date,
          note: note.text.trim(),
        );
    setState(() {
      pending = entry;
      saving = true;
      failed = false;
    });
    try {
      await widget.service.create(entry);
      if (mounted) Navigator.of(context).pop(entry.spentOn);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = MoneyCopy.of(context);
    final c = Theme.of(context).colorScheme;
    final locked = pending != null;
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        title: Text(copy['add']),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amount,
                  enabled: !locked,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: copy['amount']),
                  validator: (value) => parseExpensePaise(value ?? '') == null
                      ? copy['invalid']
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: copy['category']),
                  items: MoneyCopy.categories
                      .map(
                        (key) => DropdownMenuItem(
                          value: key,
                          child: Text(
                            copy[key],
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: locked
                      ? null
                      : (value) {
                          if (value != null) setState(() => category = value);
                        },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: locked
                      ? null
                      : () async {
                          final selected = await showDatePicker(
                            context: context,
                            initialDate: date,
                            firstDate: DateTime(2000),
                            lastDate: indiaToday(),
                          );
                          if (mounted && selected != null) {
                            setState(() => date = selected);
                          }
                        },
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    '${copy['date']}: ${MaterialLocalizations.of(context).formatShortDate(date)}',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: note,
                  enabled: !locked,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: copy['note']),
                ),
                if (failed)
                  Text(copy['retrySave'], style: TextStyle(color: c.error)),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.of(context).pop(),
            child: Text(copy['cancel']),
          ),
          FilledButton(
            onPressed: saving ? null : _submit,
            child: Text(saving ? copy['saving'] : copy['save']),
          ),
        ],
      ),
    );
  }
}
