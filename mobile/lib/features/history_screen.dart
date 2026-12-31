import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'transaction_form_screen.dart';

/// Section 6: Expense History with Date/Month/Year, Category, Member filters,
/// Item-name Search, Shopping Items detail sheet, and Edit/Delete.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _month = currentMonth();
  bool _yearlyMode = false;
  String _year = DateFormat('yyyy').format(DateTime.now());
  String _type = '';
  String _search = '';
  int? _memberId;
  int? _categoryId;
  bool _searchOpen = false;

  Future<void> _delete(Tx tx) async {
    final s = ref.read(stringsProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(s.bn ? 'এই হিসাব মুছে ফেলবে?' : 'Delete this entry?'),
        content:
            Text('${tx.payee ?? tx.categoryLabel(s.bn)} — ${taka(tx.amountPaisa)}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false), child: Text(s.cancel)),
          FilledButton(
              onPressed: () => Navigator.pop(c, true), child: Text(s.delete)),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).dio.delete('/transactions/${tx.id}');
      refreshHisab(ref);
      if (mounted) {
        showOk(
          context,
          s.bn
              ? 'মুছে ফেলা হয়েছে, হিসাব আপডেট হয়েছে।'
              : 'Deleted, hisab updated.',
        );
      }
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  void _showTxDetails(Tx tx, bool bn) {
    final s = ref.read(stringsProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: tx.items.isNotEmpty ? 0.65 : 0.45,
        maxChildSize: 0.9,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor:
                      tx.type == 'income' ? mintBg : pinkBg,
                  child: Icon(
                    tx.type == 'income'
                        ? Icons.arrow_upward
                        : (tx.isShopping
                            ? Icons.shopping_cart_outlined
                            : categoryIcon(tx.categoryIcon, tx.categoryName)),
                    color: tx.type == 'income' ? incomeColor : expenseColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tx.isShopping
                            ? (bn ? 'শপিং / বাজার' : 'Shopping')
                            : tx.categoryLabel(bn).isNotEmpty
                                ? tx.categoryLabel(bn)
                                : tx.type,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                      if (tx.subcategoryLabel(bn) != null)
                        Text(
                          tx.subcategoryLabel(bn)!,
                          style: const TextStyle(fontSize: 13, color: textMuted),
                        ),
                    ],
                  ),
                ),
                Text(
                  tx.type == 'income'
                      ? '+${taka(tx.amountPaisa)}'
                      : '-${taka(tx.amountPaisa)}',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: tx.type == 'income' ? incomeColor : expenseColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _metaChip(Icons.calendar_today_outlined,
                    dateLabel(DateTime.parse(tx.date), bn: bn)),
                if (tx.spentByName != null)
                  _metaChip(Icons.person_outline, tx.spentByName!),
                if (tx.accountName != null)
                  _metaChip(accountIcon(tx.accountType ?? 'cash'), tx.accountName!),
                _metaChip(
                    Icons.public, tx.scope == 'personal' ? s.personal : s.shared),
              ],
            ),
            if (tx.note != null && tx.note!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                tx.note!,
                style: const TextStyle(fontSize: 14, color: textDark),
              ),
            ],
            if (tx.items.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                bn
                    ? 'কেনাকাটার আইটেম (${bnDigits(tx.items.length)}টি)'
                    : 'Shopping items (${tx.items.length})',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: textDark,
                ),
              ),
              const SizedBox(height: 8),
              for (final it in tx.items)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: appBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor:
                            parseHexColor(it.categoryColor).withOpacity(0.15),
                        child: Icon(
                          categoryIcon(it.categoryIcon, it.categoryName),
                          size: 16,
                          color: parseHexColor(it.categoryColor),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              it.itemName,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: textDark,
                              ),
                            ),
                            Text(
                              [
                                it.categoryLabel(bn),
                                if (it.subcategoryLabel(bn) != null)
                                  it.subcategoryLabel(bn)!,
                                '${it.quantity == it.quantity.roundToDouble() ? it.quantity.toInt() : it.quantity} ${it.unit ?? ''} × ${taka(it.unitPricePaisa)}',
                              ].where((e) => e.isNotEmpty).join(' • '),
                              style: const TextStyle(
                                  fontSize: 12, color: textMuted),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        taka(it.totalPricePaisa),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: textDark,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.pop(c);
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              TransactionFormScreen(type: tx.type, existing: tx),
                        ),
                      );
                    },
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(s.edit),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(c);
                      _delete(tx);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: expenseColor,
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(s.delete),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: appBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: tealDark),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 12, color: textDark)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = s.bn;
    final members = ref.watch(membersProvider).value ?? <Member>[];
    final categories = ref.watch(categoriesProvider).value ?? <Category>[];

    final key =
        '${_yearlyMode ? '' : _month}|$_type|$_search|${_memberId ?? ''}|${_categoryId ?? ''}|${_yearlyMode ? _year : ''}';
    final txs = ref.watch(transactionsProvider(key));

    return Scaffold(
      backgroundColor: appBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left,
                        size: 28, color: textDark),
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: Text(
                      bn ? 'সকল লেনদেন' : 'All transactions',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _searchOpen ? Icons.close : Icons.search,
                      color: textDark,
                    ),
                    onPressed: () => setState(() {
                      _searchOpen = !_searchOpen;
                      if (!_searchOpen) _search = '';
                    }),
                  ),
                ],
              ),
            ),

            if (_searchOpen)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: bn
                        ? 'আইটেমের নাম (যেমন: মাছ, সাবান) বা নোট খুঁজুন'
                        : 'Search item name or note',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: borderLight),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onSubmitted: (v) => setState(() => _search = v.trim()),
                ),
              ),

            // Period (Monthly / Yearly) + Date Switcher
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(bn ? 'মাসিক' : 'Monthly',
                        style: const TextStyle(fontSize: 12)),
                    selected: !_yearlyMode,
                    onSelected: (_) => setState(() => _yearlyMode = false),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: Text(bn ? 'বার্ষিক' : 'Yearly',
                        style: const TextStyle(fontSize: 12)),
                    selected: _yearlyMode,
                    onSelected: (_) => setState(() => _yearlyMode = true),
                  ),
                  const Spacer(),
                  if (!_yearlyMode)
                    MonthSwitcher(
                        month: _month,
                        onChanged: (m) => setState(() => _month = m))
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: mintBg,
                          borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: () => setState(() =>
                                _year = '${int.parse(_year) - 1}'),
                            child: const Icon(Icons.chevron_left,
                                size: 18, color: tealDark),
                          ),
                          const SizedBox(width: 4),
                          Text(bn ? bnDigits(_year) : _year,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: tealDark)),
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: () => setState(() =>
                                _year = '${int.parse(_year) + 1}'),
                            child: const Icon(Icons.chevron_right,
                                size: 18, color: tealDark),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

            // Type, Category, Member filters
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                children: [
                  for (final item in [
                    ('', s.all),
                    ('expense', s.expense),
                    ('income', s.income),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(item.$2,
                            style: const TextStyle(fontSize: 12)),
                        selected: _type == item.$1,
                        selectedColor: tealDark,
                        labelStyle: TextStyle(
                          color: _type == item.$1 ? Colors.white : textDark,
                        ),
                        onSelected: (_) => setState(() => _type = item.$1),
                      ),
                    ),
                  // Category filter dropdown chip
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: borderLight),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int?>(
                        value: _categoryId,
                        hint: Text(s.category,
                            style: const TextStyle(fontSize: 12)),
                        items: [
                          DropdownMenuItem<int?>(
                              value: null,
                              child: Text(bn ? 'সব ক্যাটাগরি' : 'All categories',
                                  style: const TextStyle(fontSize: 12))),
                          ...categories.map((c) => DropdownMenuItem<int?>(
                                value: c.id,
                                child: Text(c.label(bn),
                                    style: const TextStyle(fontSize: 12)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                    ),
                  ),
                  // Member filter dropdown chip
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: borderLight),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int?>(
                        value: _memberId,
                        hint: Text(s.members,
                            style: const TextStyle(fontSize: 12)),
                        items: [
                          DropdownMenuItem<int?>(
                              value: null,
                              child: Text(bn ? 'সব সদস্য' : 'All members',
                                  style: const TextStyle(fontSize: 12))),
                          ...members.map((m) => DropdownMenuItem<int?>(
                                value: m.id,
                                child: Text(m.name,
                                    style: const TextStyle(fontSize: 12)),
                              )),
                        ],
                        onChanged: (v) => setState(() => _memberId = v),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: txs.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('${s.dataError}\n$e')),
                data: (list) {
                  if (list.isEmpty) {
                    return Center(
                      child: Text(
                        s.noEntryThisMonth,
                        style: const TextStyle(color: textMuted),
                      ),
                    );
                  }
                  final grouped = <String, List<Tx>>{};
                  for (final tx in list) {
                    grouped.putIfAbsent(tx.date, () => []).add(tx);
                  }
                  final dates = grouped.keys.toList();
                  final todayStr =
                      DateFormat('yyyy-MM-dd').format(DateTime.now());

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: dates.length,
                    itemBuilder: (context, idx) {
                      final dateStr = dates[idx];
                      final items = grouped[dateStr]!;
                      final d = DateTime.parse(dateStr);
                      final header = dateStr == todayStr
                          ? '${s.today}, ${dateLabel(d, bn: bn)}'
                          : dateLabel(d, bn: bn);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 10, bottom: 8),
                            child: Text(
                              header,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: textDark,
                              ),
                            ),
                          ),
                          ...items.map((tx) {
                            final isIncome = tx.type == 'income';
                            final catColor = parseHexColor(tx.categoryColor,
                                isIncome ? incomeColor : expenseColor);
                            final title = isIncome
                                ? (tx.source == 'salary'
                                    ? s.salary
                                    : s.income)
                                : (tx.isShopping
                                    ? (bn ? 'বাজার / শপিং' : 'Shopping')
                                    : (tx.categoryLabel(bn).isNotEmpty
                                        ? tx.categoryLabel(bn)
                                        : tx.type));

                            final subParts = <String>[
                              if (tx.subcategoryLabel(bn) != null)
                                tx.subcategoryLabel(bn)!,
                              if (tx.items.isNotEmpty)
                                bn
                                    ? '${bnDigits(tx.items.length)}টি আইটেম (${tx.items.take(2).map((e) => e.itemName).join(', ')})'
                                    : '${tx.items.length} items',
                              if (tx.spentByName != null) tx.spentByName!,
                              if (tx.note != null && tx.note!.isNotEmpty)
                                tx.note!,
                            ];

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: borderLight),
                              ),
                              child: ListTile(
                                onTap: () => _showTxDetails(tx, bn),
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
                                            : categoryIcon(tx.categoryIcon,
                                                tx.categoryName)),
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
                                subtitle: subParts.isNotEmpty
                                    ? Text(
                                        subParts.join(' • '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontSize: 12, color: textMuted),
                                      )
                                    : null,
                                trailing: Text(
                                  isIncome
                                      ? '+${taka(tx.amountPaisa)}'
                                      : '-${taka(tx.amountPaisa)}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        isIncome ? incomeColor : expenseColor,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
