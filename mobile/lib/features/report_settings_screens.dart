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

/// Screen 9: "মেনু" tab — curved mint header, profile info, 7 menu items, soft-pink logout button.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  Future<void> _editName(
      BuildContext context, WidgetRef ref, String current) async {
    final bn = ref.read(banglaProvider);
    final controller = TextEditingController(text: current);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(bn ? 'নাম পরিবর্তন করুন' : 'Edit name'),
        content: TextField(controller: controller),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(bn ? 'না' : 'Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(bn ? 'সংরক্ষণ' : 'Save')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(apiProvider)
          .dio
          .patch('/auth/profile', data: {'name': controller.text.trim()});
      ref.invalidate(meProvider);
      ref.invalidate(membersProvider);
      if (context.mounted) {
        showOk(context, bn ? 'নাম আপডেট হয়েছে।' : 'Name updated.');
      }
    } catch (e) {
      if (context.mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  Future<void> _backupCsv(BuildContext context, WidgetRef ref) async {
    final bn = ref.read(banglaProvider);
    try {
      final month = currentMonth();
      final res = await ref.read(apiProvider).dio.get(
            '/reports/export.csv',
            queryParameters: {'month': month},
            options: Options(responseType: ResponseType.bytes),
          );
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/family-hisab-$month.csv');
      await file.writeAsBytes(res.data as List<int>);
      if (context.mounted) {
        showOk(
          context,
          bn
              ? 'ব্যাকআপ সেভ হয়েছে: ${file.path}'
              : 'Backup saved: ${file.path}',
        );
      }
    } catch (e) {
      if (context.mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final bn = s.bn;
    final me = ref.watch(meProvider).value;
    final name = me?['name'] as String? ?? (bn ? 'সদস্য' : 'Member');
    final email = me?['email'] as String? ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        // Top profile card with curved mint gradient
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFC8EDE0), Color(0xFFEAF7F2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: AvatarInitial(name, radius: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style:
                            const TextStyle(fontSize: 13, color: textMuted),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: textDark),
                onPressed: () => _editName(context, ref, name),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 7-item menu card
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderLight),
          ),
          child: Column(
            children: [
              _menuTile(
                Icons.groups_outlined,
                bn ? 'আমার পরিবার' : 'My family',
                () => context.push('/members'),
              ),
              _divider(),
              _menuTile(
                Icons.category_outlined,
                bn ? 'ক্যাটাগরি ম্যানেজমেন্ট' : 'Categories & subcategories',
                () => context.push('/categories'),
              ),
              _divider(),
              _menuTile(
                Icons.person_outline,
                bn ? 'প্রোফাইল সেটিংস' : 'Profile settings',
                () => context.push('/settings'),
              ),
              _divider(),
              _menuTile(
                Icons.calendar_today_outlined,
                bn ? 'বাজেট সেট করুন' : 'Set budgets',
                () => context.push('/budgets'),
              ),
              _divider(),
              _menuTile(
                Icons.download_outlined,
                bn ? 'রিপোর্ট ডাউনলোড' : 'Download report',
                () => context.push('/reports'),
              ),
              _divider(),
              _menuTile(
                Icons.cloud_upload_outlined,
                bn ? 'ডেটা ব্যাকআপ' : 'Data backup',
                () => _backupCsv(context, ref),
              ),
              _divider(),
              _menuTile(
                Icons.info_outline,
                bn ? 'অ্যাপ সম্পর্কে' : 'About app',
                () => showAboutDialog(
                  context: context,
                  applicationName: s.appName,
                  applicationVersion: '1.0.0',
                  children: [
                    Text(
                      bn
                          ? 'একসাথে হিসাব, শান্তিতে পরিবার। পরিবারের আয়-খরচের সহজ হিসাব অ্যাপ।'
                          : 'Simple family income and expense tracking.',
                    ),
                  ],
                ),
              ),
              _divider(),
              _menuTile(
                Icons.help_outline,
                bn ? 'সাহায্য ও সাপোর্ট' : 'Help & support',
                () => showOk(
                  context,
                  bn
                      ? 'যেকোনো সমস্যায় পরিবারের প্রধান বা ডেভেলপারের সাথে যোগাযোগ করুন।'
                      : 'Contact your family admin or support for help.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Soft pink Logout button
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            onPressed: () async {
              try {
                await ref.read(apiProvider).dio.post('/auth/logout');
              } catch (_) {}
              await ref.read(apiProvider).clearToken();
              ref.invalidate(meProvider);
              if (context.mounted) context.go('/welcome');
            },
            style: FilledButton.styleFrom(
              backgroundColor: pinkBg,
              foregroundColor: pinkText,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: Text(
              s.logout,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _menuTile(IconData icon, String title, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: textDark, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: textDark,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, color: textMuted),
      onTap: onTap,
    );
  }

  Widget _divider() =>
      const Divider(height: 1, indent: 16, endIndent: 16, color: borderLight);
}
