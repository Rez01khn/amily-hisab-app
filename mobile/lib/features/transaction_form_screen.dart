import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

/// Income / expense / transfer / savings entry. Edit mode if [existing] given.
class TransactionFormScreen extends ConsumerStatefulWidget {
  final String type;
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
  int? _fundedById;
  int? _categoryId;
  int? _accountId;
  int? _fromId;
  int? _toId;
  String _source = 'salary';
  String _scope = 'shared';
  DateTime _date = DateTime.now();
  bool _busy = false;

  bool get _isTransfer => widget.type == 'transfer';
  bool get _isIncome => widget.type == 'income';

  @override
  void initState() {
    super.initState();
    final t = widget.existing;
    if (t != null) {
      _amount.text = paisaToInput(t.amountPaisa.abs());
      _payee.text = t.payee ?? '';
      _note.text = t.note ?? '';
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

  Future<void> _save() async {
    final paisa = takaToPaisa(_amount.text);
    if (paisa <= 0) {
      showError(context, 'Sothik amount din.');
      return;
    }
    setState(() => _busy = true);
    final payload = <String, dynamic>{
      'type': widget.type,
      'amount_paisa': paisa,
      'category_id': _isTransfer ? null : _categoryId,
      'account_id': _isTransfer ? null : _accountId,
      'from_account_id': _isTransfer ? _fromId : null,
      'to_account_id': _isTransfer ? _toId : null,
      'spent_by_member_id': _spentById,
      'funded_by_member_id': _fundedById,
      'payee': _payee.text.trim().isEmpty ? null : _payee.text.trim(),
      'source': _isIncome ? _source : null,
      'note': _note.text.trim().isEmpty ? null : _note.text.trim(),
      'scope': _scope,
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = ref.watch(banglaProvider);
    final members = ref.watch(membersProvider).value ?? <Member>[];
    final accounts = ref.watch(accountsProvider).value ?? <Account>[];
    final categories = ref.watch(categoriesProvider).value ?? <Category>[];
    _spentById ??= members.isNotEmpty ? members.first.id : null;
    _accountId ??= accounts.isNotEmpty ? accounts.first.id : null;
    _fromId ??= accounts.isNotEmpty ? accounts.first.id : null;
    _toId ??= accounts.length > 1 ? accounts[1].id : _fromId;

    final title = switch (widget.type) {
      'income' => s.addIncome,
      'expense' => s.addExpense,
      'transfer' => s.transfer,
      'savings' => s.addSavings,
      _ => 'Entry',
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        TextField(controller: _amount, keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: s.amount, prefixText: '৳ ',
                border: const OutlineInputBorder())),
        const SizedBox(height: 14),
        DropdownButtonFormField<int>(
          value: _spentById,
          decoration: InputDecoration(
              labelText: _isIncome ? s.whoReceived : s.whoSpent,
              border: const OutlineInputBorder()),
          items: members.map((m) => DropdownMenuItem(value: m.id,
              child: Text('${m.name} (${m.relationLabel})'))).toList(),
          onChanged: (v) => setState(() { _spentById = v; _fundedById = null; }),
        ),
        if (widget.type == 'expense') ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<int?>(
            value: _fundedById,
            decoration: InputDecoration(labelText: s.whoseMoney,
                helperText: 'Na dile system nijei thik kore nibe (non-earning hole tar funder)',
                border: const OutlineInputBorder()),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Auto (system thik korbe)')),
              ...members.map((m) => DropdownMenuItem<int?>(value: m.id,
                  child: Text('${m.name} (${m.relationLabel})'))),
            ],
            onChanged: (v) => setState(() => _fundedById = v),
          ),
        ],
        if (_isIncome) ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            value: _source,
            decoration: const InputDecoration(labelText: 'Source', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: 'salary', child: Text('Salary')),
              DropdownMenuItem(value: 'bonus', child: Text('Bonus')),
              DropdownMenuItem(value: 'extra', child: Text('Extra income')),
              DropdownMenuItem(value: 'other', child: Text('Other')),
            ],
            onChanged: (v) => setState(() => _source = v!),
          ),
        ],
        if (!_isTransfer) ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<int?>(
            value: _categoryId,
            decoration: InputDecoration(labelText: s.category, border: const OutlineInputBorder()),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('—')),
              ...categories.map((c) => DropdownMenuItem<int?>(
                  value: c.id, child: Text(c.label(bn)))),
            ],
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            value: _accountId,
            decoration: InputDecoration(labelText: s.account, border: const OutlineInputBorder()),
            items: accounts.map((a) => DropdownMenuItem(value: a.id,
                child: Text('${a.name} (${taka(a.balancePaisa)})'))).toList(),
            onChanged: (v) => setState(() => _accountId = v),
          ),
        ] else ...[
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            value: _fromId,
            decoration: const InputDecoration(labelText: 'Kon account theke', border: OutlineInputBorder()),
            items: accounts.map((a) => DropdownMenuItem(value: a.id,
                child: Text('${a.name} (${taka(a.balancePaisa)})'))).toList(),
            onChanged: (v) => setState(() => _fromId = v),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            value: _toId,
            decoration: const InputDecoration(labelText: 'Kon account e', border: OutlineInputBorder()),
            items: accounts.map((a) => DropdownMenuItem(value: a.id,
                child: Text('${a.name} (${taka(a.balancePaisa)})'))).toList(),
            onChanged: (v) => setState(() => _toId = v),
          ),
        ],
        const SizedBox(height: 14),
        TextField(controller: _payee,
            decoration: InputDecoration(labelText: s.where, border: const OutlineInputBorder())),
        const SizedBox(height: 14),
        TextField(controller: _note,
            decoration: InputDecoration(labelText: s.why, border: const OutlineInputBorder())),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'shared', label: Text(s.shared)),
              ButtonSegment(value: 'personal', label: Text(s.personal)),
            ],
            selected: {_scope},
            onSelectionChanged: (v) => setState(() => _scope = v.first),
          )),
        ]),
        const SizedBox(height: 14),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.calendar_today),
          title: Text(DateFormat('dd MMM yyyy').format(_date)),
          trailing: const Icon(Icons.edit),
          onTap: () async {
            final picked = await showDatePicker(
              context: context, initialDate: _date,
              firstDate: DateTime(2020), lastDate: DateTime(2100));
            if (picked != null) setState(() => _date = picked);
          },
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _save,
            child: Text(_busy ? '...' : s.save)),
      ]),
    );
  }
}
