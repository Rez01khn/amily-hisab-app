import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

/// Mockup members: card e avatar, naam (relation), ay kore/na badge, hisab line.
class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key});

  Future<void> _createInvite(BuildContext context, WidgetRef ref) async {
    final s = ref.read(stringsProvider);
    try {
      final res = await ref.read(apiProvider).dio.post('/invites');
      final code = res.data['code'] as String;
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(s.inviteCode),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            QrImageView(data: code, size: 180),
            const SizedBox(height: 12),
            SelectableText(code,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(s.inviteHelp, textAlign: TextAlign.center),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                Navigator.pop(c);
              },
              child: Text(s.copy)),
            FilledButton(onPressed: () => Navigator.pop(c), child: Text(s.ok)),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final members = ref.watch(membersProvider);
    final requests = ref.watch(joinRequestsProvider);
    // Ei month er member hisab dashboard data thekei (income/spent/funded).
    final report = ref.watch(dashboardProvider(currentMonth())).value;
    final reportById = <int, Map<String, dynamic>>{};
    if (report != null) {
      for (final e in (report['members'] as List)) {
        final m = Map<String, dynamic>.from(e as Map);
        reportById[m['member_id'] as int] = m;
      }
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(membersProvider);
        ref.invalidate(joinRequestsProvider);
        ref.invalidate(dashboardProvider);
      },
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
        Row(children: [
          Expanded(child: Text(s.members,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
          IconButton.filledTonal(
            onPressed: () => _createInvite(context, ref),
            icon: const Icon(Icons.person_add_outlined, color: tealDark),
          ),
        ]),
        const SizedBox(height: 4),
        Text(s.idPrivacy, style: const TextStyle(color: Colors.grey, fontSize: 13)),
        const SizedBox(height: 16),
        requests.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (list) => list.isEmpty
              ? const SizedBox.shrink()
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${s.joinRequests} (${list.length})',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  ...list.map((m) => Card(child: ListTile(
                        leading: AvatarInitial(m.name, earning: m.isEarning),
                        title: Text('${m.name} (${m.relationLabel})',
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(m.isEarning
                            ? s.earning
                            : '${s.nonEarning} • ${s.whoseMoney}: ${m.fundedByName ?? '-'}'),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: Colors.green),
                            onPressed: () async {
                              await ref.read(apiProvider).dio
                                  .post('/join-requests/${m.id}/approve');
                              ref.invalidate(joinRequestsProvider);
                              ref.invalidate(membersProvider);
                              ref.invalidate(dashboardProvider);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.cancel, color: Colors.red),
                            onPressed: () async {
                              await ref.read(apiProvider).dio
                                  .post('/join-requests/${m.id}/reject');
                              ref.invalidate(joinRequestsProvider);
                            },
                          ),
                        ]),
                      ))),
                  const SizedBox(height: 16),
                ]),
        ),
        members.when(
          loading: () => const Padding(padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text('${s.dataError}\n$e'),
          data: (list) => Column(children: [
            for (final m in list) ...[
              Builder(builder: (context) {
                final r = reportById[m.id];
                final income = r?['income_paisa'] as int? ?? 0;
                final spent = r?['spent_paisa'] as int? ?? 0;
                final String line;
                if (m.isEarning) {
                  line = '${s.income} ${taka(income)}  •  ${s.expense} ${taka(spent)}'
                      '  •  ${s.balance} ${taka(income - spent)}';
                } else if (m.fundedByName != null) {
                  line = s.spentFrom(taka(spent), m.fundedByName!);
                } else {
                  line = '${s.expense} ${taka(spent)}';
                }
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      AvatarInitial(m.name, earning: m.isEarning, radius: 24),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text('${m.name} (${m.relationLabel})',
                              style: const TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: m.isEarning ? mintBg : const Color(0xFFECEFF1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(m.isEarning ? s.earning : s.nonEarning,
                                style: TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w600,
                                    color: m.isEarning ? tealDark : Colors.grey.shade700)),
                          ),
                        ]),
                        const SizedBox(height: 4),
                        Text(line, style: const TextStyle(color: Color(0xFF455A54))),
                      ])),
                    ]),
                  ),
                );
              }),
            ],
          ]),
        ),
        const SizedBox(height: 6),
        DashedButton(
          label: s.invite,
          icon: Icons.person_add_outlined,
          onTap: () => _createInvite(context, ref),
        ),
      ]),
    );
  }
}
