import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import '../widgets/illustrations.dart';
import 'success_screen.dart';

const _shoppingUnits = ['কেজি', 'গ্রাম', 'পিস', 'প্যাকেট', 'লিটার', 'ডজন'];

class _ShoppingItemDraft {
  final TextEditingController name;
  final TextEditingController qty;
  final TextEditingController unitPrice;
  int? categoryId;
  int? subcategoryId;
  String unit;

  _ShoppingItemDraft({
    String nameText = '',
    String qtyText = '1',
    String unitPriceText = '',
    this.categoryId,
    this.subcategoryId,
    this.unit = 'পিস',
  })  : name = TextEditingController(text: nameText),
        qty = TextEditingController(text: qtyText),
        unitPrice = TextEditingController(text: unitPriceText);

  double get qtyNum => double.tryParse(qty.text.trim()) ?? 0;
  int get unitPricePaisa => takaToPaisa(unitPrice.text);
  int get totalPaisa => (qtyNum * unitPricePaisa).round();

  void dispose() {
    name.dispose();
    qty.dispose();
    unitPrice.dispose();
  }
}

/// Add Income / Add Expense (Single & Multi-item Shopping) / Transfer / Savings.
class TransactionFormScreen extends ConsumerStatefulWidget {
  final String type; // income|expense|transfer|savings
  final Tx? existing;
  const TransactionFormScreen({super.key, required this.type, this.existing});
  @override
  ConsumerState<TransactionFormScreen> createState() =>
      _TransactionFormScreenState();
}

