import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'transaction_form_screen.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});
  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _month = currentMonth();

  Future<void> _exportCsv() async {
    try {
      final res = await ref.read(apiProvider).dio.get(
        '/reports/export.csv',
        queryParameters: {'month': _month},
        options: Options(responseType: ResponseType.bytes),
      );
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/family-hisab-$_month.csv');
      await file.writeAsBytes(res.data as List<int>);
      if (mounted) showOk(context, 'CSV save hoyeche: ${file.path}');
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final data = ref.watch(dashboardProvider(_month));
    return Scaffold(
      appBar: AppBar(title: Text(s.reports), actions: [
        IconButton(icon: const Icon(Icons.download), onPressed: _exportCsv),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        MonthSwitcher(month: _month, onChanged: (m) => setState(() => _month = m)),
        data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('${s.dataError} $e'),
          data: (d) {
            final categories = (d['categories'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map)).toList();
            final members = (d['members'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map)).toList();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.bn ? 'ক্যাটাগরি অনুযায়ী খরচ' : 'Expense by category',
                  style: Theme.of(context).textTheme.titleMedium),
              if (categories.isEmpty) Text(s.noExpenseThisMonth),
              ...categories.map((c) => UsageBar(
                    label: '${c['category_name']} (${c['count']} bar)',
                    percent: (c['percent'] as num).toDouble(),
                    rightText: taka(c['total_paisa'] as int),
                  )),
              const SizedBox(height: 20),
              Text(s.bn ? 'সদস্য অনুযায়ী' : 'By member', style: Theme.of(context).textTheme.titleMedium),
              ...members.map((m) => Card(child: ListTile(
                    leading: CircleAvatar(child: Text((m['name'] as String)[0])),
                    title: Text('${m['name']} (${m['relation_label']})'),
                    subtitle: Text(
                        'Income ${taka(m['income_paisa'] as int)} • '
                        'Khoroch ${taka(m['spent_paisa'] as int)} • '
                        'Tar taka theke gelo ${taka(m['funded_paisa'] as int)}'),
                  ))),
              const SizedBox(height: 12),
              const Text('Month tulona ar CSV export: uporer download button e '
                  'ei month er pura hisab Excel file hisebe paba.'),
            ]);
          },
        ),
      ]),
    );
  }
}

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _pinLock = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _pinLock = p.getBool('pin_lock') ?? false);
    });
  }

  Future<void> _editName(String current) async {
    final controller = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Naam edit'),
        content: TextField(controller: controller),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Na')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).dio
          .patch('/auth/profile', data: {'name': controller.text.trim()});
      ref.invalidate(meProvider);
      ref.invalidate(membersProvider);
      if (mounted) showOk(context, 'Naam update hoyeche, sob jaygay dekhabe.');
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  Future<void> _togglePin(bool value) async {
    if (value) {
      final auth = LocalAuthentication();
      final can = await auth.canCheckBiometrics || await auth.isDeviceSupported();
      if (!can) {
        if (mounted) showError(context, 'Ei phone e fingerprint/PIN lock support nai.');
        return;
      }
      final ok = await auth.authenticate(
          localizedReason: 'Family Hisab lock chalu korte confirm korun');
      if (!ok) return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pin_lock', value);
    setState(() => _pinLock = value);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = ref.watch(banglaProvider);
    final me = ref.watch(meProvider).value;
    final members = ref.watch(membersProvider).value ?? <Member>[];
    final myMember = me?['family']?['my_member'] as Map<String, dynamic>?;

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.person),
          title: Text(me?['name'] as String? ?? ''),
          subtitle: Text(me?['email'] as String? ?? ''),
          trailing: const Icon(Icons.edit),
          onTap: () => _editName(me?['name'] as String? ?? ''),
        ),
        if (myMember != null) ...[
          ListTile(
            leading: const Icon(Icons.family_restroom),
            title: Text('Relation: ${myMember['relation_label']}'),
            subtitle: Text((myMember['is_earning'] as bool)
                ? s.earning
                : '${s.nonEarning} • taka: ${myMember['funded_by_name'] ?? '-'}'),
          ),
          SwitchListTile(
            title: Text(s.earning),
            subtitle: const Text('Job pele chalu kore din, ager hisab bodlabe na'),
            value: myMember['is_earning'] as bool,
            onChanged: (v) async {
              try {
                await ref.read(apiProvider).dio
                    .patch('/family/my-member', data: {'is_earning': v});
                ref.invalidate(meProvider);
                ref.invalidate(membersProvider);
              } catch (e) {
                if (context.mounted) showError(context, ApiClient.errorMessage(e));
              }
            },
          ),
          if (!(myMember['is_earning'] as bool))
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: DropdownButtonFormField<int>(
                value: myMember['funded_by_member_id'] as int?,
                decoration: const InputDecoration(
                    labelText: 'Kar taka theke khoroch chole',
                    border: OutlineInputBorder()),
                items: members
                    .where((m) => m.id != myMember['member_id'])
                    .map((m) => DropdownMenuItem(
                        value: m.id, child: Text('${m.name} (${m.relationLabel})')))
                    .toList(),
                onChanged: (v) async {
                  await ref.read(apiProvider).dio.patch('/family/my-member',
                      data: {'funded_by_member_id': v});
                  ref.invalidate(meProvider);
                  ref.invalidate(membersProvider);
                },
              ),
            ),
        ],
        const Divider(),
        SwitchListTile(
          title: const Text('বাংলা / English'),
          subtitle: Text(bn ? 'বাংলা' : 'English'),
          value: bn,
          onChanged: (v) async {
            ref.read(banglaProvider.notifier).state = v;
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('bangla', v);
          },
        ),
        SwitchListTile(
          title: const Text('Fingerprint / PIN lock'),
          subtitle: const Text('App khulle lock chaibe'),
          value: _pinLock,
          onChanged: _togglePin,
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.exit_to_app, color: Colors.orange),
          title: Text(s.leaveFamily),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: Text(s.leaveFamily),
                content: const Text(
                    'Family chhere gele hisab ar dekhte parba na. '
                    'Tomar ager entry gula family hisab e theke jabe.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Na')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Leave')),
                ],
              ),
            );
            if (ok != true) return;
            await ref.read(apiProvider).dio.post('/family/leave');
            ref.invalidate(meProvider);
            if (context.mounted) context.go('/setup');
          },
        ),
        ListTile(
          leading: const Icon(Icons.logout),
          title: Text(s.logout),
          onTap: () async {
            try {
              await ref.read(apiProvider).dio.post('/auth/logout');
            } catch (_) {}
            await ref.read(apiProvider).clearToken();
            ref.invalidate(meProvider);
            if (context.mounted) context.go('/login');
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.red),
          title: const Text('Account delete', style: TextStyle(color: Colors.red)),
          onTap: () async {
            final controller = TextEditingController();
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Account delete'),
                content: TextField(controller: controller, obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password din')),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Na')),
                  FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                ],
              ),
            );
            if (ok != true) return;
            try {
              await ref.read(apiProvider).dio.delete('/auth/account',
                  data: {'password': controller.text});
              await ref.read(apiProvider).clearToken();
              ref.invalidate(meProvider);
              if (context.mounted) context.go('/login');
            } catch (e) {
              if (context.mounted) showError(context, ApiClient.errorMessage(e));
            }
          },
        ),
      ]),
    );
  }
}

