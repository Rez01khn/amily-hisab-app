import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

/// Easy entry screens (mockup): amount first, chips/grid, defaults auto.
/// Income: amount + source chip + ke pelo + account chip. Category/payee/scope nai.
/// Expense: amount + category grid + ke khoroch korlo + kar taka + account.
/// Transfer/Savings: amount + account chips. Note sob jaygay optional, collapsed.
class TransactionFormScreen extends ConsumerStatefulWidget {
  final String type; // income|expense|transfer|savings
  final Tx? existing;
  const TransactionFormScreen({super.key, required this.type, this.existing});
  @override
  ConsumerState<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _amount = TextEditingController();
  final _payee = TextEditingController();
  final _note = TextEditingController();
  int? _spentById;
  int? _fundedById; // null = auto (system funded_by logic)
  int? _categoryId;
  int? _accountId;
  int? _fromId;
  int? _toId;
  String _source = 'salary';
  String _scope = 'shared';
  DateTime _date = DateTime.now();
  bool _busy = false;
  bool _noteOpen = false;
  bool _defaultsApplied = false;

  bool get _isTransfer => widget.type == 'transfer';
  bool get _isIncome => widget.type == 'income';
  bool get _isExpense => widget.type == 'expense';
  bool get _isSavings => widget.type == 'savings';

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    if (t != null) {
      _amount.text = paisaToInput(t.amountPaisa.abs());
      _payee.text = t.payee ?? '';
      _note.text = t.note ?? '';
      _noteOpen = _payee.text.isNotEmpty || _note.text.isNotEmpty;
      _spentById = t.spentById;
      _fundedById = t.fundedById;
      _categoryId = t.categoryId;
      _accountId = t.accountId;
      _fromId = t.fromAccountId;
      _toId = t.toAccountId;
      _source = t.source ?? 'salary';
      _scope = t.scope;
      _date = DateTime.parse(t.date);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _payee.dispose();
    _note.dispose();
    super.dispose();
  }

  int? get _myMemberId {
    final me = ref.read(meProvider).value;
    final fam = me?['family'] as Map?;
    final my = fam?['my_member'] as Map?;
    return my?['member_id'] as int?;
  }

  void _applyDefaults(List<Member> members, List<Account> accounts) {
    if (_defaultsApplied) return;
    if (members.isEmpty && accounts.isEmpty) return;
    _defaultsApplied = true;
    final myId = _myMemberId;
    _spentById ??= (myId != null && members.any((m) => m.id == myId))
        ? myId
        : (members.isNotEmpty ? members.first.id : null);
    // Account default: nijer account age, na hole prothom ta.
    Account? preferred;
    for (final a in accounts) {
      if (a.ownerId == _spentById) { preferred = a; break; }
    }
    preferred ??= accounts.isNotEmpty ? accounts.first : null;
    _accountId ??= preferred?.id;
    _fromId ??= preferred?.id;
    _toId ??= accounts.length > 1
        ? accounts.firstWhere((a) => a.id != _fromId, orElse: () => accounts.first).id
        : _fromId;
  }

