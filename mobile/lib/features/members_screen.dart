import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/api_client.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key});

  Future<void> _createInvite(BuildContext context, WidgetRef ref) async {
    try {
      final res = await ref.read(apiProvider).dio.post('/invites');
      final code = res.data['code'] as String;
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Invite code'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            QrImageView(data: code, size: 180),
            const SizedBox(height: 12),
            SelectableText(code,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Text('Code ta WhatsApp e pathan ba QR scan koran. '
                'Ekbar-i use hobe, 24 ghonta por expire.'),
          ]),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                Navigator.pop(c);
              },
              child: const Text('Copy')),
            FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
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
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(membersProvider);
        ref.invalidate(joinRequestsProvider);
      },
      child: ListView(padding: const EdgeInsets.all(16), children: [
        FilledButton.icon(
          onPressed: () => _createInvite(context, ref),
          icon: const Icon(Icons.person_add),
          label: Text(s.invite),
        ),
        const SizedBox(height: 8),
        const Text('Karo ID/email keu dekhte parbe na. '
            'Family te add hobe sudhu invite code diye.'),
        const SizedBox(height: 16),
        requests.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (list) => list.isEmpty
              ? const SizedBox.shrink()
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Join request (${list.length})',
                      style: Theme.of(context).textTheme.titleMedium),
                  ...list.map((m) => Card(child: ListTile(
                        leading: CircleAvatar(child: Text(m.name[0])),
                        title: Text('${m.name} (${m.relationLabel})'),
                        subtitle: Text(m.isEarning
                            ? s.earning
                            : '${s.nonEarning} • taka: ${m.fundedByName ?? '-'}'),
                        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(
                            icon: const Icon(Icons.check_circle, color: Colors.green),
                            onPressed: () async {
                              await ref.read(apiProvider).dio
                                  .post('/join-requests/${m.id}/approve');
                              ref.invalidate(joinRequestsProvider);
                              ref.invalidate(membersProvider);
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
        Text(s.members, style: Theme.of(context).textTheme.titleMedium),
        members.when(
          loading: () => const Padding(padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator())),
          error: (e, _) => Text('Data asche na. $e'),
          data: (list) => Column(children: list.map((m) => Card(child: ListTile(
                leading: CircleAvatar(child: Text(m.name[0])),
                title: Text('${m.name} (${m.relationLabel})'),
                subtitle: Text(m.isEarning
                    ? s.earning
                    : '${s.nonEarning} • khoroch ${m.fundedByName ?? '-'} er taka theke'),
              ))).toList()),
        ),
      ]),
    );
  }
}
