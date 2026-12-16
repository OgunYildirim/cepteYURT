import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'staff_login_screen.dart';

/// Öğrenci Kayıt / Giriş Ekranı (.edu.tr + 6 haneli OTP).
/// Yurt memuru ve sistem yöneticisi girişi ayrı `StaffLoginScreen` üzerinden yapılır.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  String? _validateEmail() {
    final e = _email.text.trim().toLowerCase();
    if (!e.contains('@')) return 'Geçerli bir e-posta adresi girin.';
    if (!e.endsWith('.edu.tr')) {
      return 'Kayıt için üniversite e-postanız (.edu.tr uzantılı) gereklidir.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validateEmail();
    if (err != null) return toast(context, err, error: true);
    if (!AppConfig.isConfigured) {
      return toast(context, 'Canlı Supabase bağlantısı henüz yapılandırılmadı. Aşağıdaki Önizleme / Demo butonlarıyla tüm panelleri inceleyebilirsiniz.');
    }
    final repo = ref.read(coreRepoProvider);
    setState(() => _busy = true);
    try {
      if (!_codeSent) {
        await repo.sendOtp(_email.text);
        if (mounted) {
          setState(() => _codeSent = true);
          toast(context, '6 haneli doğrulama kodu e-posta adresinize gönderildi.');
        }
      } else {
        if (_code.text.trim().length < 6) {
          toast(context, '6 haneli kodu girin.', error: true);
        } else {
          await repo.verifyOtp(_email.text, _code.text);
        }
      }
    } catch (e) {
      if (mounted) toast(context, errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final buttonLabel = _codeSent ? 'Doğrula ve Giriş Yap' : 'Doğrulama Kodu Gönder';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF14B8A6)]),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 44),
                  ),
                ),
                const SizedBox(height: 18),
                Text('cepteYURT', textAlign: TextAlign.center, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                const SizedBox(height: 4),
                Text(
                  'Malatya Yurt Öğrencileri Platformu',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.black54),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Pill('Öğrenci Kaydı ve Girişi', color: AppColors.primary, icon: Icons.school_outlined),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _email,
                  enabled: !_codeSent,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Üniversite e-postası',
                    hintText: 'ogrenci@inonu.edu.tr',
                    prefixIcon: Icon(Icons.mail_outline),
                  ),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, letterSpacing: 8),
                    decoration: const InputDecoration(labelText: '6 haneli doğrulama kodu', counterText: ''),
                    onSubmitted: (_) => _submit(),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(buttonLabel),
                ),
                if (_codeSent)
                  TextButton(
                    onPressed: _busy ? null : () => setState(() => _codeSent = false),
                    child: const Text('E-postayı değiştir / kodu tekrar gönder'),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Yalnızca .edu.tr uzantılı kurumsal üniversite e-postası ile kayıt olunabilir. '
                    'Kod doğrulandığında hesabınız “Doğrulanmış Öğrenci” statüsü kazanır.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StaffLoginScreen())),
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: const Text('Personel / Yönetici Girişi'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                ),
                if (!AppConfig.isConfigured) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: AppColors.primary.withValues(alpha: 0.06),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        const Row(children: [
                          Icon(Icons.science_outlined, size: 18, color: AppColors.primary),
                          SizedBox(width: 6),
                          Expanded(child: Text('Canlı Önizleme / Demo Modu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
                        ]),
                        const SizedBox(height: 4),
                        const Text(
                          'Supabase bağlantısı henüz aktif değil. Üç ayrı rol arayüzünü yerel verilerle inceleyin:',
                          style: TextStyle(fontSize: 11.5, color: Colors.black54),
                        ),
                        const SizedBox(height: 10),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          ActionChip(
                            avatar: const Icon(Icons.school_outlined, size: 16),
                            label: const Text('Öğrenci Paneli'),
                            onPressed: () {
                              ref.read(demoModeProvider.notifier).enable(UserRole.student);
                              ref.read(demoRoleProvider.notifier).setRole(UserRole.student);
                            },
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.support_agent, size: 16),
                            label: const Text('Yurt Memuru'),
                            onPressed: () {
                              ref.read(demoModeProvider.notifier).enable(UserRole.staff);
                              ref.read(demoRoleProvider.notifier).setRole(UserRole.staff);
                            },
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.admin_panel_settings_outlined, size: 16),
                            label: const Text('Sistem Yöneticisi'),
                            onPressed: () {
                              ref.read(demoModeProvider.notifier).enable(UserRole.admin);
                              ref.read(demoRoleProvider.notifier).setRole(UserRole.admin);
                            },
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
