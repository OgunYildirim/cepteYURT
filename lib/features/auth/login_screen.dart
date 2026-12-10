import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

enum _Mode { student, staffPassword, staffOtp }

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  _Mode _mode = _Mode.student;
  bool _codeSent = false;
  bool _busy = false;

  bool get _isStaff => _mode != _Mode.student;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  String? _validateEmail() {
    final e = _email.text.trim().toLowerCase();
    if (!e.contains('@')) return 'Geçerli bir e-posta adresi girin.';
    if (!_isStaff && !e.endsWith('.edu.tr')) {
      return 'Kayıt için üniversite e-postanız (.edu.tr uzantılı) gereklidir.';
    }
    return null;
  }

  Future<void> _submit() async {
    final err = _validateEmail();
    if (err != null) return toast(context, err, error: true);
    final repo = ref.read(coreRepoProvider);
    setState(() => _busy = true);
    try {
      if (_mode == _Mode.staffPassword) {
        await repo.staffSignIn(_email.text, _password.text);
      } else if (!_codeSent) {
        await repo.sendOtp(_email.text);
        if (mounted) {
          setState(() => _codeSent = true);
          toast(context, 'Doğrulama kodu e-posta adresinize gönderildi.');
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

  void _switch(_Mode m) => setState(() {
        _mode = m;
        _codeSent = false;
        _code.clear();
        _password.clear();
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final otpStep = _mode != _Mode.staffPassword && _codeSent;
    final buttonLabel = _mode == _Mode.staffPassword
        ? 'Giriş Yap'
        : otpStep
            ? 'Doğrula ve Giriş Yap'
            : 'Doğrulama Kodu Gönder';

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
                const SizedBox(height: 20),
                Text('Malatya Yurt', textAlign: TextAlign.center, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  _isStaff ? 'Personel Girişi' : 'Öğrenci kaydı / girişi',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(color: Colors.black54),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _email,
                  enabled: !otpStep,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: _isStaff ? 'Kurumsal e-posta' : 'Üniversite e-postası',
                    hintText: _isStaff ? 'ad.soyad@kurum.gov.tr' : 'ogrenci@universite.edu.tr',
                    prefixIcon: const Icon(Icons.mail_outline),
                  ),
                ),
                if (_mode == _Mode.staffPassword) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(labelText: 'Şifre', prefixIcon: Icon(Icons.lock_outline)),
                  ),
                ],
                if (otpStep) ...[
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
                if (otpStep)
                  TextButton(onPressed: _busy ? null : () => setState(() => _codeSent = false), child: const Text('E-postayı değiştir / kodu tekrar gönder')),
                if (!_isStaff)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'Yalnızca .edu.tr uzantılı üniversite e-postası ile kayıt olunabilir. '
                      'Adresinize gönderilen 6 haneli kod ile hesabınız “Doğrulanmış Öğrenci” olur.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
                    ),
                  ),
                if (_mode == _Mode.staffPassword)
                  TextButton(onPressed: () => _switch(_Mode.staffOtp), child: const Text('Şifremi bilmiyorum, e-posta koduyla gir')),
                const SizedBox(height: 24),
                const Divider(),
                TextButton.icon(
                  onPressed: () => _switch(_isStaff ? _Mode.student : _Mode.staffPassword),
                  icon: Icon(_isStaff ? Icons.school_outlined : Icons.badge_outlined),
                  label: Text(_isStaff ? 'Öğrenci girişine dön' : 'Personel Girişi'),
                ),
                const SizedBox(height: 12),
                Card(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Row(children: [
                        Icon(Icons.play_circle_outline, size: 18, color: AppColors.primary),
                        SizedBox(width: 6),
                        Text('Hızlı Demo / Sunum Modu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                      ]),
                      const SizedBox(height: 6),
                      const Text(
                        'Örnek Malatya yurt verileriyle tüm ekranları anında test edin:',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                      const SizedBox(height: 10),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        ActionChip(
                          avatar: const Icon(Icons.school_outlined, size: 16),
                          label: const Text('Öğrenci'),
                          onPressed: () => ref.read(demoModeProvider.notifier).enable(UserRole.student),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.support_agent, size: 16),
                          label: const Text('Yurt Memuru'),
                          onPressed: () => ref.read(demoModeProvider.notifier).enable(UserRole.staff),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.admin_panel_settings_outlined, size: 16),
                          label: const Text('Sistem Yöneticisi'),
                          onPressed: () => ref.read(demoModeProvider.notifier).enable(UserRole.admin),
                        ),
                      ]),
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
