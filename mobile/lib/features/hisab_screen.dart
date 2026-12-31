import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../core/format.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import '../widgets/illustrations.dart';

/// Sections 7 & 8: Professional Expense Reports & Analytics Dashboard
/// - Daily / Monthly / Yearly periods
/// - Total Expense + Previous Period Comparison
/// - Highest Spending Category highlight
/// - Donut Chart + Expandable Category -> Subcategory breakdown
/// - Spending Trends Bar Chart
/// - Member-wise Expense Report (Total, Top Category, Family vs Personal)
class HisabScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  const HisabScreen({super.key, this.onBack});
  @override
  ConsumerState<HisabScreen> createState() => _HisabScreenState();
}

class _HisabScreenState extends ConsumerState<HisabScreen> {
  int _periodIdx = 0; // 0 = মাসিক, 1 = বার্ষিক, 2 = দৈনিক
  String _month = currentMonth();
  String _year = DateFormat('yyyy').format(DateTime.now());
  String _day = DateFormat('yyyy-MM-dd').format(DateTime.now());
  int? _expandedCatId;

  String get _periodKey => switch (_periodIdx) {
        1 => 'yearly',
        2 => 'daily',
        _ => 'monthly',
      };

  String get _periodValue => switch (_periodIdx) {
        1 => _year,
        2 => _day,
        _ => _month,
      };

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = s.bn;
    final analytics = ref.watch(analyticsProvider('$_periodKey|$_periodValue'));
    final dash = ref.watch(dashboardProvider(_month));

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(analyticsProvider('$_periodKey|$_periodValue'));
        ref.invalidate(dashboardProvider(_month));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Top header
          Row(
            children: [
              if (widget.onBack != null)
                IconButton(
                  icon: const Icon(Icons.chevron_left,
                      size: 28, color: textDark),
                  onPressed: widget.onBack,
                )
              else
                const SizedBox(width: 48),
              Expanded(
                child: Text(
                  bn ? 'খরচ বিশ্লেষণ ও রিপোর্ট' : 'Expense Analytics',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textDark,
                  ),
                ),
              ),
              IconButton(
                tooltip: bn ? 'CSV রিপোর্ট' : 'Export CSV',
                icon: const Icon(Icons.download_outlined, color: tealDark),
                onPressed: () => context.push('/reports'),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Period filter pills: মাসিক | বার্ষিক | দৈনিক
          Row(
            children: [
              for (var i = 0; i < 3; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
                    child: GestureDetector(
                      onTap: () => setState(() => _periodIdx = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _periodIdx == i ? tealDark : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: _periodIdx == i ? tealDark : borderLight,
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
                            color: _periodIdx == i ? Colors.white : textDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // Period Value Switcher
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderLight),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () => setState(() {
                    if (_periodIdx == 0) {
                      _month = shiftMonth(_month, -1);
                    } else if (_periodIdx == 1) {
                      _year = '${int.parse(_year) - 1}';
                    } else {
                      final d = DateTime.parse(_day).subtract(const Duration(days: 1));
                      _day = DateFormat('yyyy-MM-dd').format(d);
                    }
                  }),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.chevron_left, color: textDark),
                  ),
                ),
                Text(
                  switch (_periodIdx) {
                    1 => bn ? bnDigits(_year) : _year,
                    2 => dateLabel(DateTime.parse(_day), bn: bn),
                    _ => monthLabel(_month, bn: bn),
                  },
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: textDark,
                  ),
                ),
                InkWell(
                  onTap: () => setState(() {
                    if (_periodIdx == 0) {
                      _month = shiftMonth(_month, 1);
                    } else if (_periodIdx == 1) {
                      _year = '${int.parse(_year) + 1}';
                    } else {
                      final d = DateTime.parse(_day).add(const Duration(days: 1));
                      _day = DateFormat('yyyy-MM-dd').format(d);
                    }
                  }),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(Icons.chevron_right, color: textDark),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          analytics.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Text('${s.dataError}\n$e'),
            data: (d) {
              final totalExpense = d['total_expense_paisa'] as int? ?? 0;
              final prevExpense = d['previous_expense_paisa'] as int? ?? 0;
              final changePct = (d['change_percent'] as num?)?.toDouble() ?? 0.0;
              final highest = d['highest_category'] != null
                  ? Map<String, dynamic>.from(d['highest_category'] as Map)
                  : null;
              final categories = (d['categories'] as List)
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList();
              final members = (d['members'] as List)
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList();
              final trends = (d['trends'] as List)
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList();

              final dashSum = dash.value?['summary'] as Map?;
              final incomePaisa = dashSum?['income_paisa'] as int? ?? 0;
              final remainingPaisa = dashSum?['remaining_paisa'] as int? ?? 0;
              final totalIncExp = incomePaisa + totalExpense;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Total Expense & Previous Comparison Cards
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: pinkBg,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bn ? 'মোট খরচ' : 'Total expense',
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                taka(totalExpense),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: expenseColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                bn
                                    ? 'আগের পিরিয়ডে: ${taka(prevExpense)}'
                                    : 'Previous: ${taka(prevExpense)}',
                                style: const TextStyle(
                                    fontSize: 11, color: textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: borderLight),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bn ? 'তুলনামূলক পরিবর্তন' : 'Comparison',
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    changePct >= 0
                                        ? Icons.trending_up
                                        : Icons.trending_down,
                                    color: changePct >= 0
                                        ? expenseColor
                                        : incomeColor,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${changePct >= 0 ? '+' : ''}${changePct.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: changePct >= 0
                                          ? expenseColor
                                          : incomeColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                highest != null
                                    ? (bn
                                        ? 'সর্বোচ্চ: ${highest['category_name_bn']}'
                                        : 'Top: ${highest['category_name']}')
                                    : '-',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11, color: textDark),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Donut Chart Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderLight),
                    ),
                    child: Row(
                      children: [
                        IncomeExpenseDonut(
                          incomeRatio:
                              totalIncExp > 0 ? incomePaisa / totalIncExp : 1.0,
                          centerAmount: taka(remainingPaisa),
                          centerLabel: bn ? 'ব্যালেন্স' : 'Balance',
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _legendRow(incomeColor, s.income,
                                  taka(incomePaisa)),
                              const SizedBox(height: 12),
                              _legendRow(expenseColor, s.expense,
                                  taka(totalExpense)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Spending Trends Bar Chart
                  if (trends.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      bn ? 'খরচের প্রবণতা (Trends)' : 'Spending trends',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: borderLight),
                      ),
                      child: Builder(builder: (_) {
                        final slice = trends.length > 7
                            ? trends.sublist(trends.length - 7)
                            : trends;
                        final maxVal = slice.fold<int>(
                            1,
                            (m, e) => (e['total_paisa'] as int) > m
                                ? (e['total_paisa'] as int)
                                : m);
                        return MonthlyBarChart(
                          labels: slice
                              .map((e) => bn
                                  ? bnDigits(e['label'].toString())
                                  : e['label'].toString())
                              .toList(),
                          values: slice
                              .map((e) => (e['total_paisa'] as int) / maxVal)
                              .toList(),
                          activeIndex: slice.length - 1,
                        );
                      }),
                    ),
                  ],

                  // Category & Subcategory Breakdown
                  const SizedBox(height: 18),
                  Text(
                    bn ? 'ক্যাটাগরি ও সাব-ক্যাটাগরি অনুযায়ী' : 'By category & subcategory',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (categories.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderLight),
                      ),
                      child: Text(s.noExpenseThisMonth,
                          style: const TextStyle(color: textMuted)),
                    )
                  else
                    for (final c in categories)
                      _categoryAnalyticsCard(c, bn),

                  // Member-wise Report (Section 8)
                  const SizedBox(height: 18),
                  Text(
                    bn ? 'সদস্য অনুযায়ী খরচ' : 'Member-wise expenses',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textDark,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final m in members)
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderLight),
                      ),
                      child: Row(
                        children: [
                          AvatarInitial(m['name'] as String,
                              earning: m['is_earning'] as bool? ?? true,
                              radius: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${m['name']} (${m['relation_label']})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  bn
                                      ? 'পরিবারের: ${taka(m['shared_paisa'] as int? ?? 0)} • ব্যক্তিগত: ${taka(m['personal_paisa'] as int? ?? 0)}'
                                      : 'Shared: ${taka(m['shared_paisa'] as int? ?? 0)} • Personal: ${taka(m['personal_paisa'] as int? ?? 0)}',
                                  style: const TextStyle(
                                      fontSize: 12, color: textMuted),
                                ),
                                if (m['top_category_name'] != null)
                                  Text(
                                    bn
                                        ? 'বেশি খরচ: ${m['top_category_name_bn'] ?? m['top_category_name']}'
                                        : 'Top: ${m['top_category_name']}',
                                    style: const TextStyle(
                                        fontSize: 11.5, color: tealMain),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            taka(m['spent_paisa'] as int? ?? 0),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: expenseColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _categoryAnalyticsCard(Map<String, dynamic> c, bool bn) {
    final cid = c['category_id'] as int?;
    final color = parseHexColor(c['color'] as String?);
    final pct = (c['percent'] as num).toDouble();
    final subs = (c['subcategories'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final isExpanded = cid != null && _expandedCatId == cid;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderLight),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: subs.isNotEmpty && cid != null
                ? () => setState(() => _expandedCatId = isExpanded ? null : cid)
                : null,
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: color.withOpacity(0.14),
                      child: Icon(
                        categoryIcon(
                            c['icon'] as String?, c['category_name'] as String?),
                        color: color,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bn
                                ? (c['category_name_bn'] as String? ??
                                    c['category_name'] as String? ??
                                    '')
                                : (c['category_name'] as String? ?? ''),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: textDark,
                            ),
                          ),
                          Text(
                            '${pct.toStringAsFixed(1)}%',
                            style: const TextStyle(
                                fontSize: 11.5, color: textMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      taka(c['total_paisa'] as int),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                    if (subs.isNotEmpty) ...[
                      const SizedBox(width: 4),
                      Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 18,
                        color: textMuted,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0.0, 1.0),
                    minHeight: 7,
                    color: color,
                    backgroundColor: color.withOpacity(0.14),
                  ),
                ),
              ],
            ),
          ),
          if (isExpanded && subs.isNotEmpty) ...[
            const Divider(height: 18, color: borderLight),
            for (final sub in subs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    Icon(Icons.circle, size: 6, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bn
                            ? (sub['name_bn'] as String? ??
                                sub['name'] as String)
                            : (sub['name'] as String),
                        style: const TextStyle(fontSize: 13, color: textDark),
                      ),
                    ),
                    Text(
                      '${taka(sub['total_paisa'] as int)} (${(sub['percent'] as num).toStringAsFixed(0)}%)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: textMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _legendRow(Color dotColor, String label, String amount) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 14, color: textDark),
          ),
        ),
        Text(
          amount,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: textDark,
          ),
        ),
      ],
    );
  }
}
