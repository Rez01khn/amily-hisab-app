import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/format.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _month = currentMonth();

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final data = ref.watch(dashboardProvider(_month));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(dashboardProvider(_month)),
      child: ListView(padding: const EdgeInsets.all(16), children: [
        MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
        data.when(
          loading: () => const Padding(padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Padding(padding: const EdgeInsets.all(24),
              child: Text('Data asche na. Backend chalu ache kina dekho.\n$e')),
          data: (d) {
            final sum = Map<String, dynamic>.from(d['summary'] as Map);
            final members = (d['members'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map)).toList();
            final categories = (d['categories'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map)).toList();
            final accounts = (d['accounts'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map)).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Card(color: Colors.teal.shade700, child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.remaining, style: const TextStyle(color: Colors.white70)),
                    MoneyText(sum['remaining_paisa'] as int,
                        style: const TextStyle(color: Colors.white, fontSize: 26,
                            fontWeight: FontWeight.bold)),
                    Text('${s.opening}: ${taka(sum['opening_balance_paisa'] as int)}',
                        style: const TextStyle(color: Colors.white70)),
                  ]),
                  const Icon(Icons.account_balance_wallet, color: Colors.white, size: 40),
                ]),
              )),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2, shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.9, mainAxisSpacing: 4, crossAxisSpacing: 4,
                children: [
                  SummaryCard(label: s.income, paisa: sum['income_paisa'] as int,
                      color: Colors.green, icon: Icons.arrow_downward),
                  SummaryCard(label: s.expense, paisa: sum['expense_paisa'] as int,
                      color: Colors.red, icon: Icons.arrow_upward),
                  SummaryCard(label: s.savings, paisa: sum['savings_paisa'] as int,
                      color: Colors.blue, icon: Icons.savings),
                  SummaryCard(label: '${s.savings} (total)',
                      paisa: sum['savings_total_paisa'] as int,
                      color: Colors.indigo, icon: Icons.piggy_bank),
                ],
              ),
              const SizedBox(height: 16),
              Text(s.members, style: Theme.of(context).textTheme.titleMedium),
              ...members.map((m) => Card(child: ListTile(
                    leading: CircleAvatar(child: Text((m['name'] as String)[0])),
                    title: Text('${m['name']} (${m['relation_label']})'),
                    subtitle: Text(
                        '${s.income}: ${taka(m['income_paisa'] as int)}  •  '
                        '${s.expense}: ${taka(m['spent_paisa'] as int)}'
                        '${(m['funded_paisa'] as int) != (m['spent_paisa'] as int) ? '  •  Tar taka theke: ${taka(m['funded_paisa'] as int)}' : ''}'),
                  ))),
              const SizedBox(height: 16),
              Text(s.category, style: Theme.of(context).textTheme.titleMedium),
              if (categories.isEmpty) const Text('Ei month e khoroch nai.'),
              ...categories.map((c) => UsageBar(
                    label: c['category_name'] as String,
                    percent: (c['percent'] as num).toDouble(),
                    rightText: taka(c['total_paisa'] as int),
                  )),
              const SizedBox(height: 16),
              Text(s.account, style: Theme.of(context).textTheme.titleMedium),
              ...accounts.map((a) => Card(child: ListTile(
                    leading: const Icon(Icons.account_balance),
                    title: Text('${a['name']}${a['owner_name'] != null ? ' (${a['owner_name']})' : ''}'),
                    subtitle: Text((a['type'] as String).toUpperCase()),
                    trailing: MoneyText(a['balance_paisa'] as int),
                  ))),
            ]);
          },
        ),
      ]),
    );
  }
}
