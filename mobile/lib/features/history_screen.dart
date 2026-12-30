import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'transaction_form_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _month = currentMonth();
  String _type = '';
  String _search = '';

  IconData _icon(String type) => switch (type) {
        'income' => Icons.arrow_downward,
        'expense' => Icons.arrow_upward,
        'transfer' => Icons.swap_horiz,
        'savings' => Icons.savings,
        _ => Icons.tune,
      };
  Color _color(String type) => switch (type) {
        'income' => Colors.green,
        'expense' => Colors.red,
        'transfer' => Colors.orange,
        'savings' => Colors.blue,
        _ => Colors.grey,
      };

  Future<void> _delete(Tx tx) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Entry delete korben?'),
        content: Text('${tx.payee ?? tx.categoryName ?? tx.type} — ${taka(tx.amountPaisa)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Na')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).dio.delete('/transactions/${tx.id}');
      refreshHisab(ref);
      if (mounted) showOk(context, 'Delete hoyeche, hisab update hoye geche.');
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final key = '$_month|$_type|$_search';
    final txs = ref.watch(transactionsProvider(key));
    return Column(children: [
      MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          decoration: InputDecoration(labelText: s.search,
              prefixIcon: const Icon(Icons.search), border: const OutlineInputBorder()),
          onSubmitted: (v) => setState(() => _search = v.trim()),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          for (final t in ['', 'income', 'expense', 'transfer', 'savings'])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(t.isEmpty ? 'Sob' : t),
                selected: _type == t,
                onSelected: (_) => setState(() => _type = t),
              ),
            ),
        ]),
      ),
      Expanded(child: txs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Data asche na.\n$e')),
        data: (list) => list.isEmpty
            ? const Center(child: Text('Ei month e entry nai.'))
            : ListView.builder(
                itemCount: list.length,
                itemBuilder: (context, i) {
                  final tx = list[i];
                  final subtitle = [
                    tx.date,
                    if (tx.spentByName != null) tx.spentByName!,
                    if (tx.fundedByName != null && tx.fundedByName != tx.spentByName)
                      'taka: ${tx.fundedByName}',
                    if (tx.payee != null) tx.payee!,
                    if (tx.note != null) tx.note!,
                  ].join(' • ');
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _color(tx.type).withOpacity(0.15),
                        child: Icon(_icon(tx.type), color: _color(tx.type)),
                      ),
                      title: Text(tx.categoryName ?? tx.payee ?? tx.type),
                      subtitle: Text(subtitle),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        MoneyText(tx.type == 'expense' || tx.type == 'savings'
                            ? -tx.amountPaisa : tx.amountPaisa),
                        PopupMenuButton<String>(
                          onSelected: (v) async {
                            if (v == 'edit') {
                              await Navigator.of(context).push(MaterialPageRoute(
                                builder: (_) => TransactionFormScreen(
                                    type: tx.type, existing: tx)));
                            } else if (v == 'delete') {
                              await _delete(tx);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ]),
                    ),
                  );
                },
              ),
      )),
    ]);
  }
}
