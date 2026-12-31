import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import 'dashboard_screen.dart';
import 'hisab_screen.dart';
import 'report_settings_screens.dart';
import 'transaction_form_screen.dart';

/// 5-item bottom navigation matching the mockup:
/// হোম | আয় যোগ | খরচ যোগ | হিসাব | মেনু
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});
  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0; // 0 = Home, 1 = Hisab, 2 = Menu

  int get _navIndex => switch (_tabIndex) {
        0 => 0,
        1 => 3,
        _ => 4,
      };

  void _onNavTap(int i) {
    if (i == 0) {
      setState(() => _tabIndex = 0);
    } else if (i == 1) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const TransactionFormScreen(type: 'income'),
        ),
      );
    } else if (i == 2) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const TransactionFormScreen(type: 'expense'),
        ),
      );
    } else if (i == 3) {
      setState(() => _tabIndex = 1);
    } else if (i == 4) {
      setState(() => _tabIndex = 2);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bn = ref.watch(banglaProvider);
    final pages = [
      DashboardScreen(
        onGoMembers: () => context.push('/members'),
        onGoHistory: () => context.push('/history'),
        onGoMenu: () => setState(() => _tabIndex = 2),
      ),
      HisabScreen(onBack: () => setState(() => _tabIndex = 0)),
      const MoreScreen(),
    ];

    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _tabIndex, children: pages),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: borderLight)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _navItem(
                  0,
                  Icons.home_outlined,
                  Icons.home_rounded,
                  bn ? 'হোম' : 'Home',
                ),
                _navItem(
                  1,
                  Icons.add_circle_outline,
                  Icons.add_circle,
                  bn ? 'আয় যোগ' : 'Income',
                ),
                _navItem(
                  2,
                  Icons.remove_circle_outline,
                  Icons.remove_circle,
                  bn ? 'খরচ যোগ' : 'Expense',
                ),
                _navItem(
                  3,
                  Icons.receipt_long_outlined,
                  Icons.receipt_long,
                  bn ? 'হিসাব' : 'Hisab',
                ),
                _navItem(
                  4,
                  Icons.menu_rounded,
                  Icons.menu_rounded,
                  bn ? 'মেনু' : 'Menu',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    int idx,
    IconData icon,
    IconData activeIcon,
    String label,
  ) {
    final selected = _navIndex == idx;
    final color = selected ? tealDark : textMuted;
    return Expanded(
      child: InkWell(
        onTap: () => _onNavTap(idx),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 23),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
