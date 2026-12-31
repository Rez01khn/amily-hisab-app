class Member {
  final int id;
  final String name;
  final String relation;
  final String relationLabel;
  final bool isEarning;
  final int? fundedById;
  final String? fundedByName;
  final String status;

  Member.fromJson(Map<String, dynamic> j)
      : id = j['member_id'] as int,
        name = j['name'] as String,
        relation = j['relation'] as String,
        relationLabel = j['relation_label'] as String,
        isEarning = j['is_earning'] as bool,
        fundedById = j['funded_by_member_id'] as int?,
        fundedByName = j['funded_by_name'] as String?,
        status = j['status'] as String? ?? 'active';
}

class Account {
  final int id;
  final String name;
  final String type;
  final int? ownerId;
  final String? ownerName;
  final int balancePaisa;

  Account.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        name = j['name'] as String,
        type = j['type'] as String,
        ownerId = j['owner_member_id'] as int?,
        ownerName = j['owner_name'] as String?,
        balancePaisa = j['balance_paisa'] as int;
}

class Subcategory {
  final int id;
  final int categoryId;
  final String name;
  final String? nameBn;
  final String? icon;
  final bool isSystem;
  final bool isCustom;
  final bool isActive;
  final bool isArchived;

  Subcategory.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        categoryId = j['category_id'] as int,
        name = j['name'] as String,
        nameBn = j['name_bn'] as String?,
        icon = j['icon'] as String?,
        isSystem = j['is_system'] as bool? ?? false,
        isCustom = j['is_custom'] as bool? ?? false,
        isActive = j['is_active'] as bool? ?? true,
        isArchived = j['is_archived'] as bool? ?? false;

  String label(bool bn) => bn && nameBn != null && nameBn!.isNotEmpty ? nameBn! : name;
}

class Category {
  final int id;
  final String name;
  final String? nameBn;
  final String? icon;
  final String color;
  final bool isSystem;
  final bool isCustom;
  final bool isActive;
  final bool isArchived;
  final List<Subcategory> subcategories;

  Category.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        name = j['name'] as String,
        nameBn = j['name_bn'] as String?,
        icon = j['icon'] as String?,
        color = j['color'] as String? ?? '#0E7C66',
        isSystem = j['is_system'] as bool? ?? false,
        isCustom = j['is_custom'] as bool? ?? false,
        isActive = j['is_active'] as bool? ?? true,
        isArchived = j['is_archived'] as bool? ?? false,
        subcategories = (j['subcategories'] as List? ?? const [])
            .map((e) => Subcategory.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();

  String label(bool bn) => bn && nameBn != null && nameBn!.isNotEmpty ? nameBn! : name;
}

class TxItem {
  final int? id;
  final String itemName;
  final int? categoryId;
  final String? categoryName;
  final String? categoryNameBn;
  final String? categoryIcon;
  final String? categoryColor;
  final int? subcategoryId;
  final String? subcategoryName;
  final String? subcategoryNameBn;
  final double quantity;
  final String? unit;
  final int unitPricePaisa;
  final int totalPricePaisa;

  TxItem.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int?,
        itemName = j['item_name'] as String,
        categoryId = j['category_id'] as int?,
        categoryName = j['category_name'] as String?,
        categoryNameBn = j['category_name_bn'] as String?,
        categoryIcon = j['category_icon'] as String?,
        categoryColor = j['category_color'] as String?,
        subcategoryId = j['subcategory_id'] as int?,
        subcategoryName = j['subcategory_name'] as String?,
        subcategoryNameBn = j['subcategory_name_bn'] as String?,
        quantity = (j['quantity'] as num?)?.toDouble() ?? 1.0,
        unit = j['unit'] as String?,
        unitPricePaisa = (j['unit_price_paisa'] as num?)?.toInt() ?? 0,
        totalPricePaisa = (j['total_price_paisa'] as num?)?.toInt() ?? 0;

  String categoryLabel(bool bn) =>
      bn && categoryNameBn != null ? categoryNameBn! : (categoryName ?? '');

  String? subcategoryLabel(bool bn) =>
      bn && subcategoryNameBn != null ? subcategoryNameBn : subcategoryName;
}

class Tx {
  final int id;
  final String type;
  final int amountPaisa;
  final int? categoryId;
  final String? categoryName;
  final String? categoryNameBn;
  final String? categoryIcon;
  final String? categoryColor;
  final int? subcategoryId;
  final String? subcategoryName;
  final String? subcategoryNameBn;
  final int? accountId;
  final String? accountName;
  final String? accountType;
  final int? fromAccountId;
  final String? fromAccountName;
  final int? toAccountId;
  final String? toAccountName;
  final int? spentById;
  final String? spentByName;
  final int? fundedById;
  final String? fundedByName;
  final String? payee;
  final String? source;
  final String? note;
  final Map<String, dynamic>? meta;
  final String scope;
  final bool isShopping;
  final String? receiptPath;
  final List<TxItem> items;
  final String date;

  Tx.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        type = j['type'] as String,
        amountPaisa = j['amount_paisa'] as int,
        categoryId = j['category_id'] as int?,
        categoryName = j['category_name'] as String?,
        categoryNameBn = j['category_name_bn'] as String?,
        categoryIcon = j['category_icon'] as String?,
        categoryColor = j['category_color'] as String?,
        subcategoryId = j['subcategory_id'] as int?,
        subcategoryName = j['subcategory_name'] as String?,
        subcategoryNameBn = j['subcategory_name_bn'] as String?,
        accountId = j['account_id'] as int?,
        accountName = j['account_name'] as String?,
        accountType = j['account_type'] as String?,
        fromAccountId = j['from_account_id'] as int?,
        fromAccountName = j['from_account_name'] as String?,
        toAccountId = j['to_account_id'] as int?,
        toAccountName = j['to_account_name'] as String?,
        spentById = j['spent_by_member_id'] as int?,
        spentByName = j['spent_by_name'] as String?,
        fundedById = j['funded_by_member_id'] as int?,
        fundedByName = j['funded_by_name'] as String?,
        payee = j['payee'] as String?,
        source = j['source'] as String?,
        note = j['note'] as String?,
        meta = j['meta'] != null
            ? Map<String, dynamic>.from(j['meta'] as Map)
            : null,
        scope = j['scope'] as String? ?? 'shared',
        isShopping = j['is_shopping'] as bool? ?? false,
        receiptPath = j['receipt_path'] as String?,
        items = (j['items'] as List? ?? const [])
            .map((e) => TxItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        date = j['transaction_date'] as String;

  String categoryLabel(bool bn) =>
      bn && categoryNameBn != null ? categoryNameBn! : (categoryName ?? '');

  String? subcategoryLabel(bool bn) =>
      bn && subcategoryNameBn != null ? subcategoryNameBn : subcategoryName;
}

const relations = [
  'father', 'mother', 'husband', 'wife', 'son', 'daughter', 'brother', 'sister', 'other'
];
String relationTitle(String r) => r[0].toUpperCase() + r.substring(1);
