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

class Category {
  final int id;
  final String name;
  final String? nameBn;
  final String? icon;
  final bool isCustom;
  Category.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        name = j['name'] as String,
        nameBn = j['name_bn'] as String?,
        icon = j['icon'] as String?,
        isCustom = j['is_custom'] as bool? ?? false;
  String label(bool bn) => bn && nameBn != null ? nameBn! : name;
}

class Tx {
  final int id;
  final String type;
  final int amountPaisa;
  final int? categoryId;
  final String? categoryName;
  final int? accountId;
  final String? accountName;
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
  final String scope;
  final String date;
  Tx.fromJson(Map<String, dynamic> j)
      : id = j['id'] as int,
        type = j['type'] as String,
        amountPaisa = j['amount_paisa'] as int,
        categoryId = j['category_id'] as int?,
        categoryName = j['category_name'] as String?,
        accountId = j['account_id'] as int?,
        accountName = j['account_name'] as String?,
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
        scope = j['scope'] as String? ?? 'shared',
        date = j['transaction_date'] as String;
}

const relations = [
  'father', 'mother', 'husband', 'wife', 'son', 'daughter', 'brother', 'sister', 'other'
];
String relationTitle(String r) => r[0].toUpperCase() + r.substring(1);
