import 'package:material_ui/material_ui.dart';

import '../../core/services/money_service.dart';
import '../../l10n/money_copy.dart';
import '../../l10n/money_tools_copy.dart';
import 'money_format.dart';

class SpendingInsights extends StatelessWidget {
  const SpendingInsights({
    super.key,
    required this.snapshot,
    required this.elapsedDays,
  });
  final MoneyDashboard snapshot;
  final int elapsedDays;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final l = MoneyToolsCopy.of(context);
    final categories = MoneyCopy.of(context);
    if (snapshot.total <= 0 || elapsedDays < 1) return const SizedBox.shrink();
    final top = snapshot.categories.entries.reduce(
      (a, b) => a.value >= b.value ? a : b,
    );
    final active = snapshot.days
        .take(elapsedDays)
        .where((value) => value > 0)
        .length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.insights_outlined, color: c.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(l['spendingInsights'], style: t.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l['avgDaily'],
              style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            ),
            Text(
              moneyAmount((snapshot.total / elapsedDays).round()),
              style: t.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              l['topCategory'],
              style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            ),
            Text(
              '${categories[top.key]} - ${moneyAmount(top.value)} (${(top.value / snapshot.total * 100).round()}%)',
              style: t.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              l['activeDays'],
              style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
            ),
            Text('$active / $elapsedDays', style: t.titleMedium),
            const SizedBox(height: 10),
            Text(
              l['recordedOnly'],
              style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
