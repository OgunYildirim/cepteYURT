import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/demo_backend.dart';
import '../../data/providers.dart';

/// Yurt Memuru ve Sistem Yöneticisi için öğrenciden tamamen ayrı kurumsal giriş ekranı.
/// Atanan kullanıcı adı (veya kurumsal e-posta) + şifre ile herhangi bir ağdan giriş yapılır;
/// GSB Wi-Fi veya `.edu.tr` kontrolü uygulanmaz.
class StaffLoginScreen extends ConsumerStatefulWidget {
  const StaffLoginScreen({super.key});
  @override
  ConsumerState<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends ConsumerState<StaffLoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _busy = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final id = _identifier.text.trim();
    if (id.isEmpty) {
      return toast(context, 'Kullanıcı adı veya kurumsal e-posta girin.', error: true);
    }
    if (_password.text.isEmpty) {
      return toast(context, 'Şifrenizi girin.', error: true);
    }

    setState(() => _busy = true);
    try {
      if (!AppConfig.isConfigured) {
        final role = DemoBackend.instance.signInStaffDemo(
          identifier: id,
          password: _password.text,
        );
        ref.read(demoModeProvider.notifier).enable(role);
        ref.read(demoRoleProvider.notifier).setRole(role);
        ref.invalidate(profileProvider);
        ref.invalidate(staffTicketsProvider);
        ref.invalidate(myTicketsProvider);
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      } else {
        await ref.read(coreRepoProvider).staffSignIn(id, _password.text);
        if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } catch (err) {
      if (mounted) toast(context, errorMessage(err), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E3A5F),
        foregroundColor: Colors.white,
        title: const Text('Personel / Yönetici Girişi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17)),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E3A5F),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.admin_panel_settings_outlined, color: Colors.white, size: 42),
                  ),
                ),
                const SizedBox(height: 16),
                Text('cepteYURT Yönetim', textAlign: TextAlign.center, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text(
                  'Atanan kullanıcı adı veya kurumsal e-posta ve şifrenizle doğrudan giriş yapın.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _identifier,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username, AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Kullanıcı adı veya kurumsal e-posta',
                    hintText: 'memur.ilhanakinci veya yonetici',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _password,
                  obscureText: _obscure,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Şifre',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A5F)),
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Kurumsal Giriş Yap'),
                ),
                const SizedBox(height: 16),
                Card(
                  color: const Color(0xFF1E3A5F).withValues(alpha: 0.06),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.shield_outlined, size: 18, color: Color(0xFF1E3A5F)),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Yönetici ve yurt memurları için GSB Wi-Fi veya .edu.tr kontrolü uygulanmaz. '
                            'Yurt memurları 3 sekmeli görev paneline, yöneticiler ise 4 sekmeli merkezi yönetim paneline yönlendirilir.',
                            style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.35),
                          ),
                        ),
                      ]),
                      if (!AppConfig.isConfigured) ...[
                        const Divider(height: 16),
                        const Text(
                          'Demo kullanıcı adları (herhangi bir şifre):\n'
                          '• Yönetici: yonetici\n'
                          '• Yurt Memuru: memur.ilhanakinci veya memur.esrefbitlis',
                          style: TextStyle(fontSize: 11.5, color: Color(0xFF1E3A5F), fontWeight: FontWeight.w600, height: 1.4),
                        ),
                      ],
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
