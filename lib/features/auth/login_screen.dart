import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../core/gsb_wifi_service.dart';
import '../../data/demo_backend.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'staff_login_screen.dart';

enum _StudentAuthMode { login, register }

/// Öğrenci Giriş ve İlk Kayıt Ekranı.
/// - İlk Kayıt: Yalnızca GSB Wi-Fi ağına bağlıyken `.edu.tr` + şifre + 6 haneli e-posta OTP ile yapılır.
/// - Sonraki Girişler: GSB Wi-Fi şartı olmadan herhangi bir ağdan e-posta + şifre (veya e-posta OTP) ile yapılır.
/// - Admin ve memur girişi ayrı `StaffLoginScreen` üzerinden kullanıcı adı + şifre ile yapılır.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  final _code = TextEditingController();

  _StudentAuthMode _mode = _StudentAuthMode.login;
  bool _useLoginOtp = false;
  bool _otpSent = false;
  bool _obscurePwd = true;
  bool _obscureConfirm = true;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    _code.dispose();
    super.dispose();
  }

  void _switchMode(_StudentAuthMode next) {
    if (_mode == next) return;
    setState(() {
      _mode = next;
      _useLoginOtp = false;
      _otpSent = false;
      _code.clear();
      _passwordConfirm.clear();
    });
  }

  void _enterDemo(UserRole role) {
    ref.read(demoModeProvider.notifier).enable(role);
    ref.read(demoRoleProvider.notifier).setRole(role);
    ref.invalidate(profileProvider);
    ref.invalidate(staffTicketsProvider);
    ref.invalidate(myTicketsProvider);
  }

  String? _validateEmail({required bool requireEdu}) {
    final e = _email.text.trim().toLowerCase();
    if (!e.contains('@')) return 'Geçerli bir e-posta adresi girin.';
    if (requireEdu && !e.endsWith('.edu.tr')) {
      return 'İlk kayıt için üniversite e-postanız (.edu.tr uzantılı) gereklidir.';
    }
    return null;
  }

  Future<void> _submitLogin() async {
    final emailErr = _validateEmail(requireEdu: false);
    if (emailErr != null) return toast(context, emailErr, error: true);
    final e = _email.text.trim().toLowerCase();
    final pwd = _password.text;

    if (!_useLoginOtp && pwd.isEmpty) {
      return toast(context, 'Şifrenizi girin.', error: true);
    }
    if (_useLoginOtp && _otpSent && _code.text.trim().length < 6) {
      return toast(context, '6 haneli doğrulama kodunu girin.', error: true);
    }

    setState(() => _busy = true);
    try {
      if (!_useLoginOtp) {
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.signInStudentDemo(email: e, password: pwd);
          if (mounted) _enterDemo(UserRole.student);
        } else {
          await ref.read(coreRepoProvider).studentSignIn(e, pwd);
        }
      } else if (!_otpSent) {
        if (AppConfig.isConfigured) {
          await ref.read(coreRepoProvider).sendOtp(e);
        }
        if (mounted) {
          setState(() => _otpSent = true);
          toast(
            context,
            AppConfig.isConfigured
                ? '6 haneli giriş kodu e-posta adresinize gönderildi.'
                : 'Demo modu: Herhangi bir 6 haneli kod (örn. 123456) ile giriş yapabilirsiniz.',
          );
        }
      } else {
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.signInStudentDemo(email: e, password: 'otp');
          if (mounted) _enterDemo(UserRole.student);
        } else {
          await ref.read(coreRepoProvider).verifyOtp(e, _code.text);
        }
      }
    } catch (err) {
      if (mounted) toast(context, errorMessage(err), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitRegister(GsbWifiStatus wifi) async {
    if (!_otpSent) {
      if (!wifi.connected) {
        return toast(context, 'İlk kayıt için GSB Wi-Fi ağına bağlı olmanız zorunludur.', error: true);
      }
      final emailErr = _validateEmail(requireEdu: true);
      if (emailErr != null) return toast(context, emailErr, error: true);
      if (_password.text.length < 6) {
        return toast(context, 'Şifre en az 6 karakter olmalıdır.', error: true);
      }
      if (_password.text != _passwordConfirm.text) {
        return toast(context, 'Şifreler birbiriyle eşleşmiyor.', error: true);
      }

      setState(() => _busy = true);
      try {
        final e = _email.text.trim().toLowerCase();
        final ssid = wifi.ssid ?? 'GSBWIFI';
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.registerStudentDemo(email: e, password: _password.text, wifiSsid: ssid);
        } else {
          await ref.read(coreRepoProvider).studentRegister(
                email: e,
                password: _password.text,
                wifiSsid: ssid,
              );
        }
        if (mounted) {
          setState(() => _otpSent = true);
          toast(
            context,
            AppConfig.isConfigured
                ? '6 haneli doğrulama kodu .edu.tr e-postanıza gönderildi.'
                : 'Demo modu: E-posta gönderimi simüle edildi. 6 haneli kod (örn. 123456) girin.',
          );
        }
      } catch (err) {
        if (mounted) toast(context, errorMessage(err), error: true);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    if (_code.text.trim().length < 6) {
      return toast(context, '6 haneli doğrulama kodunu girin.', error: true);
    }

    setState(() => _busy = true);
    try {
      final e = _email.text.trim().toLowerCase();
      if (!AppConfig.isConfigured) {
        DemoBackend.instance.verifySignupOtpDemo(email: e, code: _code.text);
        if (mounted) {
          toast(context, 'GSB Wi-Fi ilk kaydınız ve e-posta doğrulamanız tamamlandı.');
          _enterDemo(UserRole.student);
        }
      } else {
        await ref.read(coreRepoProvider).verifySignupOtp(e, _code.text);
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
    final isRegister = _mode == _StudentAuthMode.register;
    final wifiAsync = ref.watch(gsbWifiStatusProvider);
    final wifi = wifiAsync.value ??
        const GsbWifiStatus(
          connected: false,
          message: 'GSB Wi-Fi bağlantısı kontrol ediliyor...',
        );
    final demoConnected = ref.watch(gsbDemoConnectedProvider);

    final registerBlocked = isRegister && !_otpSent && !wifi.connected;
    final buttonLabel = isRegister
        ? (_otpSent ? 'Kodu Doğrula ve Hesabı Aç' : 'Kayıt Ol ve Kod Gönder')
        : (_useLoginOtp
            ? (_otpSent ? 'Doğrula ve Giriş Yap' : 'Tek Kullanımlık Kod Gönder')
            : 'Giriş Yap');

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF14B8A6)]),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 42),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'cepteYURT',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'Malatya Yurt Öğrencileri Platformu',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: Colors.black54),
                ),
                const SizedBox(height: 6),
                const Center(
                  child: Pill('Öğrenci Kaydı ve Girişi', color: AppColors.primary, icon: Icons.school_outlined),
                ),
                const SizedBox(height: 20),
                SegmentedButton<_StudentAuthMode>(
                  segments: const [
                    ButtonSegment(
                      value: _StudentAuthMode.login,
                      label: Text('Giriş Yap'),
                      icon: Icon(Icons.login, size: 18),
                    ),
                    ButtonSegment(
                      value: _StudentAuthMode.register,
                      label: Text('İlk Kayıt'),
                      icon: Icon(Icons.wifi_lock, size: 18),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => _switchMode(s.first),
                ),
                const SizedBox(height: 16),
                if (isRegister) ...[
                  _GsbWifiCard(
                    status: wifi,
                    loading: wifiAsync.isLoading,
                    showDemoToggle: !AppConfig.isConfigured,
                    demoConnected: demoConnected,
                    onToggleDemo: (v) => ref.read(gsbDemoConnectedProvider.notifier).setConnected(v),
                    onRetry: () => ref.invalidate(gsbWifiStatusProvider),
                    onRequestPermission: () async {
                      await GsbWifiService.requestLocationPermission();
                      ref.invalidate(gsbWifiStatusProvider);
                    },
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.16)),
                    ),
                    child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.public, size: 18, color: AppColors.primary),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'GSB Wi-Fi ile bir kez kayıt olduysanız mobil veri veya farklı ağlardan da güvenle giriş yapabilirsiniz.',
                          style: TextStyle(fontSize: 12, color: Colors.black87, height: 1.3),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                ],
                TextField(
                  controller: _email,
                  enabled: !_otpSent,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: 'Üniversite e-postası (.edu.tr)',
                    hintText: 'ogrenci@inonu.edu.tr',
                    prefixIcon: const Icon(Icons.mail_outline),
                    enabled: !_otpSent,
                  ),
                ),
                if ((!isRegister && !_useLoginOtp) || (isRegister && !_otpSent)) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _password,
                    obscureText: _obscurePwd,
                    textInputAction: isRegister ? TextInputAction.next : TextInputAction.done,
                    onSubmitted: (_) {
                      if (!isRegister) _submitLogin();
                    },
                    decoration: InputDecoration(
                      labelText: isRegister ? 'Şifre (en az 6 karakter)' : 'Şifre',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _obscurePwd ? 'Şifreyi göster' : 'Şifreyi gizle',
                        icon: Icon(_obscurePwd ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
                      ),
                    ),
                  ),
                ],
                if (isRegister && !_otpSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passwordConfirm,
                    obscureText: _obscureConfirm,
                    onSubmitted: (_) => _submitRegister(wifi),
                    decoration: InputDecoration(
                      labelText: 'Şifre Tekrar',
                      prefixIcon: const Icon(Icons.lock_reset_outlined),
                      suffixIcon: IconButton(
                        tooltip: _obscureConfirm ? 'Şifreyi göster' : 'Şifreyi gizle',
                        icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),
                  ),
                ],
                if (_otpSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _code,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.w700),
                    decoration: InputDecoration(
                      labelText: '6 haneli doğrulama kodu',
                      helperText: AppConfig.isConfigured
                          ? 'E-posta gelen kutunuzu (ve spam klasörünü) kontrol edin.'
                          : 'Demo doğrulama kodu: herhangi 6 hane (örn. 123456)',
                      counterText: '',
                    ),
                    onSubmitted: (_) => isRegister ? _submitRegister(wifi) : _submitLogin(),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: (_busy || registerBlocked)
                      ? null
                      : () => isRegister ? _submitRegister(wifi) : _submitLogin(),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(buttonLabel),
                ),
                if (registerBlocked)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'GSB Wi-Fi bağlantısı doğrulanmadan ilk kayıt butonu açılmaz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: AppColors.danger, fontWeight: FontWeight.w600),
                    ),
                  ),
                if (_otpSent)
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _otpSent = false;
                              _code.clear();
                            }),
                    child: const Text('Bilgileri düzenle / geri dön'),
                  )
                else if (!isRegister)
                  TextButton(
                    onPressed: () => setState(() {
                      _useLoginOtp = !_useLoginOtp;
                      _otpSent = false;
                      _code.clear();
                    }),
                    child: Text(_useLoginOtp ? 'Şifre ile giriş yap' : 'Şifremi unuttum / E-posta koduyla giriş'),
                  ),
                if (!AppConfig.isConfigured && !isRegister)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Demo öğrenci hesabı: ogun.yildirim@inonu.edu.tr (herhangi bir şifre)',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(color: Colors.black54),
                    ),
                  ),
                const SizedBox(height: 18),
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
                          'Supabase bağlantısı henüz aktif değil. Üç ayrı rol arayüzünü tek tıkla inceleyin:',
                          style: TextStyle(fontSize: 11.5, color: Colors.black54),
                        ),
                        const SizedBox(height: 10),
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          ActionChip(
                            avatar: const Icon(Icons.school_outlined, size: 16),
                            label: const Text('Öğrenci Paneli'),
                            onPressed: () => _enterDemo(UserRole.student),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.support_agent, size: 16),
                            label: const Text('Yurt Memuru'),
                            onPressed: () => _enterDemo(UserRole.staff),
                          ),
                          ActionChip(
                            avatar: const Icon(Icons.admin_panel_settings_outlined, size: 16),
                            label: const Text('Sistem Yöneticisi'),
                            onPressed: () => _enterDemo(UserRole.admin),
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

class _GsbWifiCard extends StatelessWidget {
  const _GsbWifiCard({
    required this.status,
    required this.loading,
    required this.showDemoToggle,
    required this.demoConnected,
    required this.onToggleDemo,
    required this.onRetry,
    required this.onRequestPermission,
  });

  final GsbWifiStatus status;
  final bool loading;
  final bool showDemoToggle;
  final bool demoConnected;
  final ValueChanged<bool> onToggleDemo;
  final VoidCallback onRetry;
  final VoidCallback onRequestPermission;

  @override
  Widget build(BuildContext context) {
    final accent = status.connected ? AppColors.success : AppColors.danger;
    return Card(
      color: accent.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(
              loading
                  ? Icons.wifi_find
                  : status.connected
                      ? Icons.wifi_protected_setup
                      : Icons.wifi_off_rounded,
              color: accent,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  status.connected ? 'GSB Wi-Fi Doğrulandı' : 'GSB Wi-Fi Bağlantısı Gerekli',
                  style: TextStyle(fontWeight: FontWeight.w800, color: accent, fontSize: 13.5),
                ),
                const SizedBox(height: 3),
                Text(
                  status.message,
                  style: const TextStyle(fontSize: 12, color: Colors.black87, height: 1.3),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            OutlinedButton.icon(
              onPressed: loading ? null : onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Yeniden Kontrol Et'),
              style: OutlinedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                minimumSize: const Size(0, 34),
              ),
            ),
            if (status.permissionMissing)
              FilledButton.tonalIcon(
                onPressed: onRequestPermission,
                icon: const Icon(Icons.location_on_outlined, size: 16),
                label: const Text('Konum İzni Ver'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(0, 34),
                ),
              ),
          ]),
          if (showDemoToggle) ...[
            const Divider(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: const Text(
                'GSB Wi-Fi Bağlantı Simülasyonu (Demo)',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Kayıt engelini ve doğrulama akışını canlı sunucusuz test edin.',
                style: TextStyle(fontSize: 11),
              ),
              value: demoConnected,
              onChanged: onToggleDemo,
            ),
          ],
        ]),
      ),
    );
  }
}