  Future<void> _save() async {
    final s = ref.read(stringsProvider);
    final paisa = takaToPaisa(_amount.text);
    if (paisa <= 0) {
      showError(context, s.bn ? 'সঠিক টাকার পরিমাণ দাও।' : 'Enter a valid amount.');
      return;
    }
    if (_isExpense && _categoryId == null) {
      showError(context, s.bn ? 'ক্যাটাগরি বেছে নাও।' : 'Pick a category.');
      return;
    }
    if (_isTransfer && _fromId == _toId) {
      showError(context, s.bn ? 'দুইটা আলাদা অ্যাকাউন্ট বেছে নাও।' : 'Pick two different accounts.');
      return;
    }
    setState(() => _busy = true);
    final payload = <String, dynamic>{
      'type': widget.type,
      'amount_paisa': paisa,
      // Income e category nai; savings edit e purano category thakle rekhe dao.
      'category_id': _isExpense ? _categoryId : (_isSavings ? _categoryId : null),
      'account_id': _isTransfer ? null : _accountId,
      'from_account_id': _isTransfer ? _fromId : null,
      'to_account_id': _isTransfer ? _toId : null,
      'spent_by_member_id': _spentById,
      'funded_by_member_id': _isExpense ? _fundedById : null,
      'payee': _isIncome || _payee.text.trim().isEmpty ? null : _payee.text.trim(),
      'source': _isIncome ? _source : null,
      'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
      'scope': _isExpense ? _scope : 'shared',
      'transaction_date': DateFormat('yyyy-MM-dd').format(_date),
    };
    try {
      final api = ref.read(apiProvider);
      if (widget.existing == null) {
        payload['client_uuid'] = const Uuid().v4(); // double submit atkabe
        await api.dio.post('/transactions', data: payload);
      } else {
        await api.dio.patch('/transactions/${widget.existing!.id}', data: payload);
      }
      refreshHisab(ref);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------- chhoto widget gula ----------

  Widget _bigAmount(String question) {
    return Column(children: [
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD8E2DE), width: 1.5),
        ),
        child: TextField(
          controller: _amount,
          autofocus: widget.existing == null,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Color(0xFF16302A)),
          decoration: const InputDecoration(
            prefixText: '৳ ',
            prefixStyle: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF16302A)),
            hintText: '0',
            border: InputBorder.none,
          ),
        ),
      ),
      const SizedBox(height: 8),
      Text(question, style: const TextStyle(color: Colors.grey, fontSize: 15)),
      const SizedBox(height: 20),
    ]);
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap, {IconData? icon}) {
    return ChoiceChip(
      avatar: icon != null
          ? Icon(icon, size: 17, color: selected ? Colors.white : tealDark)
          : null,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: tealMain,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? tealMain : const Color(0xFFD8E2DE)),
      labelStyle: TextStyle(
          color: selected ? Colors.white : const Color(0xFF16302A),
          fontWeight: FontWeight.w600),
      onSelected: (_) => onTap(),
    );
  }

  Widget _memberChips(List<Member> members, int? selectedId, ValueChanged<int> onPick) {
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final m in members)
        _chip('${m.name} (${m.relationLabel})', selectedId == m.id,
            () => setState(() => onPick(m.id))),
    ]);
  }

  Widget _accountChips(List<Account> accounts, int? selectedId, ValueChanged<int> onPick) {
    if (accounts.isEmpty) {
      final s = ref.read(stringsProvider);
      return Text(s.bn
          ? 'কোনো অ্যাকাউন্ট নেই। আরও ট্যাব থেকে অ্যাকাউন্ট যোগ করো।'
          : 'No accounts yet. Add one from the More tab.');
    }
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final a in accounts)
        _chip('${a.name} • ${taka(a.balancePaisa)}', selectedId == a.id,
            () => setState(() => onPick(a.id)), icon: accountIcon(a.type)),
    ]);
  }

  Widget _dateRow() {
    final s = ref.watch(stringsProvider);
    final isToday = DateFormat('yyyy-MM-dd').format(_date) ==
        DateFormat('yyyy-MM-dd').format(DateTime.now());
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.calendar_month_outlined, color: tealDark),
      title: Text(isToday ? '${s.today} • ${dateLabel(_date, bn: s.bn)}' : dateLabel(_date, bn: s.bn)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final picked = await showDatePicker(
          context: context, initialDate: _date,
          firstDate: DateTime(2020), lastDate: DateTime(2100));
        if (picked != null) setState(() => _date = picked);
      },
    );
  }

  Widget _noteSection({required bool showPayee}) {
    final s = ref.watch(stringsProvider);
    if (!_noteOpen) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => setState(() => _noteOpen = true),
          icon: const Icon(Icons.edit_note_outlined, size: 19),
          label: Text(s.noteOptional),
        ),
      );
    }
    return Column(children: [
      if (showPayee) ...[
        TextField(controller: _payee,
            decoration: InputDecoration(labelText: s.where, border: const OutlineInputBorder())),
        const SizedBox(height: 12),
      ],
      TextField(controller: _note,
          decoration: InputDecoration(labelText: s.why, border: const OutlineInputBorder())),
    ]);
  }

  Widget _saveButton(String label) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: _busy ? null : _save,
        style: FilledButton.styleFrom(
          backgroundColor: tealMain,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        child: Text(_busy ? '...' : label),
      ),
    );
  }

  /// Ager salary thakle ek-tap repeat chip (existing history data thekei).
  Widget _salaryRepeatChip() {
    if (!_isIncome || widget.existing != null) return const SizedBox.shrink();
    final s = ref.watch(stringsProvider);
    final prev = ref.watch(transactionsProvider('${shiftMonth(currentMonth(), -1)}|income|')).value;
    final cur = ref.watch(transactionsProvider('${currentMonth()}|income|')).value;
    Tx? last;
    for (final list in [cur, prev]) {
      if (list == null) continue;
      for (final tx in list) {
        if (tx.source == 'salary' && (_spentById == null || tx.spentById == _spentById)) {
          last = tx;
          break;
        }
      }
      if (last != null) break;
    }
    if (last == null) return const SizedBox.shrink();
    final tx = last;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Center(
        child: ActionChip(
          avatar: const Icon(Icons.replay, size: 17, color: tealDark),
          label: Text(s.lastSalaryAgain(taka(tx.amountPaisa))),
          backgroundColor: mintBg,
          side: BorderSide.none,
          onPressed: () => setState(() {
            _amount.text = paisaToInput(tx.amountPaisa);
            _source = 'salary';
            if (tx.accountId != null) _accountId = tx.accountId;
            if (tx.spentById != null) _spentById = tx.spentById;
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = ref.watch(banglaProvider);
    final members = ref.watch(membersProvider).value ?? <Member>[];
    final accounts = ref.watch(accountsProvider).value ?? <Account>[];
    final categories = ref.watch(categoriesProvider).value ?? <Category>[];
    _applyDefaults(members, accounts);

    final title = switch (widget.type) {
      'income' => s.addIncome,
      'expense' => s.addExpense,
      'transfer' => s.transfer,
      'savings' => s.addSavings,
      _ => s.history,
    };
    final question = switch (widget.type) {
      'income' => s.howMuchIncome,
      'expense' => s.howMuchExpense,
      'transfer' => s.howMuchTransfer,
      _ => s.howMuchSavings,
    };

    final earningMembers = members.where((m) => m.isEarning).toList();
    final spentMember = members.where((m) => m.id == _spentById).firstOrNull;
    final autoFunderName = spentMember == null
        ? null
        : (spentMember.isEarning ? spentMember.name : (spentMember.fundedByName ?? spentMember.name));

    return Scaffold(
      appBar: AppBar(title: Text(title), centerTitle: true),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: [
        _bigAmount(question),
        _salaryRepeatChip(),

        if (_isIncome) ...[
          _label(s.bn ? 'কিসের আয়?' : 'Income type'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _chip(s.salary, _source == 'salary', () => setState(() => _source = 'salary'),
                icon: Icons.work_outline),
            _chip(s.bonus, _source == 'bonus', () => setState(() => _source = 'bonus'),
                icon: Icons.card_giftcard_outlined),
            _chip(s.extraIncome, _source == 'extra', () => setState(() => _source = 'extra'),
                icon: Icons.trending_up),
            _chip(s.other, _source == 'other', () => setState(() => _source = 'other'),
                icon: Icons.more_horiz),
          ]),
          const SizedBox(height: 20),
          _label(s.whoReceived),
          if (earningMembers.length > 1)
            _memberChips(earningMembers, _spentById, (id) => _spentById = id)
          else if (spentMember != null)
            Row(children: [
              AvatarInitial(spentMember.name, earning: spentMember.isEarning, radius: 16),
              const SizedBox(width: 8),
              Text('${spentMember.name} (${spentMember.relationLabel})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ]),
          const SizedBox(height: 20),
          _label(s.bn ? 'কোথায় ঢুকলো?' : 'Received in'),
          _accountChips(accounts, _accountId, (id) => _accountId = id),
        ],

        if (_isExpense) ...[
          _label(s.category),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10,
              childAspectRatio: 0.95),
            itemCount: categories.length,
            itemBuilder: (context, i) {
              final c = categories[i];
              final selected = _categoryId == c.id;
              return InkWell(
                onTap: () => setState(() => _categoryId = c.id),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: selected ? tealMain : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: selected ? tealMain : const Color(0xFFD8E2DE)),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(categoryIcon(c.icon, c.name), size: 28,
                        color: selected ? Colors.white : tealDark),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(c.label(bn), textAlign: TextAlign.center,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: selected ? Colors.white : const Color(0xFF16302A),
                              fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                  ]),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          _label(s.whoSpent),
          _memberChips(members, _spentById, (id) {
            _spentById = id;
            _fundedById = null; // auto te fire jao
          }),
          const SizedBox(height: 20),
          _label(s.whoseMoney),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _chip(autoFunderName != null ? '${s.auto} ($autoFunderName)' : s.auto,
                _fundedById == null, () => setState(() => _fundedById = null),
                icon: Icons.auto_awesome_outlined),
            for (final m in members)
              _chip(m.name, _fundedById == m.id, () => setState(() => _fundedById = m.id)),
          ]),
          const SizedBox(height: 20),
          _label(s.bn ? 'কোন অ্যাকাউন্ট থেকে?' : 'Paid from'),
          _accountChips(accounts, _accountId, (id) => _accountId = id),
          const SizedBox(height: 16),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'shared', label: Text(s.shared)),
              ButtonSegment(value: 'personal', label: Text(s.personal)),
            ],
            selected: {_scope},
            onSelectionChanged: (v) => setState(() => _scope = v.first),
          ),
        ],

        if (_isTransfer) ...[
          _label(s.fromAccount),
          _accountChips(accounts, _fromId, (id) => _fromId = id),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Center(child: Icon(Icons.arrow_downward, color: tealMain)),
          ),
          _label(s.toAccount),
          _accountChips(accounts, _toId, (id) => _toId = id),
        ],

        if (_isSavings) ...[
          _label(s.bn ? 'কোন অ্যাকাউন্ট থেকে সঞ্চয়ে যাবে?' : 'Save from account'),
          _accountChips(accounts, _accountId, (id) => _accountId = id),
        ],

        const SizedBox(height: 8),
        _dateRow(),
        _noteSection(showPayee: _isExpense),
        const SizedBox(height: 20),
        _saveButton(_isIncome ? s.saveIncome : (_isExpense ? s.saveExpense : s.save)),
      ]),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