class _TransactionFormScreenState extends ConsumerState<TransactionFormScreen> {
  final _amount = TextEditingController();
  final _payee = TextEditingController();
  final _note = TextEditingController();
  int? _spentById;
  int? _fundedById;
  int? _categoryId;
  int? _subcategoryId;
  int? _accountId;
  int? _fromId;
  int? _toId;
  String _source = 'salary';
  String _scope = 'shared';
  DateTime _date = DateTime.now();
  String _rentMonth = currentMonth();
  int _expenseStep = 0; // 0 = Main Category, 1 = Subcategory, 2 = Form
  bool _shoppingMode = false;
  final List<_ShoppingItemDraft> _items = [_ShoppingItemDraft()];
  String? _receiptBase64;
  String? _receiptFileName;
  bool _busy = false;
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
      _spentById = t.spentById;
      _fundedById = t.fundedById;
      _categoryId = t.categoryId;
      _subcategoryId = t.subcategoryId;
      _accountId = t.accountId;
      _fromId = t.fromAccountId;
      _toId = t.toAccountId;
      _source = t.source ?? 'salary';
      _scope = t.scope;
      _date = DateTime.parse(t.date);
      if (t.meta != null && t.meta!['rent_month'] is String) {
        _rentMonth = t.meta!['rent_month'] as String;
      }
      _expenseStep = 2; // Editing jumps straight to form
      _shoppingMode = t.isShopping;
      if (t.items.isNotEmpty) {
        for (final r in _items) {
          r.dispose();
        }
        _items.clear();
        for (final it in t.items) {
          _items.add(_ShoppingItemDraft(
            nameText: it.itemName,
            qtyText: it.quantity == it.quantity.roundToDouble()
                ? '${it.quantity.toInt()}'
                : '${it.quantity}',
            unitPriceText: paisaToInput(it.unitPricePaisa),
            categoryId: it.categoryId,
            subcategoryId: it.subcategoryId,
            unit: _shoppingUnits.contains(it.unit) ? it.unit! : 'পিস',
          ));
        }
      }
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _payee.dispose();
    _note.dispose();
    for (final r in _items) {
      r.dispose();
    }
    super.dispose();
  }

  int? get _myMemberId {
    final me = ref.read(meProvider).value;
    final fam = me?['family'] as Map?;
    final my = fam?['my_member'] as Map?;
    return my?['member_id'] as int?;
  }

  void _applyDefaults(
    List<Member> members,
    List<Account> accounts,
    List<Category> categories,
  ) {
    if (_defaultsApplied) return;
    if (members.isEmpty && accounts.isEmpty && categories.isEmpty) return;
    _defaultsApplied = true;
    final myId = _myMemberId;
    _spentById ??= (myId != null && members.any((m) => m.id == myId))
        ? myId
        : (members.isNotEmpty ? members.first.id : null);
    Account? preferred;
    for (final a in accounts) {
      if (a.ownerId == _spentById) {
        preferred = a;
        break;
      }
    }
    preferred ??= accounts.isNotEmpty ? accounts.first : null;
    _accountId ??= preferred?.id;
    _fromId ??= preferred?.id;
    _toId ??= accounts.length > 1
        ? accounts
            .firstWhere((a) => a.id != _fromId, orElse: () => accounts.first)
            .id
        : _fromId;
    final activeCats = categories.where((c) => c.isActive).toList();
    if (_isExpense && _categoryId == null && activeCats.isNotEmpty && widget.existing != null) {
      _categoryId = activeCats.first.id;
    }
    for (final item in _items) {
      item.categoryId ??= activeCats.isNotEmpty ? activeCats.first.id : null;
    }
  }

  bool _isItemCat(Category? c, Subcategory? sub) {
    if (c == null) return false;
    final sn = sub?.name.toLowerCase() ?? '';
    if (sn.contains('restaurant') || sn.contains('fast food')) return false;
    final n = c.name.toLowerCase();
    return n.contains('food') ||
        n.contains('grocery') ||
        n.contains('household') ||
        n.contains('cleaning') ||
        n.contains('clothing') ||
        (c.nameBn?.contains('বাজার') ?? false) ||
        (c.nameBn?.contains('পরিষ্কার') ?? false) ||
        (c.nameBn?.contains('পোশাক') ?? false);
  }

  bool _isRentSub(Subcategory? sub) {
    if (sub == null) return false;
    final n = sub.name.toLowerCase();
    return n.contains('rent') || (sub.nameBn?.contains('ভাড়া') ?? false) || (sub.nameBn?.contains('ভাড়া') ?? false);
  }

  List<String> _rentMonthOptions() {
    final now = currentMonth();
    return List.generate(12, (i) => shiftMonth(now, i - 5));
  }

  int get _shoppingTotalPaisa =>
      _items.fold(0, (sum, item) => sum + item.totalPaisa);

  Future<void> _pickReceipt() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        imageQuality: 75,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _receiptBase64 = base64Encode(bytes);
        _receiptFileName = picked.name;
      });
    } catch (e) {
      if (mounted) showError(context, '$e');
    }
  }

  Future<void> _save(List<Category> categories) async {
    final s = ref.read(stringsProvider);
    final bn = s.bn;

    if (_isIncome && _source == 'other' && _note.text.trim().isEmpty) {
      showError(
        context,
        bn
            ? 'অন্যান্য নির্বাচন করলে বিবরণ লেখা আবশ্যক।'
            : 'Please enter a description for Other income.',
      );
      return;
    }

    int paisa;
    List<Map<String, dynamic>>? itemsPayload;
    Map<String, dynamic>? meta;
    String? autoNote = _note.text.trim().isEmpty ? null : _note.text.trim();

    final selectedCategory =
        categories.where((c) => c.id == _categoryId).firstOrNull;
    final selectedSub = selectedCategory?.subcategories
        .where((s) => s.id == _subcategoryId)
        .firstOrNull;
    final isItemMode = _isExpense &&
        !_shoppingMode &&
        _isItemCat(selectedCategory, selectedSub);
    final isRentMode =
        _isExpense && !_shoppingMode && _isRentSub(selectedSub);

    if (_isExpense && _shoppingMode) {
      itemsPayload = [];
      for (final r in _items) {
        final name = r.name.text.trim();
        if (name.isEmpty) continue;
        if (r.categoryId == null) {
          showError(
            context,
            bn
                ? 'প্রতিটি আইটেমের ক্যাটাগরি নির্বাচন করুন।'
                : 'Pick category for every item.',
          );
          return;
        }
        if (r.qtyNum <= 0 || r.unitPricePaisa < 0) {
          showError(
            context,
            bn ? 'সঠিক পরিমাণ ও দাম দিন।' : 'Enter valid quantity and price.',
          );
          return;
        }
        itemsPayload.add({
          'item_name': name,
          'category_id': r.categoryId,
          'subcategory_id': r.subcategoryId,
          'quantity': r.qtyNum,
          'unit': r.unit,
          'unit_price_paisa': r.unitPricePaisa,
          'total_price_paisa': r.totalPaisa,
        });
      }
      if (itemsPayload.isEmpty) {
        showError(
          context,
          bn ? 'কমপক্ষে একটি আইটেম যোগ করুন।' : 'Add at least one item.',
        );
        return;
      }
      paisa = _shoppingTotalPaisa;
      if (paisa <= 0) {
        showError(
          context,
          bn
              ? 'আইটেমের মোট টাকা ০ এর বেশি হতে হবে।'
              : 'Total must be greater than 0.',
        );
        return;
      }
    } else if (isItemMode) {
      itemsPayload = [];
      var sumPaisa = 0;
      final noteParts = <String>[];
      for (final r in _items) {
        final name = r.name.text.trim();
        final itemTotal = takaToPaisa(r.unitPrice.text);
        if (name.isEmpty && itemTotal <= 0) continue;
        if (name.isEmpty) {
          showError(
            context,
            bn ? 'আইটেমের নাম লিখুন।' : 'Enter item name.',
          );
          return;
        }
        if (itemTotal <= 0) {
          showError(
            context,
            bn ? 'আইটেমের দাম লিখুন।' : 'Enter item price.',
          );
          return;
        }
        final q = r.qtyNum > 0 ? r.qtyNum : 1.0;
        final unitP = (itemTotal / q).round();
        sumPaisa += itemTotal;
        itemsPayload.add({
          'item_name': name,
          'category_id': _categoryId,
          'subcategory_id': _subcategoryId,
          'quantity': q,
          'unit': r.unit,
          'unit_price_paisa': unitP,
          'total_price_paisa': itemTotal,
        });
        final qStr = q == q.roundToDouble() ? '${q.toInt()}' : '$q';
        noteParts.add('$name $qStr ${r.unit} (${taka(itemTotal)})');
      }
      if (itemsPayload.isEmpty) {
        showError(
          context,
          bn ? 'কমপক্ষে একটি আইটেম ও দাম দিন।' : 'Add at least one item and price.',
        );
        return;
      }
      paisa = sumPaisa;
      autoNote ??= noteParts.join(', ');
    } else {
      paisa = takaToPaisa(_amount.text);
      if (paisa <= 0) {
        showError(
          context,
          bn ? 'সঠিক টাকার পরিমাণ দাও।' : 'Enter a valid amount.',
        );
        return;
      }
      if (_isExpense && _categoryId == null) {
        showError(
          context,
          bn ? 'খরচের ধরন নির্বাচন করো।' : 'Pick a category.',
        );
        return;
      }
      if (isRentMode) {
        meta = {'rent_month': _rentMonth};
        autoNote ??= '${bn ? 'মাস' : 'Month'}: ${monthLabel(_rentMonth, bn: bn)}';
      }
    }

    if (_isTransfer && _fromId == _toId) {
      showError(
        context,
        bn
            ? 'দুইটা আলাদা অ্যাকাউন্ট বেছে নাও।'
            : 'Pick two different accounts.',
      );
      return;
    }

    setState(() => _busy = true);
    final payload = <String, dynamic>{
      'type': widget.type,
      'amount_paisa': paisa,
      'category_id': _isExpense
          ? (_shoppingMode ? itemsPayload?.first['category_id'] : _categoryId)
          : (_isSavings ? _categoryId : null),
      'subcategory_id': _isExpense && !_shoppingMode ? _subcategoryId : null,
      'account_id': _isTransfer ? null : _accountId,
      'from_account_id': _isTransfer ? _fromId : null,
      'to_account_id': _isTransfer ? _toId : null,
      'spent_by_member_id': _spentById,
      'funded_by_member_id': _isExpense ? _fundedById : null,
      'payee':
          _isIncome || _payee.text.trim().isEmpty ? null : _payee.text.trim(),
      'source': _isIncome ? _source : null,
      'note': autoNote,
      if (meta != null) 'meta': meta,
      'scope': _isExpense ? _scope : 'shared',
      'is_shopping': _isExpense && _shoppingMode,
      if (_receiptBase64 != null) 'receipt_base64': _receiptBase64,
      if (itemsPayload != null) 'items': itemsPayload,
      'transaction_date': DateFormat('yyyy-MM-dd').format(_date),
    };

    try {
      final api = ref.read(apiProvider);
      if (widget.existing == null) {
        payload['client_uuid'] = const Uuid().v4();
        await api.dio.post('/transactions', data: payload);
      } else {
        await api.dio.patch(
          '/transactions/${widget.existing!.id}',
          data: payload,
        );
      }
      refreshHisab(ref);
      if (!mounted) return;
      if (widget.existing == null) {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const SuccessScreen()),
        );
      } else {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = s.bn;
    final members = ref.watch(membersProvider).value ?? <Member>[];
    final accounts = ref.watch(accountsProvider).value ?? <Account>[];
    final categories = (ref.watch(categoriesProvider).value ?? <Category>[])
        .where((c) => c.isActive && !c.isArchived)
        .toList();
    _applyDefaults(members, accounts, categories);

    final selectedCategory =
        categories.where((c) => c.id == _categoryId).firstOrNull;
    final subcategories = (selectedCategory?.subcategories ?? const <Subcategory>[])
        .where((sub) => sub.isActive && !sub.isArchived)
        .toList();
    final selectedSub =
        subcategories.where((s) => s.id == _subcategoryId).firstOrNull;
    final isItemMode = _isExpense &&
        !_shoppingMode &&
        _isItemCat(selectedCategory, selectedSub);
    final isRentMode =
        _isExpense && !_shoppingMode && _isRentSub(selectedSub);

    final baseBg = _isExpense ? const Color(0xFFFDF4F4) : appBg;
    final leafBg =
        _isExpense ? const Color(0xFFF7DADA) : const Color(0xFFD5EDE3);
    final amountBg = _isExpense ? pinkBg : const Color(0xFFE2F3EC);
    final title = switch (widget.type) {
      'income' => bn ? 'আয় যোগ করুন' : s.addIncome,
      'expense' => bn ? 'খরচ যোগ করুন' : s.addExpense,
      'transfer' => s.transfer,
      'savings' => s.addSavings,
      _ => s.history,
    };

    final spentMember = members.where((m) => m.id == _spentById).firstOrNull;
    final autoFunderName = spentMember == null
        ? null
        : (spentMember.isEarning
            ? spentMember.name
            : (spentMember.fundedByName ?? spentMember.name));

    return Scaffold(
      body: BotanicalBackground(
        baseColor: baseBg,
        leafColor: leafBg,
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.chevron_left,
                          size: 30, color: textDark),
                      onPressed: () {
                        if (_isExpense &&
                            widget.existing == null &&
                            _expenseStep > 0) {
                          setState(() {
                            if (_expenseStep == 2 &&
                                !_shoppingMode &&
                                subcategories.isNotEmpty) {
                              _expenseStep = 1;
                            } else {
                              _shoppingMode = false;
                              _expenseStep = 0;
                            }
                          });
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                    Expanded(
                      child: Text(
                        _isExpense && _expenseStep == 1 && selectedCategory != null
                            ? selectedCategory.label(bn)
                            : title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                    ),
                    if (_isExpense)
                      IconButton(
                        tooltip: bn ? 'ক্যাটাগরি ম্যানেজ' : 'Manage categories',
                        icon: const Icon(Icons.tune, color: textDark),
                        onPressed: () => context.push('/categories'),
                      )
                    else
                      const SizedBox(width: 48),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
                  children: [
                    // EXPENSE STEP 1: Main Category Selection
                    if (_isExpense && _expenseStep == 0) ...[
                      _sectionTitle(bn
                          ? 'খরচের প্রধান বিভাগ নির্বাচন করুন'
                          : 'Select main category'),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: 1.05,
                        ),
                        itemCount: categories.length,
                        itemBuilder: (context, i) {
                          final c = categories[i];
                          final col = parseHexColor(c.color);
                          final subs = c.subcategories
                              .where((s) => s.isActive && !s.isArchived)
                              .toList();
                          return InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () => setState(() {
                              _shoppingMode = false;
                              _categoryId = c.id;
                              _subcategoryId = null;
                              _expenseStep = subs.isNotEmpty ? 1 : 2;
                            }),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: borderLight),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: col.withOpacity(0.14),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      categoryIcon(c.icon, c.name),
                                      color: col,
                                      size: 22,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    c.label(bn),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      height: 1.15,
                                      fontWeight: FontWeight.w600,
                                      color: textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => setState(() {
                          _shoppingMode = true;
                          _expenseStep = 2;
                        }),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [tealDark, tealMain],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: Colors.white24,
                                child: Icon(Icons.shopping_cart_outlined,
                                    color: Colors.white),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      bn
                                          ? 'বাজার / শপিং (একাধিক আইটেম)'
                                          : 'Shopping (Multiple items)',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      bn
                                          ? 'মাছ, চাল, সাবান একসাথে যোগ করুন'
                                          : 'Add multiple items in one bill',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: Colors.white),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // EXPENSE STEP 2: Subcategory Selection
                    if (_isExpense && _expenseStep == 1) ...[
                      _sectionTitle(bn
                          ? 'বিস্তারিত খাত (সাব-ক্যাটাগরি) নির্বাচন করুন'
                          : 'Select subcategory'),
                      const SizedBox(height: 12),
                      for (final sub in subcategories)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderLight),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              radius: 18,
                              backgroundColor:
                                  parseHexColor(selectedCategory?.color)
                                      .withOpacity(0.14),
                              child: Icon(
                                categoryIcon(selectedCategory?.icon,
                                    selectedCategory?.name),
                                color: parseHexColor(selectedCategory?.color),
                                size: 18,
                              ),
                            ),
                            title: Text(
                              sub.label(bn),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: textDark,
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right,
                                color: textMuted),
                            onTap: () => setState(() {
                              _subcategoryId = sub.id;
                              _expenseStep = 2;
                            }),
                          ),
                        ),
                    ],

                    // EXPENSE STEP 3 (or Non-Expense)
                    if (!_isExpense || _expenseStep == 2) ...[
                      if (_isExpense && !_shoppingMode && selectedCategory != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderLight),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor:
                                    parseHexColor(selectedCategory.color)
                                        .withOpacity(0.14),
                                child: Icon(
                                  categoryIcon(selectedCategory.icon,
                                      selectedCategory.name),
                                  color: parseHexColor(selectedCategory.color),
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      selectedCategory.label(bn),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: textDark,
                                      ),
                                    ),
                                    if (_subcategoryId != null)
                                      Text(
                                        subcategories
                                                .where((s) =>
                                                    s.id == _subcategoryId)
                                                .firstOrNull
                                                ?.label(bn) ??
                                            '',
                                        style: const TextStyle(
                                            fontSize: 12, color: textMuted),
                                      ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () =>
                                    setState(() => _expenseStep = 0),
                                child: Text(bn ? 'পরিবর্তন' : 'Change'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                    // Non-expense top icon & big amount
                    if (!_isExpense) ...[
                      Center(
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: incomeColor,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isIncome
                                ? Icons.arrow_upward
                                : (_isTransfer
                                    ? Icons.swap_horiz
                                    : Icons.savings_outlined),
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 6),
                        decoration: BoxDecoration(
                          color: amountBg,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: TextField(
                          controller: _amount,
                          autofocus: widget.existing == null,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                          ),
                          decoration: const InputDecoration(
                            prefixText: '৳',
                            prefixStyle: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: textDark,
                            ),
                            hintText: '0.00',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Income Type cards
                    if (_isIncome) ...[
                      _sectionTitle(bn
                          ? 'আয়ের ধরন নির্বাচন করুন'
                          : 'Select income type'),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _incomeCard(
                            'salary',
                            bn ? 'বেতন' : s.salary,
                            Icons.work_outline,
                          ),
                          const SizedBox(width: 10),
                          _incomeCard(
                            'extra',
                            bn ? 'ব্যবসার আয়' : s.extraIncome,
                            Icons.trending_up,
                          ),
                          const SizedBox(width: 10),
                          _incomeCard(
                            'other',
                            bn ? 'অন্যান্য' : s.other,
                            Icons.more_horiz,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                    ],

                    // SINGLE EXPENSE MODE: Item-based (মাছ-মাংস, সাবান, ইত্যাদি) OR Rent OR General Amount
                    if (_isExpense && !_shoppingMode && isItemMode) ...[
                      Row(
                        children: [
                          Expanded(
                            child: _sectionTitle(bn
                                ? 'কী কিনলেন ও কত টাকা?'
                                : 'Item details & price'),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                setState(() => _items.add(_ShoppingItemDraft())),
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(bn ? 'আরও আইটেম' : 'Add item'),
                            style: TextButton.styleFrom(
                              foregroundColor: tealDark,
                              padding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (var i = 0; i < _items.length; i++)
                        _quickItemRow(i, selectedSub, bn),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: pinkBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              bn ? 'মোট খরচ' : 'Total amount',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: textDark,
                              ),
                            ),
                            Text(
                              taka(_items.fold<int>(
                                  0,
                                  (sum, r) =>
                                      sum + takaToPaisa(r.unitPrice.text))),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: expenseColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else if (_isExpense && !_shoppingMode && isRentMode) ...[
                      _sectionTitle(
                          bn ? 'কোন মাসের ভাড়া?' : 'Rent month'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderLight),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _rentMonthOptions().contains(_rentMonth)
                                ? _rentMonth
                                : _rentMonthOptions().first,
                            isExpanded: true,
                            icon: const Icon(Icons.keyboard_arrow_down,
                                color: textDark),
                            items: _rentMonthOptions()
                                .map((m) => DropdownMenuItem(
                                      value: m,
                                      child: Text(
                                        monthLabel(m, bn: bn),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: textDark,
                                        ),
                                      ),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _rentMonth = v);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _sectionTitle(
                          bn ? 'ভাড়ার পরিমাণ (৳)' : 'Rent amount (৳)'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: pinkBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TextField(
                          controller: _amount,
                          autofocus: widget.existing == null,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                          ),
                          decoration: const InputDecoration(
                            prefixText: '৳ ',
                            prefixStyle: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: textDark,
                            ),
                            hintText: '0.00',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else if (_isExpense && !_shoppingMode) ...[
                      _sectionTitle(
                          bn ? 'টাকার পরিমাণ (৳)' : 'Expense amount (৳)'),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 4),
                        decoration: BoxDecoration(
                          color: pinkBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TextField(
                          controller: _amount,
                          autofocus: widget.existing == null,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: textDark,
                          ),
                          decoration: const InputDecoration(
                            prefixText: '৳ ',
                            prefixStyle: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: textDark,
                            ),
                            hintText: '0.00',
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // MULTI-ITEM SHOPPING MODE
                    if (_isExpense && _shoppingMode) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [tealDark, tealMain],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bn ? 'মোট বাজার খরচ' : 'Total shopping',
                                  style: const TextStyle(
                                      color: Colors.white70, fontSize: 13),
                                ),
                                Text(
                                  bn
                                      ? '${bnDigits(_items.length)}টি আইটেম'
                                      : '${_items.length} items',
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 12),
                                ),
                              ],
                            ),
                            Text(
                              taka(_shoppingTotalPaisa),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _sectionTitle(bn
                                ? 'কেনাকাটার আইটেম তালিকা'
                                : 'Shopping items'),
                          ),
                          TextButton.icon(
                            onPressed: () => setState(() => _items.add(
                                  _ShoppingItemDraft(
                                    categoryId: categories.isNotEmpty
                                        ? categories.first.id
                                        : null,
                                  ),
                                )),
                            icon: const Icon(Icons.add, size: 18),
                            label: Text(bn ? 'আইটেম যোগ' : 'Add item'),
                            style: TextButton.styleFrom(
                              foregroundColor: tealDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (var i = 0; i < _items.length; i++)
                        _shoppingItemCard(i, categories, bn),
                      const SizedBox(height: 8),
                    ],

                    if (_isTransfer) ...[
                      _sectionTitle(s.fromAccount),
                      const SizedBox(height: 8),
                      _accountChips(
                          accounts, _fromId, (id) => _fromId = id),
                      const SizedBox(height: 14),
                      _sectionTitle(s.toAccount),
                      const SizedBox(height: 8),
                      _accountChips(accounts, _toId, (id) => _toId = id),
                      const SizedBox(height: 16),
                    ],

                    // Description / Note field
                    if (!_isIncome || _source == 'other') ...[
                      _sectionTitle(_isIncome
                          ? (bn ? 'বিবরণ *' : 'Description *')
                          : (bn ? 'বিবরণ / নোট (ঐচ্ছিক)' : 'Note (optional)')),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderLight),
                        ),
                        child: TextField(
                          controller: _note,
                          decoration: InputDecoration(
                            hintText: _isIncome
                                ? (bn
                                    ? 'কিসের আয়? (লিখতে হবে)'
                                    : 'Source of other income (required)')
                                : (bn
                                    ? 'যেমন: সাপ্তাহিক বাজার / দোকান'
                                    : 'e.g. Weekly grocery'),
                            hintStyle:
                                const TextStyle(color: textMuted, fontSize: 13),
                            prefixIcon: const Icon(Icons.description_outlined,
                                color: textMuted, size: 20),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Date field
                    _sectionTitle(s.date),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );
                        if (picked != null) setState(() => _date = picked);
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderLight),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_outlined,
                                size: 20, color: textDark),
                            const SizedBox(width: 12),
                            Text(
                              dateLabel(_date, bn: bn),
                              style: const TextStyle(
                                fontSize: 15,
                                color: textDark,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Family Member, Payment Method & Receipt (for Expense)
                    if (!_isTransfer) ...[
                      const SizedBox(height: 16),
                      _sectionTitle(
                          bn ? 'পেমেন্ট মেথড' : 'Payment method'),
                      const SizedBox(height: 8),
                      _accountChips(
                          accounts, _accountId, (id) => _accountId = id),
                    ],
                    if (_isExpense) ...[
                      const SizedBox(height: 16),
                      _sectionTitle(s.whoSpent),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final m in members)
                            _chip(
                              m.name,
                              _spentById == m.id,
                              () => setState(() {
                                _spentById = m.id;
                                _fundedById = null;
                              }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _sectionTitle(s.whoseMoney),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _chip(
                            autoFunderName != null
                                ? '${s.auto} ($autoFunderName)'
                                : s.auto,
                            _fundedById == null,
                            () => setState(() => _fundedById = null),
                          ),
                          for (final m in members)
                            _chip(
                              m.name,
                              _fundedById == m.id,
                              () => setState(() => _fundedById = m.id),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _sectionTitle(bn ? 'খরচের ধরন (শেয়ার্ড/ব্যক্তিগত)' : 'Scope'),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          _chip(s.shared, _scope == 'shared',
                              () => setState(() => _scope = 'shared')),
                          _chip(s.personal, _scope == 'personal',
                              () => setState(() => _scope = 'personal')),
                        ],
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _pickReceipt,
                        icon: const Icon(Icons.receipt_outlined),
                        label: Text(_receiptFileName != null
                            ? '${bn ? 'রসিদ যুক্ত হয়েছে' : 'Receipt'}: $_receiptFileName'
                            : (bn
                                ? 'রসিদ / মেমোর ছবি যোগ করুন (ঐচ্ছিক)'
                                : 'Attach receipt image (optional)')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tealDark,
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: borderLight),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                    ],
                  ],
                ),
              ),

              // Save button (shown on Step 3 or non-expense screens)
              if (!_isExpense || _expenseStep == 2)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 16),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _busy ? null : () => _save(categories),
                      style: FilledButton.styleFrom(
                        backgroundColor: tealDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: Text(
                        _busy ? '...' : (bn ? 'সংরক্ষণ করুন' : s.save),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickItemRow(int index, Subcategory? sub, bool bn) {
    final row = _items[index];
    final hint = sub != null && sub.nameBn != null
        ? (bn ? 'যেমন: ${sub.nameBn}' : 'Item name')
        : (bn ? 'আইটেমের নাম' : 'Item name');
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderLight),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: TextField(
              controller: row.name,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(fontSize: 12, color: textMuted),
                isDense: true,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              ),
            ),
          ),
          Container(width: 1, height: 24, color: borderLight),
          Expanded(
            flex: 2,
            child: TextField(
              controller: row.qty,
              textAlign: TextAlign.center,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: bn ? 'পরি.' : 'Qty',
                hintStyle: const TextStyle(fontSize: 12, color: textMuted),
                isDense: true,
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              ),
            ),
          ),
          Container(width: 1, height: 24, color: borderLight),
          Expanded(
            flex: 3,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: row.unit,
                isDense: true,
                isExpanded: true,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                items: _shoppingUnits
                    .map((u) => DropdownMenuItem(
                          value: u,
                          child: Text(u,
                              style: const TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => row.unit = v);
                },
              ),
            ),
          ),
          Container(width: 1, height: 24, color: borderLight),
          Expanded(
            flex: 3,
            child: TextField(
              controller: row.unitPrice,
              textAlign: TextAlign.right,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
              style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: expenseColor),
              decoration: const InputDecoration(
                hintText: '৳ দাম',
                hintStyle: TextStyle(fontSize: 12, color: textMuted),
                isDense: true,
                border: InputBorder.none,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              ),
            ),
          ),
          if (_items.length > 1)
            GestureDetector(
              onTap: () => setState(() => _items.removeAt(index).dispose()),
              child: const Padding(
                padding: EdgeInsets.only(left: 4),
                child: Icon(Icons.close, size: 16, color: textMuted),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) => Text(
        text,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.bold,
          color: textDark,
        ),
      );

  Widget _shoppingItemCard(
      int index, List<Category> categories, bool bn) {
    final row = _items[index];
    final cat = categories.where((c) => c.id == row.categoryId).firstOrNull;
    final subs = (cat?.subcategories ?? const <Subcategory>[])
        .where((s) => s.isActive && !s.isArchived)
        .toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderLight),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: mintBg,
                child: Text(
                  bn ? bnDigits(index + 1) : '${index + 1}',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: tealDark),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: row.name,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    hintText: bn
                        ? 'আইটেমের নাম (যেমন: মাছ, সাবান, Wheel)'
                        : 'Item name',
                    hintStyle: const TextStyle(fontSize: 13, color: textMuted),
                    isDense: true,
                    border: InputBorder.none,
                  ),
                ),
              ),
              if (_items.length > 1)
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      size: 19, color: expenseColor),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => setState(() => _items.removeAt(index).dispose()),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: categories.any((c) => c.id == row.categoryId)
                      ? row.categoryId
                      : null,
                  isDense: true,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: bn ? 'মেইন ক্যাটাগরি' : 'Category',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 8),
                  ),
                  items: categories
                      .map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text(c.label(bn),
                                style: const TextStyle(fontSize: 12.5),
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() {
                    row.categoryId = v;
                    row.subcategoryId = null;
                  }),
                ),
              ),
              if (subs.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    value: subs.any((s) => s.id == row.subcategoryId)
                        ? row.subcategoryId
                        : null,
                    isDense: true,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: bn ? 'সাব-ক্যাটাগরি' : 'Subcategory',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                    ),
                    items: subs
                        .map((s) => DropdownMenuItem(
                              value: s.id,
                              child: Text(s.label(bn),
                                  style: const TextStyle(fontSize: 12.5),
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => row.subcategoryId = v),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: row.qty,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: bn ? 'পরিমাণ' : 'Qty',
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: row.unit,
                  isDense: true,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: bn ? 'একক' : 'Unit',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 8),
                  ),
                  items: _shoppingUnits
                      .map((u) => DropdownMenuItem(
                            value: u,
                            child: Text(u,
                                style: const TextStyle(fontSize: 12),
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => row.unit = v);
                  },
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: row.unitPrice,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 13),
                  decoration: InputDecoration(
                    labelText: bn ? 'দাম (৳)' : 'Unit price',
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10)),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    bn ? 'মোট' : 'Total',
                    style: const TextStyle(fontSize: 10, color: textMuted),
                  ),
                  Text(
                    taka(row.totalPaisa),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: tealDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _incomeCard(String value, String label, IconData icon) {
    final selected = _source == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _source = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE7F6EF) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? incomeColor : borderLight,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: selected ? incomeColor : const Color(0xFFF1F5F4),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: selected ? Colors.white : textDark,
                  size: 20,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                  color: selected ? tealDark : textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap,
      {IconData? icon}) {
    return ChoiceChip(
      avatar: icon != null
          ? Icon(icon, size: 16, color: selected ? Colors.white : tealDark)
          : null,
      label: Text(label),
      selected: selected,
      showCheckmark: false,
      selectedColor: tealMain,
      backgroundColor: Colors.white,
      side: BorderSide(color: selected ? tealMain : borderLight),
      labelStyle: TextStyle(
        color: selected ? Colors.white : textDark,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
      onSelected: (_) => onTap(),
    );
  }

  Widget _accountChips(
      List<Account> accounts, int? selectedId, ValueChanged<int> onPick) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final a in accounts)
          _chip(
            '${a.name} • ${taka(a.balancePaisa)}',
            selectedId == a.id,
            () => setState(() => onPick(a.id)),
            icon: accountIcon(a.type),
          ),
      ],
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
