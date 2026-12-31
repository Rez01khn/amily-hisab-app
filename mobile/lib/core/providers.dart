import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';
import 'models.dart';
import 'strings.dart';

final apiProvider = Provider<ApiClient>((ref) => ApiClient());

/// Bangla default (family users), toggle in Settings.
final banglaProvider = StateProvider<bool>((ref) => true);
final stringsProvider = Provider<S>((ref) => S(ref.watch(banglaProvider)));

Future<void> loadLanguagePref(WidgetRef ref) async {
  final prefs = await SharedPreferences.getInstance();
  ref.read(banglaProvider.notifier).state = prefs.getBool('bangla') ?? true;
}

/// Current user + family state from /auth/me. Null = not logged in.
final meProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final api = ref.watch(apiProvider);
  final token = await api.readToken();
  if (token == null) return null;
  try {
    final res = await api.dio.get('/auth/me');
    return Map<String, dynamic>.from(res.data['user'] as Map);
  } catch (_) {
    await api.clearToken();
    return null;
  }
});

final membersProvider = FutureProvider<List<Member>>((ref) async {
  final res = await ref.watch(apiProvider).dio.get('/family/members');
  return (res.data['members'] as List)
      .map((e) => Member.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
});

final accountsProvider = FutureProvider<List<Account>>((ref) async {
  final res = await ref.watch(apiProvider).dio.get('/accounts');
  return (res.data['accounts'] as List)
      .map((e) => Account.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
});

final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  final res = await ref.watch(apiProvider).dio.get('/categories');
  return (res.data['categories'] as List)
      .map((e) => Category.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
});

final allCategoriesProvider = FutureProvider<List<Category>>((ref) async {
  final res = await ref
      .watch(apiProvider)
      .dio
      .get('/categories', queryParameters: {'include_archived': 1});
  return (res.data['categories'] as List)
      .map((e) => Category.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
});

final dashboardProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, month) async {
  final res = await ref
      .watch(apiProvider)
      .dio
      .get('/dashboard', queryParameters: {'month': month});
  return Map<String, dynamic>.from(res.data as Map);
});

/// Analytics filter key: "period|value" (e.g. "monthly|2026-12", "yearly|2026", "daily|2026-12-31")
final analyticsProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, key) async {
  final parts = key.split('|');
  final res = await ref.watch(apiProvider).dio.get('/reports/analytics',
      queryParameters: {'period': parts[0], 'value': parts[1]});
  return Map<String, dynamic>.from(res.data as Map);
});

/// History filter key: "month|type|search|memberId|categoryId|year"
final transactionsProvider =
    FutureProvider.family<List<Tx>, String>((ref, key) async {
  final parts = key.split('|');
  final month = parts.isNotEmpty ? parts[0] : '';
  final type = parts.length > 1 ? parts[1] : '';
  final search = parts.length > 2 ? parts[2] : '';
  final memberId = parts.length > 3 ? parts[3] : '';
  final categoryId = parts.length > 4 ? parts[4] : '';
  final year = parts.length > 5 ? parts[5] : '';

  final res = await ref.watch(apiProvider).dio.get('/transactions', queryParameters: {
    if (year.isNotEmpty) 'year': year else if (month.isNotEmpty) 'month': month,
    if (type.isNotEmpty) 'type': type,
    if (search.isNotEmpty) 'search': search,
    if (memberId.isNotEmpty) 'member_id': memberId,
    if (categoryId.isNotEmpty) 'category_id': categoryId,
    'per_page': 200,
  });
  return (res.data['transactions'] as List)
      .map((e) => Tx.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
});

final budgetsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((ref, month) async {
  final res = await ref
      .watch(apiProvider)
      .dio
      .get('/budgets', queryParameters: {'month': month});
  return (res.data['budgets'] as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
});

final remindersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final res = await ref.watch(apiProvider).dio.get('/reminders');
  return (res.data['reminders'] as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
});

final joinRequestsProvider = FutureProvider<List<Member>>((ref) async {
  final res = await ref.watch(apiProvider).dio.get('/join-requests');
  return (res.data['requests'] as List)
      .map((e) => Member.fromJson(Map<String, dynamic>.from(e as Map)))
      .toList();
});

/// After any money entry, refresh everything that shows totals.
void refreshHisab(WidgetRef ref) {
  ref.invalidate(dashboardProvider);
  ref.invalidate(analyticsProvider);
  ref.invalidate(transactionsProvider);
  ref.invalidate(accountsProvider);
  ref.invalidate(budgetsProvider);
}
