import 'package:material_ui/material_ui.dart';

import '../../core/services/money_service.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/money_tools_copy.dart';
import 'money_format.dart';

class SavingsGoalsPanel extends StatefulWidget {
  const SavingsGoalsPanel({super.key, required this.service});
  final MoneyService service;
  @override
  State<SavingsGoalsPanel> createState() => _SavingsGoalsPanelState();
}

class _SavingsGoalsPanelState extends State<SavingsGoalsPanel>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  List<SavingsGoal>? goals;
  bool loading = true, failed = false, writing = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      failed = false;
    });
    try {
      final rows = await widget.service.goals();
      if (mounted) setState(() => goals = rows);
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _edit([SavingsGoal? goal]) async {
    if (loading || writing) return;
    setState(() => writing = true);
    try {
      await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _GoalDialog(service: widget.service, goal: goal),
      );
    } finally {
      if (mounted) {
        setState(() => writing = false);
        await _load();
      }
    }
  }

  Future<void> _delete(SavingsGoal goal) async {
    if (loading || writing) return;
    final copy = MoneyToolsCopy.of(context);
    setState(() => writing = true);
    try {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(copy['deleteGoal']),
          content: Text(copy['confirmDelete']),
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
      if (mounted && confirm == true) await widget.service.deleteGoal(goal.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(copy['goalSaveError'])));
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
    super.build(context);
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final copy = MoneyToolsCopy.of(context);
    final rows = goals;
    final blocked = loading || writing || failed;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(copy['goals'], style: t.titleLarge)),
            IconButton(
              tooltip: copy['refresh'],
              onPressed: loading || writing ? null : _load,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        Text(
          copy['goalPrivacy'],
          style: t.bodySmall?.copyWith(color: c.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        if (loading) const LinearProgressIndicator(),
        if (failed) ...[
          const SizedBox(height: 8),
          Text(copy['goalError'], style: TextStyle(color: c.error)),
          OutlinedButton(
            onPressed: loading || writing ? null : _load,
            child: Text(copy['retry']),
          ),
        ],
        if (rows != null) ...[
          if (rows.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(copy['noGoals']),
              ),
            )
          else
            ...rows.map(
              (goal) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _GoalCard(
                  goal: goal,
                  onUpdate: blocked ? null : () => _edit(goal),
                  onDelete: blocked ? null : () => _delete(goal),
                ),
              ),
            ),
          const SizedBox(height: 8),
          if (rows.length >= 50)
            Text(copy['goalLimit'], style: t.bodySmall)
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: blocked ? null : () => _edit(),
                icon: const Icon(Icons.add),
                label: Text(copy['newGoal']),
              ),
            ),
        ],
      ],
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal, this.onUpdate, this.onDelete});
  final SavingsGoal goal;
  final VoidCallback? onUpdate, onDelete;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final copy = MoneyToolsCopy.of(context);
    final regular = c.primary == AppTheme.burgundy;
    final surface = regular ? AppTheme.successSurface : c.primaryContainer;
    final textColor = regular ? AppTheme.navy : c.onPrimaryContainer;
    final accent = regular ? AppTheme.success : c.primary;
    final ratio = goal.savedPaise / goal.targetPaise;
    final complete = goal.savedPaise == goal.targetPaise;
    return Card(
      color: surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.flag_outlined, color: accent, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    goal.name,
                    style: t.titleLarge?.copyWith(color: textColor),
                  ),
                ),
                IconButton(
                  tooltip: copy['deleteGoal'],
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline,
                    color: onDelete == null ? c.onSurfaceVariant : textColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${copy['target']}: ${moneyAmount(goal.targetPaise)}',
              style: t.bodyMedium?.copyWith(color: textColor),
            ),
            const SizedBox(height: 10),
            Semantics(
              label: '${(ratio * 100).floor()}%',
              child: LinearProgressIndicator(
                value: ratio,
                color: accent,
                backgroundColor: c.outline,
                borderRadius: BorderRadius.circular(8),
                minHeight: 9,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '${copy['saved']}: ${moneyAmount(goal.savedPaise)} (${(ratio * 100).floor()}%)',
              style: t.titleMedium?.copyWith(color: textColor),
            ),
            const SizedBox(height: 4),
            Text(
              complete
                  ? copy['completed']
                  : '${copy['remaining']}: ${moneyAmount(goal.targetPaise - goal.savedPaise)}',
              style: t.bodyMedium?.copyWith(color: textColor),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onUpdate,
              icon: const Icon(Icons.edit_outlined),
              label: Text(copy['update']),
              style: OutlinedButton.styleFrom(foregroundColor: textColor),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalDialog extends StatefulWidget {
  const _GoalDialog({required this.service, this.goal});
  final MoneyService service;
  final SavingsGoal? goal;
  @override
  State<_GoalDialog> createState() => _GoalDialogState();
}

class _GoalDialogState extends State<_GoalDialog> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      target = TextEditingController(),
      saved = TextEditingController();
  bool saving = false, failed = false, conflict = false;
  SavingsGoal? pending;
  int? pendingSaved;
  @override
  void initState() {
    super.initState();
    saved.text = widget.goal == null
        ? '0'
        : rupeeInput(widget.goal!.savedPaise);
    if (widget.goal != null) {
      name.text = widget.goal!.name;
      target.text = rupeeInput(widget.goal!.targetPaise);
    }
  }

  @override
  void dispose() {
    name.dispose();
    target.dispose();
    saved.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (saving || conflict || !(form.currentState?.validate() ?? false)) return;
    final value = pendingSaved ?? parseGoalPaise(saved.text, allowZero: true)!;
    final current = widget.goal;
    final candidate =
        current ??
        pending ??
        SavingsGoal(
          id: expenseUuid(),
          name: name.text.trim(),
          targetPaise: parseGoalPaise(target.text)!,
          savedPaise: value,
          version: 1,
        );
    setState(() {
      pending = candidate;
      pendingSaved = value;
      saving = true;
      failed = false;
    });
    try {
      if (current == null) {
        await widget.service.createGoal(candidate);
      } else {
        await widget.service.updateGoal(current, value);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          failed = true;
          conflict = error is MoneyRequestException && error.status == 409;
        });
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = MoneyToolsCopy.of(context);
    final c = Theme.of(context).colorScheme;
    final updating = widget.goal != null;
    final locked = pending != null;
    return PopScope(
      canPop: !saving,
      child: AlertDialog(
        title: Text(updating ? copy['update'] : copy['newGoal']),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (updating) ...[
                  Text(
                    widget.goal!.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    '${copy['target']}: ${moneyAmount(widget.goal!.targetPaise)}',
                  ),
                ] else ...[
                  TextFormField(
                    controller: name,
                    enabled: !locked,
                    maxLength: 80,
                    decoration: InputDecoration(labelText: copy['goalName']),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      return text.isEmpty || text.runes.length > 80
                          ? copy['nameError']
                          : null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: target,
                    enabled: !locked,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: copy['target']),
                    validator: (value) => parseGoalPaise(value ?? '') == null
                        ? copy['goalAmountError']
                        : null,
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: saved,
                  enabled: !locked,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: copy['saved']),
                  validator: (value) {
                    final amount = parseGoalPaise(value ?? '', allowZero: true);
                    final limit =
                        widget.goal?.targetPaise ?? parseGoalPaise(target.text);
                    return amount == null || limit == null || amount > limit
                        ? copy['saveAmountError']
                        : null;
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  copy['goalPrivacy'],
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (failed)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      conflict ? copy['goalConflict'] : copy['goalSaveError'],
                      style: TextStyle(color: c.error),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.of(context).pop(false),
            child: Text(copy['cancel']),
          ),
          FilledButton(
            onPressed: saving || conflict ? null : _save,
            child: Text(saving ? copy['saving'] : copy['save']),
          ),
        ],
      ),
    );
  }
}
