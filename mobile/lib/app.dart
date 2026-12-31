import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/providers.dart';
import 'features/auth_screens.dart';
import 'features/budget_reminder_screens.dart';
import 'features/category_management_screen.dart';
import 'features/history_screen.dart';
import 'features/home_shell.dart';
import 'features/members_screen.dart';
import 'features/report_settings_screens.dart';
import 'widgets/common.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      GoRoute(path: '/setup', builder: (_, __) => const SetupScreen()),
      GoRoute(path: '/pending', builder: (_, __) => const PendingScreen()),
      GoRoute(path: '/home', builder: (_, __) => const HomeShell()),
      GoRoute(path: '/members', builder: (_, __) => const MembersScreen()),
      GoRoute(path: '/history', builder: (_, __) => const HistoryScreen()),
      GoRoute(path: '/categories', builder: (_, __) => const CategoryManagementScreen()),
      GoRoute(path: '/budgets', builder: (_, __) => const BudgetsScreen()),
      GoRoute(path: '/reminders', builder: (_, __) => const RemindersScreen()),
      GoRoute(path: '/reports', builder: (_, __) => const ReportsScreen()),
      GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
    ],
  );
});

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    await loadLanguagePref(ref);
    // PIN/fingerprint lock chalu thakle age unlock.
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('pin_lock') ?? false) {
      final ok = await LocalAuthentication().authenticate(
          localizedReason: 'Family Hisab khulte unlock korun');
      if (!ok) return; // locked thakbe, app restart e abar chaibe
    }
    if (mounted) await routeAfterAuth(context, ref);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.family_restroom, size: 72, color: Colors.teal),
        SizedBox(height: 16),
        CircularProgressIndicator(),
      ],
    )));
  }
}

class FamilyHisabApp extends ConsumerWidget {
  const FamilyHisabApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Family Hisab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: tealMain),
        scaffoldBackgroundColor: appBg,
        textTheme: GoogleFonts.hindSiliguriTextTheme(),
        useMaterial3: true,
      ),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
