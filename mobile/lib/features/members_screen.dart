import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../core/api_client.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import '../widgets/illustrations.dart';

/// Screen 6: My Family (আমার পরিবার) matching the mockup.
class MembersScreen extends ConsumerStatefulWidget {
  final VoidCallback? onBack;
  const MembersScreen({super.key, this.onBack});
  @override
  ConsumerState<MembersScreen> createState() => _MembersScreenState();
}

class _MembersScreenState extends ConsumerState<MembersScreen> {
  bool _showDetails = false;

  Future<void> _createInvite(BuildContext context) async {
    final s = ref.read(stringsProvider);
    try {
      final res = await ref.read(apiProvider).dio.post('/invites');
      final code = res.data['code'] as String;
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(s.inviteCode),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QrImageView(data: code, size: 180),
              const SizedBox(height: 12),
              SelectableText(
                code,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(s.inviteHelp, textAlign: TextAlign.center),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: code));
                Navigator.pop(c);
              },
              child: Text(s.copy),
            ),
            FilledButton(
                onPressed: () => Navigator.pop(c), child: Text(s.ok)),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bn = s.bn;
    final members = ref.watch(membersProvider);
    final requests = ref.watch(joinRequestsProvider);
    final report = ref.watch(dashboardProvider(currentMonth())).value;
    final reportById = <int, Map<String, dynamic>>{};
    if (report != null) {
      for (final e in (report['members'] as List)) {
        final m = Map<String, dynamic>.from(e as Map);
        reportById[m['member_id'] as int] = m;
      }
    }

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(membersProvider);
            ref.invalidate(joinRequestsProvider);
            ref.invalidate(dashboardProvider);
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              // Top bar
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left,
                        size: 28, color: textDark),
                    onPressed: () {
                      if (widget.onBack != null) {
                        widget.onBack!();
                      } else if (context.canPop()) {
                        context.pop();
                      }
                    },
                  ),
                  Expanded(
                    child: Text(
                      bn ? 'আমার পরিবার' : 'My Family',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
              const SizedBox(height: 8),

              // Green roof + member avatars row
              members.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (e, _) => Text('${s.dataError}\n$e'),
                data: (list) => Column(
                  children: [
                    CustomPaint(
                      size: const Size(260, 58),
                      painter: FamilyRoofPainter(),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 18,
                      runSpacing: 14,
                      children: [
                        for (var i = 0; i < list.length; i++)
                          _memberAvatarNode(list[i], i == 0, bn),
                        _addMemberNode(context, bn),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Mint summary pill: পরিবারের মোট সদস্য ২ জন
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F6EF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.groups_rounded,
                              color: tealDark, size: 28),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                bn
                                    ? 'পরিবারের মোট সদস্য'
                                    : 'Total family members',
                                style: const TextStyle(
                                    fontSize: 12, color: textMuted),
                              ),
                              Text(
                                bn
                                    ? '${bnDigits(list.length)} জন'
                                    : '${list.length} members',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: textDark,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Join requests (if any)
              requests.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (list) => list.isEmpty
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.joinRequests} (${list.length})',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: textDark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ...list.map((m) => Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: borderLight),
                                  ),
                                  child: ListTile(
                                    leading: AvatarInitial(m.name,
                                        earning: m.isEarning),
                                    title: Text(
                                      '${m.name} (${m.relationLabel})',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(m.isEarning
                                        ? s.earning
                                        : '${s.nonEarning} • ${s.whoseMoney}: ${m.fundedByName ?? '-'}'),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.check_circle,
                                              color: tealMain),
                                          onPressed: () async {
                                            await ref.read(apiProvider).dio.post(
                                                '/join-requests/${m.id}/approve');
                                            ref.invalidate(joinRequestsProvider);
                                            ref.invalidate(membersProvider);
                                            ref.invalidate(dashboardProvider);
                                          },
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.cancel,
                                              color: pinkText),
                                          onPressed: () async {
                                            await ref.read(apiProvider).dio.post(
                                                '/join-requests/${m.id}/reject');
                                            ref.invalidate(joinRequestsProvider);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                )),
                          ],
                        ),
                      ),
              ),

              const SizedBox(height: 18),

              // Menu options card (Screen 6)
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: borderLight),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.group_outlined, color: textDark),
                      title: Text(
                        bn ? 'সদস্যদের দেখুন' : 'View members',
                        style: const TextStyle(
                            fontWeight: FontWeight.w500, color: textDark),
                      ),
                      trailing: Icon(
                        _showDetails
                            ? Icons.keyboard_arrow_down
                            : Icons.chevron_right,
                        color: textMuted,
                      ),
                      onTap: () =>
                          setState(() => _showDetails = !_showDetails),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading:
                          const Icon(Icons.settings_outlined, color: textDark),
                      title: Text(
                        bn ? 'পরিবারের সেটিংস' : 'Family settings',
                        style: const TextStyle(
                            fontWeight: FontWeight.w500, color: textDark),
                      ),
                      trailing:
                          const Icon(Icons.chevron_right, color: textMuted),
                      onTap: () => context.push('/settings'),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.notifications_none_outlined,
                          color: textDark),
                      title: Text(
                        bn ? 'নোটিফিকেশন সেটিংস' : 'Notification settings',
                        style: const TextStyle(
                            fontWeight: FontWeight.w500, color: textDark),
                      ),
                      trailing:
                          const Icon(Icons.chevron_right, color: textMuted),
                      onTap: () => context.push('/reminders'),
                    ),
                  ],
                ),
              ),

              // Expandable member financial details
              if (_showDetails && members.hasValue) ...[
                const SizedBox(height: 14),
                for (final m in members.value!)
                  Builder(builder: (context) {
                    final r = reportById[m.id];
                    final income = r?['income_paisa'] as int? ?? 0;
                    final spent = r?['spent_paisa'] as int? ?? 0;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: borderLight),
                      ),
                      child: Row(
                        children: [
                          AvatarInitial(m.name,
                              earning: m.isEarning, radius: 22),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${m.name} (${m.relationLabel})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${s.income} ${taka(income)} • ${s.expense} ${taka(spent)}',
                                  style: const TextStyle(
                                      fontSize: 12, color: textMuted),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: m.isEarning
                                  ? mintBg
                                  : const Color(0xFFECEFF1),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              m.isEarning ? s.earning : s.nonEarning,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: m.isEarning ? tealDark : textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _memberAvatarNode(Member m, bool isFirst, bool bn) {
    final role = bn
        ? (isFirst ? 'প্রধান সদস্য' : 'সদস্য')
        : m.relationLabel;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: tealMain, width: 2),
          ),
          child: AvatarInitial(m.name, earning: m.isEarning, radius: 26),
        ),
        const SizedBox(height: 6),
        Text(
          m.name,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: textDark,
          ),
        ),
        Text(
          '($role)',
          style: const TextStyle(fontSize: 11, color: textMuted),
        ),
      ],
    );
  }

  Widget _addMemberNode(BuildContext context, bool bn) {
    return GestureDetector(
      onTap: () => _createInvite(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: borderLight, width: 1.5),
            ),
            child: const Icon(Icons.add, size: 28, color: textDark),
          ),
          const SizedBox(height: 6),
          Text(
            bn ? 'সদস্য যোগ করুন' : 'Add member',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: textDark,
            ),
          ),
        ],
      ),
    );
  }
}
