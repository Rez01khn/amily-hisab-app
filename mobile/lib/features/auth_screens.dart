import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';
import '../widgets/illustrations.dart';

/// After login/register: family ache -> home, pending -> pending, na hole setup.
Future<void> routeAfterAuth(BuildContext context, WidgetRef ref) async {
  ref.invalidate(meProvider);
  final me = await ref.read(meProvider.future);
  if (!context.mounted) return;
  if (me == null) {
    context.go('/welcome');
  } else if (me['family'] != null) {
    context.go('/home');
  } else if (me['pending_family_name'] != null) {
    context.go('/pending');
  } else {
    context.go('/setup');
  }
}

/// Screen 1: Welcome / Landing screen (পরিবার হিসাব)
class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      body: BotanicalBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              children: [
                const Spacer(flex: 2),
                const Icon(Icons.family_restroom, size: 54, color: tealDark),
                const SizedBox(height: 14),
                Text(
                  s.appName,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.bn ? 'একসাথে হিসাব, শান্তিতে পরিবার' : s.tagline,
                  style: const TextStyle(fontSize: 15, color: textMuted),
                  textAlign: TextAlign.center,
                ),
                const Spacer(flex: 2),
                const FamilyHouseIllustration(height: 210),
                const Spacer(flex: 3),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => context.push('/login'),
                    style: FilledButton.styleFrom(
                      backgroundColor: tealDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Text(
                          s.login,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Align(
                          alignment: Alignment.centerRight,
                          child: Icon(Icons.chevron_right, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: () => context.push('/register'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tealDark,
                      side: const BorderSide(color: tealDark, width: 1.4),
                      backgroundColor: Colors.white.withOpacity(0.85),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      s.bn ? 'নতুন অ্যাকাউন্ট তৈরি করুন' : 'Create new account',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Screen 2: Login Screen
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _busy = true);
    try {
      final api = ref.read(apiProvider);
      final res = await api.dio.post('/auth/login',
          data: {'email': _email.text.trim(), 'password': _password.text});
      await api.saveToken(res.data['token'] as String);
      if (mounted) await routeAfterAuth(context, ref);
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _fieldDeco(String hint, IconData icon, {Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: textMuted, fontSize: 15),
      prefixIcon: Icon(icon, color: textMuted, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: tealMain, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      body: BotanicalBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.chevron_left, size: 30, color: textDark),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/welcome');
                      }
                    },
                  ),
                ),
                const SizedBox(height: 6),
                const Icon(Icons.family_restroom, size: 50, color: tealDark),
                const SizedBox(height: 10),
                Text(
                  s.appName,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.bn ? 'আবারও স্বাগতম!' : 'Welcome back!',
                  style: const TextStyle(fontSize: 15, color: textMuted),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _fieldDeco(
                    s.bn ? 'ইমেইল' : 'Email',
                    Icons.mail_outline,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  decoration: _fieldDeco(
                    s.password,
                    Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: textMuted,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: _rememberMe,
                        activeColor: tealDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        onChanged: (v) => setState(() => _rememberMe = v ?? true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      s.bn ? 'আমাকে মনে রাখুন' : 'Remember me',
                      style: const TextStyle(fontSize: 13, color: textDark),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => showOk(
                        context,
                        s.bn
                            ? 'পাসওয়ার্ড রিসেট করতে পরিবারের প্রধান বা সাপোর্টে যোগাযোগ করুন।'
                            : 'Contact support to reset your password.',
                      ),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        s.bn ? 'পাসওয়ার্ড ভুলে গেছেন?' : 'Forgot password?',
                        style: const TextStyle(
                          fontSize: 13,
                          color: tealMain,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy ? null : _login,
                    style: FilledButton.styleFrom(
                      backgroundColor: tealDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      _busy ? '...' : s.login,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(child: Divider(color: borderLight)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        s.bn ? 'অথবা' : 'OR',
                        style: const TextStyle(color: textMuted, fontSize: 13),
                      ),
                    ),
                    const Expanded(child: Divider(color: borderLight)),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: () => showOk(
                      context,
                      s.bn
                          ? 'Google লগইন শীঘ্রই আসছে — এখন ইমেইল দিয়ে লগইন করুন।'
                          : 'Google login coming soon — please sign in with email.',
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: textDark,
                      side: const BorderSide(color: borderLight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Text(
                            'G',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFDB4437),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s.bn ? 'Google দিয়ে লগইন করুন' : 'Continue with Google',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      s.bn ? 'নতুন অ্যাকাউন্ট? ' : 'New here? ',
                      style: const TextStyle(color: textMuted, fontSize: 14),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/register'),
                      child: Text(
                        s.bn ? 'সাইন আপ করুন' : 'Sign up',
                        style: const TextStyle(
                          color: tealDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() => _busy = true);
    try {
      final api = ref.read(apiProvider);
      final res = await api.dio.post('/auth/register', data: {
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'password': _password.text,
        'password_confirmation': _password.text,
      });
      await api.saveToken(res.data['token'] as String);
      if (mounted) await routeAfterAuth(context, ref);
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration _deco(String label, IconData icon, {Widget? suffix}) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: textMuted, size: 20),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: tealMain, width: 1.5),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      body: BotanicalBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.chevron_left, size: 30, color: textDark),
                    onPressed: () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go('/welcome');
                      }
                    },
                  ),
                ),
                const Icon(Icons.family_restroom, size: 46, color: tealDark),
                const SizedBox(height: 10),
                Text(
                  s.bn ? 'নতুন অ্যাকাউন্ট তৈরি করুন' : s.register,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: textDark,
                  ),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _name,
                  decoration: _deco(
                    s.bn ? 'আপনার নাম' : s.name,
                    Icons.person_outline,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _deco(
                    s.bn ? 'ইমেইল' : s.email,
                    Icons.mail_outline,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  decoration: _deco(
                    s.bn ? 'পাসওয়ার্ড (কমপক্ষে ৮ অক্ষর)' : '${s.password} (min 8 chars)',
                    Icons.lock_outline,
                    suffix: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: textMuted,
                        size: 20,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _busy ? null : _register,
                    style: FilledButton.styleFrom(
                      backgroundColor: tealDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      _busy ? '...' : s.register,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Family nai: notun family banao, ba invite code diye join koro.
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});
  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  bool _createMode = true;
  final _familyName = TextEditingController();
  final _code = TextEditingController();
  final _customRelation = TextEditingController();
  String _relation = 'husband';
  bool _isEarning = true;
  int? _fundedById;
  List<Map<String, dynamic>> _earningMembers = [];
  String? _previewFamily;
  bool _busy = false;

  Future<void> _preview() async {
    try {
      final res = await ref.read(apiProvider).dio
          .post('/invites/preview', data: {'code': _code.text.trim()});
      setState(() {
        _previewFamily = res.data['family_name'] as String;
        _earningMembers = (res.data['earning_members'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _fundedById = _earningMembers.isNotEmpty
            ? _earningMembers.first['member_id'] as int : null;
      });
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    }
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final api = ref.read(apiProvider);
      if (_createMode) {
        await api.dio.post('/families', data: {
          'family_name': _familyName.text.trim(),
          'relation': _relation,
          'custom_relation': _relation == 'other' ? _customRelation.text.trim() : null,
          'is_earning': _isEarning,
        });
      } else {
        await api.dio.post('/invites/join', data: {
          'code': _code.text.trim(),
          'relation': _relation,
          'custom_relation': _relation == 'other' ? _customRelation.text.trim() : null,
          'is_earning': _isEarning,
          'funded_by_member_id': _isEarning ? null : _fundedById,
        });
      }
      if (mounted) await routeAfterAuth(context, ref);
    } catch (e) {
      if (mounted) showError(context, ApiClient.errorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.appName)),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: true, label: Text('Notun family')),
            ButtonSegment(value: false, label: Text('Invite code ache')),
          ],
          selected: {_createMode},
          onSelectionChanged: (v) => setState(() => _createMode = v.first),
        ),
        const SizedBox(height: 20),
        if (_createMode)
          TextField(controller: _familyName,
              decoration: const InputDecoration(
                  labelText: 'Family r naam (jemon: Rahman Family)',
                  border: OutlineInputBorder()))
        else ...[
          Row(children: [
            Expanded(child: TextField(controller: _code,
                decoration: const InputDecoration(
                    labelText: 'Invite code', border: OutlineInputBorder()))),
            const SizedBox(width: 8),
            FilledButton(onPressed: _preview, child: const Text('Check')),
          ]),
          if (_previewFamily != null)
            Padding(padding: const EdgeInsets.only(top: 8),
                child: Text('Family: $_previewFamily',
                    style: const TextStyle(fontWeight: FontWeight.bold))),
        ],
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          value: _relation,
          decoration: InputDecoration(labelText: s.relation, border: const OutlineInputBorder()),
          items: relations.map((r) => DropdownMenuItem(
              value: r, child: Text(relationTitle(r)))).toList(),
          onChanged: (v) => setState(() => _relation = v!),
        ),
        if (_relation == 'other') ...[
          const SizedBox(height: 12),
          TextField(controller: _customRelation,
              decoration: const InputDecoration(
                  labelText: 'Relation likhun', border: OutlineInputBorder())),
        ],
        SwitchListTile(
          title: Text(s.earning),
          subtitle: Text(_isEarning ? 'Salary / income ache' : 'Income nai'),
          value: _isEarning,
          onChanged: (v) => setState(() => _isEarning = v),
        ),
        if (!_isEarning && !_createMode) ...[
          const Text('Kar taka theke khoroch cholbe?'),
          const SizedBox(height: 8),
          if (_earningMembers.isEmpty)
            const Text('Age invite code check korun.')
          else
            DropdownButtonFormField<int>(
              value: _fundedById,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              items: _earningMembers.map((m) => DropdownMenuItem<int>(
                  value: m['member_id'] as int,
                  child: Text('${m['name']} (${m['relation_label']})'))).toList(),
              onChanged: (v) => setState(() => _fundedById = v),
            ),
        ],
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? '...' : (_createMode ? 'Family banan' : 'Join request pathan'))),
      ]),
    );
  }
}

class PendingScreen extends ConsumerWidget {
  const PendingScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    return Scaffold(
      body: Center(child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.hourglass_top, size: 56, color: Colors.orange),
          const SizedBox(height: 16),
          Text(me.value?['pending_family_name'] != null
              ? '${me.value!['pending_family_name']} family te join request pathano hoyeche.'
              : 'Join request pathano hoyeche.'),
          const Text('Family r keu approve korlei dhukte parba.'),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: () => routeAfterAuth(context, ref),
            child: const Text('Approve hoyeche kina check kori')),
          TextButton(
            onPressed: () async {
              await ref.read(apiProvider).clearToken();
              ref.invalidate(meProvider);
              if (context.mounted) context.go('/login');
            },
            child: const Text('Logout')),
        ]),
      )),
    );
  }
}
