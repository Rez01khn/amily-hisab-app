import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import 'budget_reminder_screens.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'members_screen.dart';
import 'report_settings_screens.dart';
import 'transaction_form_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  void _addSheet() {
    final s = ref.read(stringsProvider);
    showModalBottomSheet<void>(
      context: context,
      builder: (c) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.arrow_downward, color: Colors.green),
            title: Text(s.addIncome),
            onTap: () { Navigator.pop(c); _openForm('income'); }),
        ListTile(leading: const Icon(Icons.arrow_upward, color: Colors.red),
            title: Text(s.addExpense),
            onTap: () { Navigator.pop(c); _openForm('expense'); }),
        ListTile(leading: const Icon(Icons.swap_horiz, color: Colors.orange),
            title: Text(s.transfer),
            onTap: () { Navigator.pop(c); _openForm('transfer'); }),
        ListTile(leading: const Icon(Icons.savings, color: Colors.blue),
            title: Text(s.addSavings),
            onTap: () { Navigator.pop(c); _openForm('savings'); }),
      ])),
    );
  }

  Future<void> _openForm(String type) async {
    await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => TransactionFormScreen(type: type)));
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final me = ref.watch(meProvider).value;
    final familyName = me?['family']?['name'] as String? ?? s.appName;
    final pages = [
      const DashboardScreen(),
      const HistoryScreen(),
      const MembersScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(familyName)),
      body: IndexedStack(index: _index, children: pages),
      floatingActionButton: FloatingActionButton(
        onPressed: _addSheet, child: const Icon(Icons.add)),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _navItem(0, Icons.dashboard, s.dashboard),
          _navItem(1, Icons.list_alt, s.history),
          const SizedBox(width: 48),
          _navItem(2, Icons.family_restroom, s.members),
          _navItem(3, Icons.more_horiz, s.more),
        ]),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final selected = _index == index;
    return InkWell(
      onTap: () => setState(() => _index = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: selected ? Colors.teal : Colors.grey),
          Text(label, style: TextStyle(
              color: selected ? Colors.teal : Colors.grey, fontSize: 11)),
        ]),
      ),
    );
  }
}

// Re-exported so app.dart routes stay short.
typedef BudgetsPage = BudgetsScreen;
typedef RemindersPage = RemindersScreen;
