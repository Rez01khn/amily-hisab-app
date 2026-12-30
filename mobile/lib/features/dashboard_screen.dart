import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'transaction_form_screen.dart';

/// Mockup dashboard: ekta balance card, 2 boro button, budget, member, recent khoroch.
class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback? onGoMembers;
  final VoidCallback? onGoHistory;
  const DashboardScreen({super.key, this.onGoMembers, this.onGoHistory});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _month = currentMonth();

  Future<void> _openForm(String type) async {
    await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TransactionFormScreen(type: type)));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final me = ref.watch(meProvider).value;
    final familyName = me?['family']?['name'] as String? ?? s.appName;
    final data = ref.watch(dashboardProvider(_month));
    final budgets = ref.watch(budgetsProvider(_month)).value ?? const [];
    final recent = ref.watch(transactionsProvider('$_month|expense|')).value ?? const <Tx>[];

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(dashboardProvider(_month));
        ref.invalidate(budgetsProvider(_month));
        ref.invalidate(transactionsProvider);
      },
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(familyName,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(s.tagline, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ])),
          MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
        ]),
        const SizedBox(height: 14),
        data.when(
          loading: () => const Padding(padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Padding(padding: const EdgeInsets.all(24),
              child: Text('${s.dataError}\n$e')),
          data: (d) {
            final sum = Map<String, dynamic>.from(d['summary'] as Map);
            final members = (d['members'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map)).toList();
            final accounts = (d['accounts'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map)).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Ekta-i balance card (mockup)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [tealDark, tealMain],
                      begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.remaining, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 4),
                  MoneyText(sum['remaining_paisa'] as int,
                      style: const TextStyle(color: Colors.white, fontSize: 34,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  const Divider(color: Colors.white24, height: 1),
                  const SizedBox(height: 10),
                  Text(
                    '${s.income} ${taka(sum['income_paisa'] as int)}  •  '
                    '${s.expense} ${taka(sum['expense_paisa'] as int)}  •  '
                    '${s.savings} ${taka(sum['savings_paisa'] as int)}',
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  if ((sum['opening_balance_paisa'] as int) != 0) ...[
                    const SizedBox(height: 4),
                    Text('${s.opening}: ${taka(sum['opening_balance_paisa'] as int)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ]),
              ),
              const SizedBox(height: 14),
              // 2 boro button — khoroch / ay, confusion nai
              Row(children: [
                Expanded(child: FilledButton.icon(
                  onPressed: () => _openForm('expense'),
                  icon: const Icon(Icons.remove_circle_outline),
                  label: Text(s.addExpense),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFDE8E8),
                    foregroundColor: const Color(0xFFC62828),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                )),
                const SizedBox(width: 12),
                Expanded(child: FilledButton.icon(
                  onPressed: () => _openForm('income'),
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(s.addIncome),
                  style: FilledButton.styleFrom(
                    backgroundColor: tealMain,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                )),
              ]),
              // Transfer / savings chhoto row e reachable
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                TextButton.icon(
                  onPressed: () => _openForm('transfer'),
                  icon: const Icon(Icons.swap_horiz, size: 18),
                  label: Text(s.transfer),
                ),
                TextButton.icon(
                  onPressed: () => _openForm('savings'),
                  icon: const Icon(Icons.savings_outlined, size: 18),
                  label: Text(s.addSavings),
                ),
              ]),

              if (budgets.isNotEmpty) ...[
                SectionHeader(title: s.budgets),
                Card(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Column(children: [
                    for (final b in budgets)
                      UsageBar(
                        label: b['category_name'] as String? ?? s.category,
                        percent: (b['percent_used'] as num).toDouble(),
                        rightText:
                            '${taka(b['spent_paisa'] as int)} / ${taka(b['monthly_limit_paisa'] as int)}',
                      ),
                  ]),
                )),
              ],

              SectionHeader(title: s.members,
                  actionLabel: s.seeAll, onAction: widget.onGoMembers),
              ...members.map((m) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: AvatarInitial(m['name'] as String,
                          earning: m['is_earning'] as bool? ?? true),
                      title: Text('${m['name']} (${m['relation_label']})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${s.income} ${taka(m['income_paisa'] as int)}  •  '
                          '${s.expense} ${taka(m['spent_paisa'] as int)}'),
                    ),
                  )),
              DashedButton(label: s.addMember, icon: Icons.person_add_outlined,
                  onTap: () => widget.onGoMembers?.call()),

              SectionHeader(title: s.recentExpense,
                  actionLabel: s.seeAll, onAction: widget.onGoHistory),
              if (recent.isEmpty)
                Card(child: ListTile(
                  leading: const Icon(Icons.receipt_long_outlined, color: tealMain),
                  title: Text(s.noExpenseThisMonth),
                  subtitle: Text(s.firstExpenseCta),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openForm('expense'),
                ))
              else
                ...recent.take(5).map((tx) => Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: mintBg,
                          child: Icon(categoryIcon(null, tx.categoryName),
                              color: tealDark, size: 20),
                        ),
                        title: Text(
                            '${tx.categoryName ?? s.expense}'
                            '${tx.payee != null ? ' — ${tx.payee}' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text([
                          dateLabel(DateTime.parse(tx.date), bn: s.bn),
                          if (tx.spentByName != null) tx.spentByName!,
                        ].join('  •  ')),
                        trailing: MoneyText(-tx.amountPaisa,
                            style: const TextStyle(
                                color: Color(0xFFC62828), fontWeight: FontWeight.bold)),
                      ),
                    )),

              if (accounts.isNotEmpty) ...[
                SectionHeader(title: s.account),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final a in accounts)
                    Chip(
                      avatar: Icon(accountIcon(a['type'] as String), size: 17, color: tealDark),
                      label: Text(
                          '${a['name']}${a['owner_name'] != null ? ' (${a['owner_name']})' : ''}'
                          '  •  ${taka(a['balance_paisa'] as int)}'),
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFFD8E2DE)),
                    ),
                ]),
              ],
            ]);
          },
        ),
      ]),
    );
  }
}
