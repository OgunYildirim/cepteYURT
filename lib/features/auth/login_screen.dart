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
/// - İlk Kayıt: 3 net kartlı (1. Ağ & Konum, 2. Hesap Bilgileri, 3. GSB Wi-Fi & Otomatik Yurt)
///   kullanıcı odaklı kurulum akışı. T.C. ve GSB şifresi yalnızca cihazda şifreli saklanır;
///   sunuculara ASLA gönderilmez.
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
    final successColor = isDark ? const Color(0xFF5FC29A) : AppColors.success;
    final errorColor = isDark ? const Color(0xFFE08585) : AppColors.danger;

    final registerBlocked = isRegister && !_otpSent && !wifi.connected;
    final buttonLabel = isRegister
        ? (_otpSent ? 'Kodu Doğrula ve Hesabı Aç' : 'Kayıt Ol ve Kod Gönder')
        : (_useLoginOtp
            ? (_otpSent ? 'Doğrula ve Giriş Yap' : 'Tek Kullanımlık Kod Gönder')
            : 'Giriş Yap');

    final accountDone = _fullName.text.trim().length >= 3 &&
        _email.text.contains('@') &&
        _password.text.length >= 6 &&
        _password.text == _passwordConfirm.text;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // Marka Başlığı
                Center(
                  child: Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.primary, AppColors.primarySoft],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 34),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'cepteYURT',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.6),
                ),
                const SizedBox(height: 3),
                Text(
                  'Malatya Yurt Öğrencileri Platformu',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: muted, fontSize: 13),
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

                // Mod Seçici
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
                      icon: Icon(Icons.wifi_lock_outlined, size: 18),
                    ),
                  ],
                  selected: {_mode},
                  onSelectionChanged: (s) => _switchMode(s.first),
                ),
                const SizedBox(height: 16),

                // ------------------ İLK KAYIT: Tek Ekranda Sade Kart Düzeni ------------------
                if (isRegister) ...[
                  if (_otpSent) ...[
                    // OTP Onay Kartı
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Row(children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.mark_email_read_outlined, color: scheme.primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(
                                  'E-posta Doğrulaması',
                                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: scheme.onSurface),
                                ),
                                Text(
                                  _email.text.trim().toLowerCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12, color: muted),
                                ),
                              ]),
                            ),
                          ]),
                          if (liveDorm != null) ...[
                            const SizedBox(height: 12),
                            Wrap(spacing: 6, runSpacing: 6, children: [
                              Pill('Yurt: $liveDorm', color: successColor, icon: Icons.lock_outline_rounded),
                            ]),
                          ],
                          const SizedBox(height: 14),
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
                            onSubmitted: (_) => _submitRegister(wifi),
                          ),
                        ]),
                      ),
                    ),
                  ] else ...[
                    // Adım 1: Ağ & Konum Doğrulaması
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
                    const SizedBox(height: 12),

                    // Hesap Bilgileri Kartı
                    _FormSectionCard(
                      icon: Icons.person_outline_rounded,
                      title: 'Hesap Bilgileri',
                      subtitle: 'Uygulamaya sonraki girişlerinizde kullanacağınız bilgiler',
                      done: accountDone,
                      children: [
                        TextField(
                          controller: _fullName,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Ad Soyad',
                            hintText: 'Adınız ve soyadınız',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _email,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'E-posta adresi',
                            hintText: 'ornek@gmail.com veya ogrenci@inonu.edu.tr',
                            helperText: '.edu.tr zorunlu değil; istersen profilden doğrulayabilirsin.',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _password,
                          obscureText: _obscurePwd,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Şifre (en az 6 karakter)',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _obscurePwd ? 'Şifreyi göster' : 'Şifreyi gizle',
                              icon: Icon(_obscurePwd ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordConfirm,
                          obscureText: _obscureConfirm,
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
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
                    ),
                    const SizedBox(height: 12),

                    // GSB Wi-Fi & Otomatik Yurt Kartı
                    _FormSectionCard(
                      icon: Icons.wifi_tethering_rounded,
                      title: 'GSB Wi-Fi & Yurt Doğrulama',
                      subtitle: 'Tek seferlik bağlantı ve yurt adınızı otomatik alma',
                      trailing: Pill('Cihazda Şifreli', color: successColor, icon: Icons.verified_user_outlined),
                      done: liveDorm != null,
                      children: [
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
                        const SizedBox(height: 12),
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
                        const SizedBox(height: 12),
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
                              color: liveDorm != null ? successColor : muted,
                            ),
                            helperText: liveDorm != null
                                ? 'GSB Wi-Fi bilgilerinden doğrulandı — değiştirilemez.'
                                : 'Kayıt başlatıldığında GSB Wi-Fi’den otomatik çekilir.',
                            disabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: liveDorm != null
                                    ? successColor.withValues(alpha: 0.45)
                                    : subtleBorderColor(context),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                          decoration: BoxDecoration(
                            color: successColor.withValues(alpha: isDark ? 0.12 : 0.06),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: successColor.withValues(alpha: isDark ? 0.3 : 0.2)),
                          ),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(Icons.shield_outlined, size: 17, color: successColor),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'T.C. ve GSB Wi-Fi şifreniz yalnızca cihazınızda şifreli saklanır; sunucularımıza gönderilmez ve tarafımızca görülmez.',
                                style: TextStyle(fontSize: 11.5, color: scheme.onSurface, height: 1.35),
                              ),
                            ),
                          ]),
                        ),
                      ],
                    ),
                  ],
                ] else ...[
                  // ------------------ GİRİŞ YAP ------------------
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
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        TextField(
                          controller: _email,
                          enabled: !_otpSent,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'E-posta adresi',
                            hintText: 'ornek@gmail.com veya ogrenci@inonu.edu.tr',
                            prefixIcon: Icon(Icons.mail_outline_rounded),
                          ),
                        ),
                        if (!_useLoginOtp) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _password,
                            obscureText: _obscurePwd,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submitLogin(),
                            decoration: InputDecoration(
                              labelText: 'Şifre',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                tooltip: _obscurePwd ? 'Şifreyi göster' : 'Şifreyi gizle',
                                icon: Icon(_obscurePwd ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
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
                            decoration: const InputDecoration(
                              labelText: '6 haneli doğrulama kodu',
                              helperText: 'E-posta gelen kutunuzu (ve spam klasörünü) kontrol edin.',
                              counterText: '',
                            ),
                            onSubmitted: (_) => _submitLogin(),
                          ),
                        ],
                      ]),
                    ),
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
                if (registerBlocked) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: errorColor.withValues(alpha: isDark ? 0.14 : 0.06),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: errorColor.withValues(alpha: isDark ? 0.35 : 0.22)),
                    ),
                    child: Row(children: [
                      Icon(Icons.info_outline_rounded, size: 17, color: errorColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'GSB Wi-Fi ve Malatya konumu doğrulanmadan ilk kayıt butonu açılmaz.',
                          style: TextStyle(fontSize: 12, color: scheme.onSurface, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ]),
                  ),
                ],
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
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StaffLoginScreen())),
                  icon: const Icon(Icons.admin_panel_settings_outlined, size: 19),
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

