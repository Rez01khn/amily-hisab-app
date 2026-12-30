import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/api_client.dart';
import '../core/models.dart';
import '../core/providers.dart';
import '../widgets/common.dart';

/// After login/register: family ache -> home, pending -> pending, na hole setup.
Future<void> routeAfterAuth(BuildContext context, WidgetRef ref) async {
  ref.invalidate(meProvider);
  final me = await ref.read(meProvider.future);
  if (!context.mounted) return;
  if (me == null) {
    context.go('/login');
  } else if (me['family'] != null) {
    context.go('/home');
  } else if (me['pending_family_name'] != null) {
    context.go('/pending');
  } else {
    context.go('/setup');
  }
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;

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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Icon(Icons.family_restroom, size: 64, color: Colors.teal),
            const SizedBox(height: 12),
            Text(s.appName, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 32),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: s.email, border: const OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _password, obscureText: true,
                decoration: InputDecoration(labelText: s.password, border: const OutlineInputBorder())),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, child: FilledButton(
              onPressed: _busy ? null : _login,
              child: Text(_busy ? '...' : s.login))),
            TextButton(
              onPressed: () => context.go('/register'),
              child: Text('${s.register} →')),
          ]),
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(s.register)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          TextField(controller: _name,
              decoration: InputDecoration(labelText: '${s.name} (app e ei naam-i dekhabe)',
                  border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _email, keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: s.email, border: const OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _password, obscureText: true,
              decoration: InputDecoration(labelText: '${s.password} (kompokkhe 8 character)',
                  border: const OutlineInputBorder())),
          const SizedBox(height: 20),
          SizedBox(width: double.infinity, child: FilledButton(
            onPressed: _busy ? null : _register,
            child: Text(_busy ? '...' : s.register))),
        ]),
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
