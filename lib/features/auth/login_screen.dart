import 'package:flutter/foundation.dart';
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
/// - İlk Kayıt: GSB Wi-Fi ağı + Malatya konumu gereklidir. Ad Soyad, e-posta,
///   uygulama şifresi ve **GSB Wi-Fi T.C. + şifresi** alınarak bağlantı uygulama
///   içinde sessizce sağlanır ve yurt adı **Son Hareketler Listesi**nden otomatik çekilir.
///   (T.C. ve GSB şifresi yalnızca cihazda şifreli saklanır; sunuculara ASLA gönderilmez.)
/// - Sonraki Girişler: GSB Wi-Fi şartı olmadan herhangi bir ağdan e-posta + şifre (veya OTP) ile yapılır.
/// - Admin ve memur girişi ayrı `StaffLoginScreen` üzerinden kullanıcı adı + şifre ile yapılır.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  final _tc = TextEditingController();
  final _gsbPassword = TextEditingController();
  final _code = TextEditingController();

  _StudentAuthMode _mode = _StudentAuthMode.login;
  bool _useLoginOtp = false;
  bool _otpSent = false;
  bool _obscurePwd = true;
  bool _obscureConfirm = true;
  bool _obscureGsbPwd = true;
  bool _busy = false;
  String? _gsbStatusLine;
  String? _detectedDormName;

  @override
  void dispose() {
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    _tc.dispose();
    _gsbPassword.dispose();
    _code.dispose();
    super.dispose();
  }

  void _switchMode(_StudentAuthMode next) {
    if (_mode == next) return;
    setState(() {
      _mode = next;
      _useLoginOtp = false;
      _otpSent = false;
      _gsbStatusLine = null;
      _code.clear();
      _passwordConfirm.clear();
    });
  }

  void _enterLocalSession(UserRole role) {
    ref.read(demoModeProvider.notifier).enable(role);
    ref.read(demoRoleProvider.notifier).setRole(role);
    ref.invalidate(profileProvider);
    ref.invalidate(staffTicketsProvider);
    ref.invalidate(myTicketsProvider);
  }

  String? _validateEmail() {
    final e = _email.text.trim().toLowerCase();
    if (!e.contains('@') || !e.contains('.')) return 'Geçerli bir e-posta adresi girin.';
    return null;
  }

  Future<void> _submitLogin() async {
    final emailErr = _validateEmail();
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
          if (mounted) _enterLocalSession(UserRole.student);
        } else {
          await ref.read(coreRepoProvider).studentSignIn(e, pwd);
        }
      } else if (!_otpSent) {
        if (AppConfig.isConfigured) {
          await ref.read(coreRepoProvider).sendOtp(e);
        }
        if (mounted) {
          setState(() => _otpSent = true);
          toast(context, '6 haneli giriş kodu e-posta adresinize gönderildi.');
        }
      } else {
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.signInStudentDemo(email: e, password: 'otp');
          if (mounted) _enterLocalSession(UserRole.student);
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
        return toast(context, 'İlk kayıt için GSB Wi-Fi bağlantısı ve Malatya konumu gereklidir.', error: true);
      }
      final name = _fullName.text.trim();
      if (name.length < 3) {
        return toast(context, 'Lütfen adınızı ve soyadınızı girin.', error: true);
      }
      final emailErr = _validateEmail();
      if (emailErr != null) return toast(context, emailErr, error: true);
      if (_password.text.length < 6) {
        return toast(context, 'Şifre en az 6 karakter olmalıdır.', error: true);
      }
      if (_password.text != _passwordConfirm.text) {
        return toast(context, 'Şifreler birbiriyle eşleşmiyor.', error: true);
      }
      final tcClean = _tc.text.replaceAll(RegExp(r'[^0-9]'), '');
      final gsbPwd = _gsbPassword.text;
      if (!GsbWifiService.isValidTcKimlikNo(tcClean)) {
        return toast(context, 'Lütfen 11 haneli geçerli T.C. Kimlik Numaranızı girin.', error: true);
      }
      if (gsbPwd.isEmpty) {
        return toast(context, 'GSB Wi-Fi şifrenizi girin.', error: true);
      }

      setState(() {
        _busy = true;
        _gsbStatusLine = 'GSB Wi-Fi ağına bağlanılıyor ve yurt bilgisi alınıyor...';
      });
      try {
        // T.C. ve GSB Wi-Fi şifresi YALNIZCA cihazda şifreli kasada saklanır; sunucuya gönderilmez.
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          await GsbWifiService.savePortalCreds(tc: tcClean, password: gsbPwd);
        }

        String? dormName = wifi.portalLastActionsDorm ?? wifi.portalDormName;
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
          final portalRes = await GsbWifiService.connectPortalSilent(tc: tcClean, password: gsbPwd);
          if (portalRes.connected) {
            dormName = portalRes.dormName ?? dormName;
          } else if (portalRes.status == 'auth_error' || portalRes.status == 'captcha') {
            if (mounted) {
              setState(() => _gsbStatusLine = portalRes.message);
              toast(context, portalRes.message, error: true);
            }
            return;
          }
        }
        _detectedDormName = dormName;
        _tc.clear();
        _gsbPassword.clear();

        if (mounted) {
          setState(() {
            _gsbStatusLine = dormName != null && dormName.isNotEmpty
                ? 'GSB Wi-Fi bağlantısı sağlandı • $dormName'
                : 'GSB Wi-Fi bağlantısı doğrulandı.';
          });
        }

        final e = _email.text.trim().toLowerCase();
        final ssid = wifi.ssid ?? 'GSBWIFI';
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.registerStudentDemo(
            email: e,
            password: _password.text,
            wifiSsid: ssid,
            inMalatya: wifi.inMalatya,
            fullName: name,
            detectedDormName: dormName,
            lat: wifi.lat,
            lng: wifi.lng,
          );
        } else {
          await ref.read(coreRepoProvider).studentRegister(
                email: e,
                password: _password.text,
                wifiSsid: ssid,
                inMalatya: wifi.inMalatya,
                fullName: name,
                detectedDormName: dormName,
                lat: wifi.lat,
                lng: wifi.lng,
              );
        }
        if (mounted) {
          setState(() => _otpSent = true);
          toast(context, '6 haneli doğrulama kodu e-posta adresinize gönderildi.');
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
          final dormNote = _detectedDormName != null ? ' • $_detectedDormName' : '';
          toast(context, 'GSB Wi-Fi ilk kaydınız tamamlandı$dormNote.');
          _enterLocalSession(UserRole.student);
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
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final muted = mutedTextColor(context);
    final isRegister = _mode == _StudentAuthMode.register;
    final wifiAsync = ref.watch(gsbWifiStatusProvider);
    final wifi = wifiAsync.value ??
        const GsbWifiStatus(
          connected: false,
          message: 'GSB Wi-Fi bağlantısı kontrol ediliyor...',
        );

    final liveDorm = (_detectedDormName?.trim().isNotEmpty == true)
        ? _detectedDormName!.trim()
        : (wifi.portalLastActionsDorm?.trim().isNotEmpty == true
            ? wifi.portalLastActionsDorm!.trim()
            : (wifi.portalDormName?.trim().isNotEmpty == true ? wifi.portalDormName!.trim() : null));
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
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primarySoft]),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 38),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'cepteYURT',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
                ),
                const SizedBox(height: 4),
                Text(
                  'Malatya Yurt Öğrencileri Platformu',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted),
                ),
                const SizedBox(height: 8),
                Center(
                  child: Pill(
                    'Öğrenci Kaydı ve Girişi',
                    color: scheme.primary,
                    icon: Icons.school_outlined,
                  ),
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
                    liveLine: _gsbStatusLine,
                    onRetry: () => ref.invalidate(gsbWifiStatusProvider),
                    onRequestPermission: () async {
                      await GsbWifiService.requestLocationPermission();
                      ref.invalidate(gsbWifiStatusProvider);
                    },
                    onOpenLocationSettings: () async {
                      await GsbWifiService.openLocationSettings();
                      ref.invalidate(gsbWifiStatusProvider);
                    },
                  ),
                  const SizedBox(height: 14),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: scheme.primary.withValues(alpha: isDark ? 0.14 : 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.primary.withValues(alpha: isDark ? 0.34 : 0.18)),
                    ),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(Icons.public, size: 18, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'GSB Wi-Fi ile bir kez kayıt olduysanız mobil veri veya farklı ağlardan da güvenle giriş yapabilirsiniz.',
                          style: TextStyle(fontSize: 12, color: scheme.onSurface, height: 1.35),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 14),
                ],
                if (isRegister && !_otpSent) ...[
                  TextField(
                    controller: _fullName,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Ad Soyad',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _email,
                  enabled: !_otpSent,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: 'E-posta adresi',
                    hintText: 'ornek@gmail.com veya ogrenci@inonu.edu.tr',
                    helperText: isRegister ? '.edu.tr zorunlu değil; istersen profilden doğrulayabilirsin.' : null,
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
                    textInputAction: TextInputAction.next,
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
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          Icon(Icons.wifi_tethering_rounded, color: scheme.primary, size: 19),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'GSB Wi-Fi Bağlantı Bilgileri',
                              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: scheme.onSurface),
                            ),
                          ),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                          'T.C. ve GSB Wi-Fi şifreniz yalnızca cihazınızda şifreli tutulur; sunucularımıza gönderilmez ve tarafımızca görülmez. Hem otomatik bağlantı hem de yurt adınızı çekmek için kullanılır.',
                          style: TextStyle(fontSize: 11.8, color: muted, height: 1.35),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _tc,
                          keyboardType: TextInputType.number,
                          maxLength: 11,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'T.C. Kimlik Numarası (GSB Wi-Fi)',
                            hintText: '11 haneli T.C. Kimlik No',
                            prefixIcon: Icon(Icons.badge_outlined),
                            counterText: '',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _gsbPassword,
                          obscureText: _obscureGsbPwd,
                          onSubmitted: (_) => _submitRegister(wifi),
                          decoration: InputDecoration(
                            labelText: 'GSB Wi-Fi Şifresi',
                            prefixIcon: const Icon(Icons.key_outlined),
                            suffixIcon: IconButton(
                              tooltip: _obscureGsbPwd ? 'Şifreyi göster' : 'Şifreyi gizle',
                              icon: Icon(_obscureGsbPwd ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscureGsbPwd = !_obscureGsbPwd),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          key: ValueKey('reg-dorm-${liveDorm ?? "pending"}'),
                          initialValue: liveDorm ?? 'GSB bağlantısı sonrası otomatik alınacak',
                          readOnly: true,
                          enabled: false,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: liveDorm != null ? FontWeight.w700 : FontWeight.w500,
                            color: liveDorm != null ? scheme.onSurface : muted,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Kaldığı Yurt (GSB’den otomatik)',
                            prefixIcon: Icon(
                              Icons.lock_outline_rounded,
                              color: liveDorm != null ? (isDark ? const Color(0xFF5FC29A) : AppColors.success) : muted,
                            ),
                            helperText: liveDorm != null
                                ? 'GSB Wi-Fi bilgilerinden doğrulandı — değiştirilemez.'
                                : 'Kayıt başlatıldığında GSB Wi-Fi’den otomatik çekilir.',
                            disabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: liveDorm != null
                                    ? (isDark ? const Color(0xFF5FC29A) : AppColors.success).withValues(alpha: 0.45)
                                    : subtleBorderColor(context),
                              ),
                            ),
                          ),
                        ),
                      ]),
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
                    decoration: const InputDecoration(
                      labelText: '6 haneli doğrulama kodu',
                      helperText: 'E-posta gelen kutunuzu (ve spam klasörünü) kontrol edin.',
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
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'GSB Wi-Fi ve Malatya konumu doğrulanmadan ilk kayıt butonu açılmaz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: scheme.error, fontWeight: FontWeight.w600),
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
                const SizedBox(height: 18),
                const Divider(),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StaffLoginScreen())),
                  icon: const Icon(Icons.admin_panel_settings_outlined),
                  label: const Text('Personel / Yönetici Girişi'),
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(46)),
                ),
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
    this.liveLine,
    required this.onRetry,
    required this.onRequestPermission,
    required this.onOpenLocationSettings,
  });

  final GsbWifiStatus status;
  final bool loading;
  final String? liveLine;
  final VoidCallback onRetry;
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenLocationSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = status.connected
        ? (isDark ? const Color(0xFF5FC29A) : AppColors.success)
        : (isDark ? const Color(0xFFE08585) : AppColors.danger);

    return Card(
      color: accent.withValues(alpha: isDark ? 0.14 : 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent.withValues(alpha: isDark ? 0.42 : 0.32)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(
              loading
                  ? Icons.wifi_find
                  : status.connected
                      ? Icons.verified_user_outlined
                      : Icons.wifi_off_rounded,
              color: accent,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  status.connected ? 'GSB Wi-Fi ve Malatya Doğrulandı' : 'GSB Wi-Fi ve Malatya Konumu Gerekli',
                  style: TextStyle(fontWeight: FontWeight.w700, color: accent, fontSize: 13.5),
                ),
                const SizedBox(height: 3),
                Text(
                  liveLine ?? status.message,
                  style: TextStyle(fontSize: 12, color: scheme.onSurface, height: 1.35),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Pill(
              'GSB Wi-Fi',
              color: status.isGsbWifi ? (isDark ? const Color(0xFF5FC29A) : AppColors.success) : (isDark ? const Color(0xFFE08585) : AppColors.danger),
              icon: status.isGsbWifi ? Icons.check_circle_outline : Icons.wifi_off,
            ),
            Pill(
              'Konum: Malatya',
              color: status.inMalatya ? (isDark ? const Color(0xFF5FC29A) : AppColors.success) : (isDark ? const Color(0xFFE08585) : AppColors.danger),
              icon: status.inMalatya ? Icons.location_on_outlined : Icons.location_off_outlined,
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
            if (status.locationServiceDisabled)
              FilledButton.tonalIcon(
                onPressed: onOpenLocationSettings,
                icon: const Icon(Icons.gps_fixed, size: 16),
                label: const Text('Konumu Aç'),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(0, 34),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}
