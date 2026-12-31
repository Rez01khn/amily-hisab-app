import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

const _iconChoices = [
  'shopping-basket',
  'cleaning',
  'home',
  'bag',
  'heart',
  'bus',
  'receipt',
  'school',
  'gift',
  'piggy-bank',
  'credit-card',
  'utensils',
  'dots',
];

const _colorChoices = [
  '#0D9B75',
  '#14B8A6',
  '#3B82F6',
  '#8B5CF6',
  '#EF4444',
  '#F59E0B',
  '#EAB308',
  '#06B6D4',
  '#EC4899',
  '#10B981',
  '#F97316',
  '#64748B',
];

/// Complete Category & Subcategory Management:
/// - 12 system main categories + custom main categories
/// - Add/Edit/Archive Main Category with Icon & Color picker
/// - Add/Edit/Archive Subcategory under any Main Category
/// - Active/Inactive toggle
class CategoryManagementScreen extends ConsumerStatefulWidget {
  const CategoryManagementScreen({super.key});
  @override
  ConsumerState<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState
    extends ConsumerState<CategoryManagementScreen> {
  bool _showArchived = false;
  int? _expandedId;

  Future<void> _openMainCategoryDialog({Category? existing}) async {
    final bn = ref.read(banglaProvider);
    final nameEn = TextEditingController(text: existing?.name ?? '');
    final nameBn = TextEditingController(text: existing?.nameBn ?? '');
    var icon = existing?.icon ?? 'shopping-basket';
    var color = existing?.color ?? '#0D9B75';

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setLocal) => AlertDialog(
          title: Text(existing == null
              ? (bn ? 'নতুন মেইন ক্যাটাগরি' : 'New main category')
              : (bn ? 'ক্যাটাগরি সম্পাদনা' : 'Edit category')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameBn,
                  decoration: InputDecoration(
                    labelText: bn ? 'বাংলা নাম' : 'Bangla name',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameEn,
                  decoration: InputDecoration(
                    labelText: bn ? 'ইংরেজি নাম' : 'English name',
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Text(bn ? 'আইকন নির্বাচন' : 'Pick icon',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _iconChoices.map((ic) {
                    final sel = icon == ic;
                    return GestureDetector(
                      onTap: () => setLocal(() => icon = ic),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: sel ? parseHexColor(color) : appBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          categoryIcon(ic, null),
                          size: 20,
                          color: sel ? Colors.white : textDark,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text(bn ? 'কালার নির্বাচন' : 'Pick color',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _colorChoices.map((col) {
                    final sel = color == col;
                    return GestureDetector(
                      onTap: () => setLocal(() => color = col),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: parseHexColor(col),
                          shape: BoxShape.circle,
                          border: sel
                              ? Border.all(color: textDark, width: 2.5)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(bn ? 'না' : 'Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(bn ? 'সংরক্ষণ' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    final enVal = nameEn.text.trim().isNotEmpty
        ? nameEn.text.trim()
        : nameBn.text.trim();
    if (enVal.isEmpty) return;

    try {
      final api = ref.read(apiProvider).dio;
      final payload = {
        'name': enVal,
        'name_bn': nameBn.text.trim().isEmpty ? enVal : nameBn.text.trim(),
        'icon': icon,
        'color': color,
      };
      if (existing == null) {
        await api.post('/categories', data: payload);
      } else {
        await api.patch('/categories/${existing.id}', data: payload);
      }
      ref.invalidate(categoriesProvider);
      ref.invalidate(allCategoriesProvider);
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  Future<void> _openSubcategoryDialog(Category parent,
      {Subcategory? existing}) async {
    final bn = ref.read(banglaProvider);
    final nameBn = TextEditingController(text: existing?.nameBn ?? '');
    final nameEn = TextEditingController(text: existing?.name ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(existing == null
            ? (bn
                ? '${parent.label(bn)} — নতুন সাব-ক্যাটাগরি'
                : '${parent.label(bn)} — New subcategory')
            : (bn ? 'সাব-ক্যাটাগরি সম্পাদনা' : 'Edit subcategory')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameBn,
              decoration: InputDecoration(
                labelText: bn ? 'বাংলা নাম' : 'Bangla name',
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: nameEn,
              decoration: InputDecoration(
                labelText: bn ? 'ইংরেজি নাম (ঐচ্ছিক)' : 'English name',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(bn ? 'না' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(bn ? 'সংরক্ষণ' : 'Save'),
          ),
        ],
      ),
    );

    if (ok != true) return;
    final enVal = nameEn.text.trim().isNotEmpty
        ? nameEn.text.trim()
        : nameBn.text.trim();
    if (enVal.isEmpty) return;

    try {
      final api = ref.read(apiProvider).dio;
      final payload = {
        'name': enVal,
        'name_bn': nameBn.text.trim().isEmpty ? enVal : nameBn.text.trim(),
        'icon': parent.icon,
      };
      if (existing == null) {
        await api.post('/categories/${parent.id}/subcategories', data: payload);
      } else {
        await api.patch('/subcategories/${existing.id}', data: payload);
      }
      ref.invalidate(categoriesProvider);
      ref.invalidate(allCategoriesProvider);
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  Future<void> _deleteOrArchiveCategory(Category c) async {
    final bn = ref.read(banglaProvider);
    try {
      final res = await ref.read(apiProvider).dio.delete('/categories/${c.id}');
      ref.invalidate(categoriesProvider);
      ref.invalidate(allCategoriesProvider);
      if (mounted) {
        final archived = res.data['archived'] == true;
        showOk(
          context,
          archived
              ? (bn
                  ? 'পুরোনো হিসাব সুরক্ষিত রাখতে ক্যাটাগরিটি আর্কাইভ করা হয়েছে।'
                  : 'Category archived to preserve past transactions.')
              : (bn ? 'ক্যাটাগরি মুছে ফেলা হয়েছে।' : 'Category deleted.'),
        );
      }
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  Future<void> _deleteOrArchiveSub(Subcategory sub) async {
    final bn = ref.read(banglaProvider);
    try {
      final res =
          await ref.read(apiProvider).dio.delete('/subcategories/${sub.id}');
      ref.invalidate(categoriesProvider);
      ref.invalidate(allCategoriesProvider);
      if (mounted) {
        final archived = res.data['archived'] == true;
        showOk(
          context,
          archived
              ? (bn
                  ? 'পুরোনো হিসাব রাখায় সাব-ক্যাটাগরি আর্কাইভ করা হয়েছে।'
                  : 'Subcategory archived.')
              : (bn ? 'সাব-ক্যাটাগরি মুছে ফেলা হয়েছে।' : 'Subcategory deleted.'),
        );
      }
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final bn = ref.watch(banglaProvider);
    final catsAsync = ref.watch(allCategoriesProvider);

    return Scaffold(
      backgroundColor: appBg,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: tealDark,
        foregroundColor: Colors.white,
        onPressed: () => _openMainCategoryDialog(),
        icon: const Icon(Icons.add),
        label: Text(bn ? 'নতুন ক্যাটাগরি' : 'Add category'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left,
                        size: 28, color: textDark),
                    onPressed: () => context.pop(),
                  ),
                  Expanded(
                    child: Text(
                      bn ? 'ক্যাটাগরি ও সাব-ক্যাটাগরি' : 'Categories & Subcategories',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                  ),
                  FilterChip(
                    label: Text(bn ? 'আর্কাইভ' : 'Archived',
                        style: const TextStyle(fontSize: 12)),
                    selected: _showArchived,
                    onSelected: (v) => setState(() => _showArchived = v),
                  ),
                ],
              ),
            ),
            Expanded(
              child: catsAsync.when(
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('$e')),
                data: (all) {
                  final list = _showArchived
                      ? all
                      : all.where((c) => !c.isArchived).toList();
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final cat = list[i];
                      final color = parseHexColor(cat.color);
                      final isExpanded = _expandedId == cat.id;
                      final subs = _showArchived
                          ? cat.subcategories
                          : cat.subcategories
                              .where((s) => !s.isArchived)
                              .toList();

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: borderLight),
                        ),
                        child: Column(
                          children: [
                            ListTile(
                              onTap: () => setState(() =>
                                  _expandedId = isExpanded ? null : cat.id),
                              leading: CircleAvatar(
                                backgroundColor: color.withOpacity(0.14),
                                child: Icon(
                                  categoryIcon(cat.icon, cat.name),
                                  color: color,
                                  size: 20,
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      cat.label(bn),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: cat.isActive
                                            ? textDark
                                            : textMuted,
                                      ),
                                    ),
                                  ),
                                  if (cat.isArchived)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: pinkBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        bn ? 'আর্কাইভ' : 'Archived',
                                        style: const TextStyle(
                                            fontSize: 10, color: pinkText),
                                      ),
                                    ),
                                ],
                              ),
                              subtitle: Text(
                                bn
                                    ? '${bnDigits(subs.length)}টি সাব-ক্যাটাগরি'
                                    : '${subs.length} subcategories',
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (cat.isCustom)
                                    PopupMenuButton<String>(
                                      onSelected: (v) async {
                                        if (v == 'edit') {
                                          await _openMainCategoryDialog(
                                              existing: cat);
                                        } else if (v == 'toggle') {
                                          await ref
                                              .read(apiProvider)
                                              .dio
                                              .patch('/categories/${cat.id}',
                                                  data: {
                                                    'is_active': !cat.isActive,
                                                    if (cat.isArchived)
                                                      'is_archived': false,
                                                  });
                                          ref.invalidate(categoriesProvider);
                                          ref.invalidate(allCategoriesProvider);
                                        } else if (v == 'delete') {
                                          await _deleteOrArchiveCategory(cat);
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text(bn ? 'সম্পাদনা' : 'Edit'),
                                        ),
                                        PopupMenuItem(
                                          value: 'toggle',
                                          child: Text(cat.isActive
                                              ? (bn ? 'নিষ্ক্রিয় করুন' : 'Deactivate')
                                              : (bn ? 'সক্রিয় করুন' : 'Activate')),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text(
                                              bn ? 'মুছুন / আর্কাইভ' : 'Delete / Archive'),
                                        ),
                                      ],
                                    ),
                                  Icon(
                                    isExpanded
                                        ? Icons.keyboard_arrow_up
                                        : Icons.keyboard_arrow_down,
                                    color: textMuted,
                                  ),
                                ],
                              ),
                            ),
                            if (isExpanded) ...[
                              const Divider(height: 1, color: borderLight),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    16, 8, 16, 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final sub in subs)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 4),
                                        child: Row(
                                          children: [
                                            Icon(Icons.circle,
                                                size: 7, color: color),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                sub.label(bn),
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  color: sub.isActive
                                                      ? textDark
                                                      : textMuted,
                                                ),
                                              ),
                                            ),
                                            if (sub.isCustom) ...[
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.edit_outlined,
                                                    size: 18,
                                                    color: textMuted),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                onPressed: () =>
                                                    _openSubcategoryDialog(cat,
                                                        existing: sub),
                                              ),
                                              const SizedBox(width: 10),
                                              IconButton(
                                                icon: const Icon(
                                                    Icons.delete_outline,
                                                    size: 18,
                                                    color: pinkText),
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(),
                                                onPressed: () =>
                                                    _deleteOrArchiveSub(sub),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    const SizedBox(height: 6),
                                    TextButton.icon(
                                      onPressed: () =>
                                          _openSubcategoryDialog(cat),
                                      icon: const Icon(Icons.add, size: 17),
                                      label: Text(bn
                                          ? 'নতুন সাব-ক্যাটাগরি যোগ করুন'
                                          : 'Add subcategory'),
                                      style: TextButton.styleFrom(
                                        foregroundColor: tealMain,
                                        padding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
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