/// Form bölümleri için temiz, sakin başlıklı kart kabuğu.
class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.children,
    this.done = false,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;
  final bool done;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = mutedTextColor(context);
    final accent = done ? (isDark ? const Color(0xFF5FC29A) : AppColors.success) : scheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(done ? Icons.check_circle_outline_rounded : icon, color: accent, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: scheme.onSurface),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11.5, color: muted, height: 1.3),
                ),
              ]),
            ),
            if (trailing != null) ...[const SizedBox(width: 6), trailing!],
          ]),
          const SizedBox(height: 14),
          ...children,
        ]),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = mutedTextColor(context);
    final successColor = isDark ? const Color(0xFF5FC29A) : AppColors.success;
    final errorColor = isDark ? const Color(0xFFE08585) : AppColors.danger;
    final accent = status.connected ? successColor : errorColor;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: accent.withValues(alpha: isDark ? 0.5 : 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                loading
                    ? Icons.wifi_find_rounded
                    : status.connected
                        ? Icons.verified_user_outlined
                        : Icons.wifi_off_rounded,
                color: accent,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  status.connected ? 'GSB Wi-Fi ve Malatya Doğrulandı' : 'GSB Wi-Fi ve Malatya Konumu Gerekli',
                  style: TextStyle(fontWeight: FontWeight.w700, color: accent, fontSize: 13.5),
                ),
                const SizedBox(height: 2),
                Text(
                  liveLine ?? status.message,
                  style: TextStyle(fontSize: 12, color: muted, height: 1.35),
                ),
              ]),
            ),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Pill(
              'GSB Wi-Fi',
              color: status.isGsbWifi ? successColor : errorColor,
              icon: status.isGsbWifi ? Icons.check_circle_outline : Icons.wifi_off_rounded,
            ),
            Pill(
              'Konum: Malatya',
              color: status.inMalatya ? successColor : errorColor,
              icon: status.inMalatya ? Icons.location_on_outlined : Icons.location_off_outlined,
            ),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6, children: [
            OutlinedButton.icon(
              onPressed: loading ? null : onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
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
                icon: const Icon(Icons.gps_fixed_rounded, size: 16),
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
