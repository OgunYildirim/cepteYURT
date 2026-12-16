import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';

/// Yurt Memuru ve Sistem Yöneticisi için öğrenciden tamamen ayrı kurumsal giriş ekranı.
/// Yeni kayıt bu ekrandan yapılamaz; yalnızca `staff_invites` tablosunda tanımlı hesaplar giriş yapabilir.
class StaffLoginScreen extends ConsumerStatefulWidget {
  const StaffLoginScreen({super.key});
  @override
  ConsumerState<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends ConsumerState<StaffLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _useOtp = false;
  bool _codeSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final e = _email.text.trim().toLowerCase();
    if (!e.contains('@')) return toast(context, 'Geçerli bir kurumsal e-posta girin.', error: true);
    final repo = ref.read(coreRepoProvider);
    setState(() => _busy = true);
    try {
      if (!_useOtp) {
        if (_password.text.isEmpty) {
          toast(context, 'Şifrenizi girin.', error: true);
        } else {
          await repo.staffSignIn(e, _password.text);
          if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
        }
      } else if (!_codeSent) {
        await repo.sendOtp(e);
        if (mounted) {
          setState(() => _codeSent = true);
          toast(context, 'Tek kullanımlık kod kurumsal e-postanıza gönderildi.');
        }
      } else {
        if (_code.text.trim().length < 6) {
          toast(context, '6 haneli kodu girin.', error: true);
        } else {
          await repo.verifyOtp(e, _code.text);
          if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
        }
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
                  'Yalnızca sistem yöneticisi tarafından yetkilendirilmiş yurt memurları ve yöneticiler giriş yapabilir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontSize: 13),
                ),
                const SizedBox(height: 24),
                TextField(
                  controller: _email,
                  enabled: !(_useOtp && _codeSent),
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(
                    labelText: 'Kurumsal e-posta',
                    hintText: 'memur@kyk.gov.tr',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                if (!_useOtp)
                  TextField(
                    controller: _password,
                    obscureText: true,
                    onSubmitted: (_) => _submit(),
                    decoration: const InputDecoration(
                      labelText: 'Şifre',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                  )
                else if (_codeSent)
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, letterSpacing: 8),
                    decoration: const InputDecoration(labelText: '6 haneli OTP kodu', counterText: ''),
                    onSubmitted: (_) => _submit(),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1E3A5F)),
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(!_useOtp
                          ? 'Kurumsal Giriş Yap'
                          : _codeSent
                              ? 'Doğrula ve Giriş Yap'
                              : 'OTP Kodu Gönder'),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    _useOtp = !_useOtp;
                    _codeSent = false;
                    _code.clear();
                    _password.clear();
                  }),
                  child: Text(_useOtp ? 'Şifre ile giriş yap' : 'Şifremi bilmiyorum, e-posta OTP ile gir'),
                ),
                const SizedBox(height: 16),
                Card(
                  color: const Color(0xFF1E3A5F).withValues(alpha: 0.06),
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.shield_outlined, size: 18, color: Color(0xFF1E3A5F)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Güvenlik: Personel hesapları öğrenci kayıt ekranından oluşturulamaz. '
                          'Yurt memurları girişte doğrudan 3 sekmeli görev paneline, sistem yöneticileri ise '
                          '4 sekmeli merkezi yönetim paneline yönlendirilir.',
                          style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.35),
                        ),
                      ),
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
