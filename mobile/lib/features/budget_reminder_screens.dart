import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

class BudgetsScreen extends ConsumerStatefulWidget {
  const BudgetsScreen({super.key});
  @override
  ConsumerState<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends ConsumerState<BudgetsScreen> {
  String _month = currentMonth();

  Future<void> _addBudget() async {
    final categories = ref.read(categoriesProvider).value ?? <Category>[];
    int? categoryId = categories.isNotEmpty ? categories.first.id : null;
    final limit = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Budget set korun'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<int>(
            value: categoryId,
            items: categories.map((cat) => DropdownMenuItem(
                value: cat.id, child: Text(cat.name))).toList(),
            onChanged: (v) => categoryId = v,
            decoration: const InputDecoration(labelText: 'Category'),
          ),
          TextField(controller: limit,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Monthly limit (taka)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Na')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true || categoryId == null) return;
    try {
      await ref.read(apiProvider).dio.post('/budgets', data: {
        'category_id': categoryId,
        'monthly_limit_paisa': takaToPaisa(limit.text),
      });
      ref.invalidate(budgetsProvider);
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final budgets = ref.watch(budgetsProvider(_month));
    return Scaffold(
      appBar: AppBar(title: Text(s.budgets)),
      floatingActionButton: FloatingActionButton(
          onPressed: _addBudget, child: const Icon(Icons.add)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
        budgets.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Data asche na. $e'),
          data: (list) => list.isEmpty
              ? const Text('Budget set kora nai. + chap diye category onujayi limit din.')
              : Column(children: list.map((b) {
                  final percent = (b['percent_used'] as num).toDouble();
                  return Card(child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      UsageBar(
                        label: b['category_name'] as String? ?? 'Category',
                        percent: percent,
                        rightText: '${taka(b['spent_paisa'] as int)} / ${taka(b['monthly_limit_paisa'] as int)}',
                      ),
                      if (b['warning'] == 'near')
                        const Text('⚠ Budget er 80% par hoye geche!',
                            style: TextStyle(color: Colors.orange)),
                      if (b['warning'] == 'over')
                        const Text('⚠ Budget par hoye geche!',
                            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () async {
                            await ref.read(apiProvider).dio
                                .delete('/budgets/${b['id']}');
                            ref.invalidate(budgetsProvider);
                          },
                          child: const Text('Remove')),
                      ),
                    ]),
                  ));
                }).toList()),
        ),
      ]),
    );
  }
}

class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  Future<void> _addReminder(BuildContext context, WidgetRef ref) async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final dueDay = TextEditingController(text: '5');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Reminder add korun'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title,
              decoration: const InputDecoration(labelText: 'Ki (Basa bhara / Bill / EMI / DPS)')),
          TextField(controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (taka, optional)')),
          TextField(controller: dueDay, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Proti month er kon tarikh (1-31)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Na')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).dio.post('/reminders', data: {
        'title': title.text.trim(),
        'amount_paisa': amount.text.trim().isEmpty ? null : takaToPaisa(amount.text),
        'due_day': int.tryParse(dueDay.text) ?? 5,
        'remind_days_before': 2,
      });
      ref.invalidate(remindersProvider);
    } catch (e) {
      if (context.mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final reminders = ref.watch(remindersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.reminders)),
      floatingActionButton: FloatingActionButton(
          onPressed: () => _addReminder(context, ref), child: const Icon(Icons.add)),
      body: reminders.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Data asche na. $e')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('Reminder nai. Bhara/bill/EMI r due date add korun.'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final r = list[i];
                  final days = r['days_left'] as int;
                  return Card(child: ListTile(
                    leading: Icon(Icons.alarm,
                        color: days <= 2 ? Colors.red : Colors.teal),
                    title: Text(r['title'] as String),
                    subtitle: Text('Due: ${r['next_due_date']} '
                        '(${days < 0 ? 'par hoye geche' : '$days din baki'})'
                        '${r['amount_paisa'] != null ? ' • ${taka(r['amount_paisa'] as int)}' : ''}'),
                    trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                      TextButton(
                        onPressed: () async {
                          await ref.read(apiProvider).dio.patch(
                              '/reminders/${r['id']}', data: {'mark_paid': true});
                          ref.invalidate(remindersProvider);
                          if (context.mounted) {
                            showOk(context, 'Paid mark hoyeche. Khoroch entry dite vulo na!');
                          }
                        },
                        child: const Text('Paid')),
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          await ref.read(apiProvider).dio.delete('/reminders/${r['id']}');
                          ref.invalidate(remindersProvider);
                        },
                      ),
                    ]),
                  ));
                },
              ),
      ),
    );
  }
}