/// "More" tab: budgets, reminders, reports, accounts, settings.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final accounts = ref.watch(accountsProvider);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 16), children: [
      Text(s.more, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.swap_horiz, color: Colors.orange),
            title: Text(s.transfer),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const TransactionFormScreen(type: 'transfer')))),
        ListTile(leading: const Icon(Icons.savings_outlined, color: Colors.blue),
            title: Text(s.addSavings),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const TransactionFormScreen(type: 'savings')))),
        ListTile(leading: const Icon(Icons.pie_chart), title: Text(s.budgets),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/budgets')),
        ListTile(leading: const Icon(Icons.alarm), title: Text(s.reminders),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/reminders')),
        ListTile(leading: const Icon(Icons.bar_chart), title: Text(s.reports),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/reports')),
        ListTile(leading: const Icon(Icons.settings), title: Text(s.settings),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings')),
      ])),
      const SizedBox(height: 16),
      Text(s.account, style: Theme.of(context).textTheme.titleMedium),
      accounts.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Text('${s.dataError} $e'),
        data: (list) => Column(children: [
          ...list.map((a) => Card(child: ListTile(
                leading: const Icon(Icons.account_balance),
                title: Text('${a.name}${a.ownerName != null ? ' (${a.ownerName})' : ''}'),
                subtitle: Text(a.type.toUpperCase()),
                trailing: MoneyText(a.balancePaisa),
              ))),
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Notun account (bank/bKash/Nagad/cash)'),
            onPressed: () => _addAccount(context, ref),
          ),
        ]),
      ),
    ]);
  }

  Future<void> _addAccount(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final opening = TextEditingController(text: '0');
    String type = 'bank';
    final members = ref.read(membersProvider).value ?? <Member>[];
    int? ownerId = members.isNotEmpty ? members.first.id : null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, setLocal) => AlertDialog(
        title: const Text('Notun account'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name,
              decoration: const InputDecoration(labelText: 'Naam (jemon: Amar Bank)')),
          DropdownButtonFormField<String>(
            value: type,
            items: const [
              DropdownMenuItem(value: 'bank', child: Text('Bank')),
              DropdownMenuItem(value: 'bkash', child: Text('bKash')),
              DropdownMenuItem(value: 'nagad', child: Text('Nagad')),
              DropdownMenuItem(value: 'cash', child: Text('Cash')),
              DropdownMenuItem(value: 'card', child: Text('Card')),
            ],
            onChanged: (v) => setLocal(() => type = v!),
            decoration: const InputDecoration(labelText: 'Type'),
          ),
          DropdownButtonFormField<int>(
            value: ownerId,
            items: members.map((m) => DropdownMenuItem(
                value: m.id, child: Text('${m.name} (${m.relationLabel})'))).toList(),
            onChanged: (v) => setLocal(() => ownerId = v),
            decoration: const InputDecoration(labelText: 'Kar account'),
          ),
          TextField(controller: opening,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Ekhon koto taka ache (opening)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Na')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Save')),
        ],
      )),
    );
    if (ok != true) return;
    try {
      await ref.read(apiProvider).dio.post('/accounts', data: {
        'name': name.text.trim(),
        'type': type,
        'owner_member_id': ownerId,
        'opening_balance_paisa': takaToPaisa(opening.text),
      });
      ref.invalidate(accountsProvider);
      ref.invalidate(dashboardProvider);
    } catch (e) {
      if (context.mounted) showError(context, ApiClient.errorMessage(e));
    }
  }
}
