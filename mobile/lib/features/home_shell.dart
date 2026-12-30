import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'budget_reminder_screens.dart';
import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'members_screen.dart';
import 'report_settings_screens.dart';

/// Bottom nav: ড্যাশবোর্ড / হিসাব / সদস্য / আরও — majhkhane floating + nai.
/// Khoroch/ay dashboard er 2 boro button thekei hobe.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final pages = [
      DashboardScreen(
        onGoMembers: () => setState(() => _index = 2),
        onGoHistory: () => setState(() => _index = 1),
      ),
      const HistoryScreen(),
      const MembersScreen(),
      const MoreScreen(),
    ];
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: _index, children: pages)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        indicatorColor: mintBg,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home, color: tealDark),
              label: s.dashboard),
          NavigationDestination(
              icon: const Icon(Icons.list_alt_outlined),
              selectedIcon: const Icon(Icons.list_alt, color: tealDark),
              label: s.history),
          NavigationDestination(
              icon: const Icon(Icons.family_restroom_outlined),
              selectedIcon: const Icon(Icons.family_restroom, color: tealDark),
              label: s.members),
          NavigationDestination(
              icon: const Icon(Icons.more_horiz),
              selectedIcon: const Icon(Icons.more_horiz, color: tealDark),
              label: s.more),
        ],
      ),
    );
  }
}

// Re-exported so app.dart routes stay short.
typedef BudgetsPage = BudgetsScreen;
typedef RemindersPage = RemindersScreen;
