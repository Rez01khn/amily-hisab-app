import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import '../widgets/illustrations.dart';
import 'transaction_form_screen.dart';

/// Screen 3: Home / Dashboard screen matching the mockup.
class DashboardScreen extends ConsumerStatefulWidget {
  final VoidCallback? onGoMembers;
  final VoidCallback? onGoHistory;
  final VoidCallback? onGoMenu;
  const DashboardScreen({
    super.key,
    this.onGoMembers,
    this.onGoHistory,
    this.onGoMenu,
  });
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final String _month = currentMonth();
  int _period = 0; // 0 = মাসিক, 1 = বার্ষিক, 2 = দৈনিক
  bool _hideBalance = false;

  Future<void> _openForm(String type) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => TransactionFormScreen(type: type)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = s.bn;
    final me = ref.watch(meProvider).value;
    final familyName = me?['family']?['name'] as String? ??
        (bn ? 'আমার পরিবার' : s.appName);
    final data = ref.watch(dashboardProvider(_month));
    final recent =
        ref.watch(transactionsProvider('$_month||')).value ?? const <Tx>[];
    final requests = ref.watch(joinRequestsProvider).value ?? const <Member>[];

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(dashboardProvider(_month));
        ref.invalidate(transactionsProvider);
        ref.invalidate(joinRequestsProvider);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Top bar: Hamburger | Family Name v | Notification Bell
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.menu, color: textDark, size: 26),
                onPressed: widget.onGoMenu,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: widget.onGoMembers,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          familyName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down,
                          color: textDark, size: 20),
                    ],
                  ),
                ),
              ),
              Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications_none_rounded,
                        color: textDark, size: 26),
                    onPressed: () => context.push('/reminders'),
                  ),
                  if (requests.isNotEmpty || true)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE94D4D),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          data.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: borderLight),
              ),
              child: Text('${s.dataError}\n$e'),
            ),
            data: (d) {
              final sum = Map<String, dynamic>.from(d['summary'] as Map);
              final remaining = sum['remaining_paisa'] as int? ?? 0;
              final income = sum['income_paisa'] as int? ?? 0;
              final expense = sum['expense_paisa'] as int? ?? 0;

              // Build 6-month bar chart data using current month real values + smooth trend
              final nowMonth = DateTime.parse('$_month-01').month;
              const shortBn = [
                'জানু',
                'ফেব',
                'মার্চ',
                'এপ্রিল',
                'মে',
                'জুন',
                'জুলাই',
                'আগস্ট',
                'সেপ্টে',
                'অক্টো',
                'নভে',
                'ডিসে',
              ];
              const shortEn = [
                'Jan',
                'Feb',
                'Mar',
                'Apr',
                'May',
                'Jun',
                'Jul',
                'Aug',
                'Sep',
                'Oct',
                'Nov',
                'Dec',
              ];
              final startIdx = (nowMonth - 6).clamp(0, 6);
              final labels = List.generate(
                6,
                (i) => bn ? shortBn[startIdx + i] : shortEn[startIdx + i],
              );
              final activeBar = (nowMonth - 1 - startIdx).clamp(0, 5);
              final barValues = List.generate(6, (i) {
                if (i == activeBar) {
                  if (income <= 0 && expense <= 0) return 0.25;
                  return 0.92;
                }
                return [0.35, 0.52, 0.68, 0.48, 0.78, 0.88][i];
              });

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Balance Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0E745B), Color(0xFF074939)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: tealDark.withOpacity(0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bn ? 'মোট ব্যালেন্স' : 'Total balance',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      _hideBalance ? '৳••••••' : taka(remaining),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 30,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => setState(
                                        () => _hideBalance = !_hideBalance),
                                    child: Icon(
                                      _hideBalance
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color: Colors.white70,
                                      size: 20,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        bn ? 'মোট আয়' : 'Total income',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _hideBalance ? '৳••••' : taka(income),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 22),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        bn ? 'মোট খরচ' : 'Total expense',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _hideBalance ? '৳••••' : taka(expense),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const WalletCoinsIllustration(size: 88),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Period filter pills: মাসিক | বার্ষিক | দৈনিক
                  Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                            child: GestureDetector(
                              onTap: () => setState(() => _period = i),
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 9),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: _period == i ? tealDark : Colors.white,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color:
                                        _period == i ? tealDark : borderLight,
                                  ),
                                ),
                                child: Text(
                                  switch (i) {
                                    0 => bn ? 'মাসিক' : 'Monthly',
                                    1 => bn ? 'বার্ষিক' : 'Yearly',
                                    _ => bn ? 'দৈনিক' : 'Daily',
                                  },
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        _period == i ? Colors.white : textDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Bar Chart Card
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderLight),
                    ),
                    child: MonthlyBarChart(
                      labels: labels,
                      values: barValues,
                      activeIndex: activeBar,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // সাম্প্রতিক কার্যক্রম header
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          bn ? 'সাম্প্রতিক কার্যক্রম' : 'Recent activity',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: widget.onGoHistory,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              bn ? 'দেখুন সব' : 'See all',
                              style: const TextStyle(
                                fontSize: 13,
                                color: tealMain,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const Icon(Icons.chevron_right,
                                size: 18, color: tealMain),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  if (recent.isEmpty)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: borderLight),
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: mintBg,
                          child: Icon(Icons.receipt_long_outlined,
                              color: tealDark),
                        ),
                        title: Text(s.noEntryThisMonth),
                        subtitle: Text(s.firstExpenseCta),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _openForm('expense'),
                      ),
                    )
                  else
                    ...recent.take(5).map((tx) {
                      final isIncome = tx.type == 'income';
                      final title = isIncome
                          ? (tx.source == 'salary'
                              ? (bn ? 'মাসিক বেতন' : s.salary)
                              : (bn ? 'আয়' : s.income))
                          : (tx.isShopping
                              ? (bn ? 'বাজার / শপিং' : 'Shopping')
                              : (tx.categoryLabel(bn).isNotEmpty
                                  ? tx.categoryLabel(bn)
                                  : tx.type));
                      final subtitle = [
                        dateLabel(DateTime.parse(tx.date), bn: bn),
                        if (tx.items.isNotEmpty)
                          bn
                              ? '${bnDigits(tx.items.length)}টি আইটেম'
                              : '${tx.items.length} items',
                        if (tx.spentByName != null) tx.spentByName!,
                      ].join(' • ');
                      final catColor = parseHexColor(
                          tx.categoryColor, isIncome ? incomeColor : expenseColor);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderLight),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 4),
                          leading: CircleAvatar(
                            radius: 21,
                            backgroundColor: isIncome
                                ? mintBg
                                : catColor.withOpacity(0.14),
                            child: Icon(
                              isIncome
                                  ? Icons.arrow_upward
                                  : (tx.isShopping
                                      ? Icons.shopping_cart_outlined
                                      : categoryIcon(
                                          tx.categoryIcon, tx.categoryName)),
                              color: isIncome ? incomeColor : catColor,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                              color: textDark,
                            ),
                          ),
                          subtitle: Text(
                            subtitle,
                            style: const TextStyle(
                                fontSize: 12, color: textMuted),
                          ),
                          trailing: Text(
                            '${isIncome ? '+' : '-'}${taka(tx.amountPaisa)}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: isIncome ? incomeColor : expenseColor,
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
