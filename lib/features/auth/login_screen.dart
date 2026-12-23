import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/core.dart';
import '../../core/gsb_wifi_service.dart';
import '../../data/demo_backend.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'staff_login_screen.dart';

enum _StudentAuthMode { login, register }

/// Video 2 (Duet) esinli, **cepteYURT** sakin teal-slate renk paletine uyumlu
/// Öğrenci Giriş ve İlk Kayıt Ekranı.
/// - Katmanlı dalgalı üst başlık + temiz alt çizgili form alanları (kutu içinde kutu karmaşası yok).
/// - Tam TR / EN dil desteği.
/// - OTP doğrulamasında 6 kutulu sayısal kod ekranı ve `Doğrulandı!` geçiş kartı.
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
  bool _verifiedSuccess = false;
  String? _otpError;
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
      _verifiedSuccess = false;
      _otpError = null;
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

  String? _validateEmail(BuildContext context) {
    final e = _email.text.trim().toLowerCase();
    if (!e.contains('@') || !e.contains('.')) {
      return AppI18n.t(context, 'Geçerli bir e-posta adresi girin.', 'Enter a valid email address.');
    }
    return null;
  }

  InputDecoration _cleanUnderline(
    BuildContext context, {
    required String label,
    required IconData icon,
    String? hint,
    String? helper,
    Widget? suffix,
    Color? accent,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);
    final lineColor = accent ?? scheme.primary;
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      helperMaxLines: 2,
      filled: false,
      contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
      prefixIcon: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Icon(icon, size: 20, color: accent ?? muted),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 34),
      suffixIcon: suffix,
      border: UnderlineInputBorder(borderSide: BorderSide(color: border)),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: border)),
      disabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: lineColor.withValues(alpha: 0.45))),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: lineColor, width: 1.7)),
    );
  }

  Future<void> _submitLogin() async {
    final emailErr = _validateEmail(context);
    if (emailErr != null) return toast(context, emailErr, error: true);
    final e = _email.text.trim().toLowerCase();
    final pwd = _password.text;

    if (!_useLoginOtp && pwd.isEmpty) {
      return toast(context, AppI18n.t(context, 'Şifrenizi girin.', 'Enter your password.'), error: true);
    }
    if (_useLoginOtp && _otpSent && _code.text.trim().length < 6) {
      setState(() => _otpError = AppI18n.t(context, '6 haneli doğrulama kodunu girin.', 'Enter the 6-digit verification code.'));
      return;
    }

    setState(() {
      _busy = true;
      _otpError = null;
    });
    try {
      if (!_useLoginOtp) {
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.signInStudentDemo(email: e, password: pwd);
          if (mounted) _enterLocalSession(UserRole.student);
        } else {
          final repo = ref.read(coreRepoProvider);
          final pendingOtp = ref.read(pendingLoginOtpProvider.notifier);
          pendingOtp.set(true);
          try {
            await repo.studentSignIn(e, pwd);
            await repo.signOut();
            await repo.sendOtp(e);
            if (mounted) {
              _code.clear();
              setState(() {
                _useLoginOtp = true;
                _otpSent = true;
                _otpError = null;
              });
              toast(context, AppI18n.t(context, 'Şifre doğrulandı. 6 haneli kod e-postanıza gönderildi.', 'Password verified. 6-digit code sent to your email.'));
            }
          } catch (_) {
            pendingOtp.set(false);
            rethrow;
          }
        }
      } else if (!_otpSent) {
        if (AppConfig.isConfigured) {
          await ref.read(coreRepoProvider).sendOtp(e);
        }
        if (mounted) {
          setState(() => _otpSent = true);
          toast(context, AppI18n.t(context, '6 haneli giriş kodu e-posta adresinize gönderildi.', '6-digit login code sent to your email.'));
        }
      } else {
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.signInStudentDemo(email: e, password: 'otp');
          if (mounted) {
            setState(() => _verifiedSuccess = true);
            await Future<void>.delayed(const Duration(milliseconds: 600));
            if (mounted) _enterLocalSession(UserRole.student);
          }
        } else {
          final pendingOtp = ref.read(pendingLoginOtpProvider.notifier);
          await ref.read(coreRepoProvider).verifyOtp(e, _code.text);
          if (mounted) {
            setState(() => _verifiedSuccess = true);
            await Future<void>.delayed(const Duration(milliseconds: 450));
          }
          pendingOtp.set(false);
        }
      }
    } catch (err) {
      if (mounted) {
        final msg = errorMessage(err);
        if (_otpSent) setState(() => _otpError = msg);
        toast(context, msg, error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitRegister(GsbWifiStatus wifi) async {
    if (!_otpSent) {
      if (!wifi.connected) {
        return toast(
          context,
          AppI18n.t(context, 'İlk kayıt için GSB Wi-Fi bağlantısı ve Malatya konumu gereklidir.', 'GSB Wi-Fi and Malatya location are required for first sign up.'),
          error: true,
        );
      }
      final name = _fullName.text.trim();
      if (name.length < 3) {
        return toast(context, AppI18n.t(context, 'Lütfen adınızı ve soyadınızı girin.', 'Enter your full name.'), error: true);
      }
      final emailErr = _validateEmail(context);
      if (emailErr != null) return toast(context, emailErr, error: true);
      if (_password.text.length < 6) {
        return toast(context, AppI18n.t(context, 'Şifre en az 6 karakter olmalıdır.', 'Password must be at least 6 characters.'), error: true);
      }
      if (_password.text != _passwordConfirm.text) {
        return toast(context, AppI18n.t(context, 'Şifreler birbiriyle eşleşmiyor.', 'Passwords do not match.'), error: true);
      }
      final tcClean = _tc.text.replaceAll(RegExp(r'[^0-9]'), '');
      final gsbPwd = _gsbPassword.text;
      if (!GsbWifiService.isValidTcKimlikNo(tcClean)) {
        return toast(context, AppI18n.t(context, 'Lütfen 11 haneli geçerli T.C. Kimlik Numaranızı girin.', 'Enter a valid 11-digit Turkish ID number.'), error: true);
      }
      if (gsbPwd.isEmpty) {
        return toast(context, AppI18n.t(context, 'GSB Wi-Fi şifrenizi girin.', 'Enter your GSB Wi-Fi password.'), error: true);
      }

      setState(() {
        _busy = true;
        _gsbStatusLine = AppI18n.t(context, 'GSB Wi-Fi ağına bağlanılıyor ve yurt bilgisi alınıyor...', 'Connecting to GSB Wi-Fi and reading dorm info...');
      });
      try {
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
                ? '${AppI18n.t(context, 'GSB Wi-Fi bağlantısı sağlandı', 'GSB Wi-Fi connected')} • $dormName'
                : AppI18n.t(context, 'GSB Wi-Fi bağlantısı doğrulandı.', 'GSB Wi-Fi verified.');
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
          toast(context, AppI18n.t(context, '6 haneli doğrulama kodu e-posta adresinize gönderildi.', '6-digit verification code sent to your email.'));
        }
      } catch (err) {
        if (mounted) toast(context, errorMessage(err), error: true);
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    if (_code.text.trim().length < 6) {
      setState(() => _otpError = AppI18n.t(context, '6 haneli doğrulama kodunu girin.', 'Enter the 6-digit verification code.'));
      return;
    }

    setState(() {
      _busy = true;
      _otpError = null;
    });
    try {
      final e = _email.text.trim().toLowerCase();
      if (!AppConfig.isConfigured) {
        DemoBackend.instance.verifySignupOtpDemo(email: e, code: _code.text);
        if (mounted) {
          setState(() => _verifiedSuccess = true);
          await Future<void>.delayed(const Duration(milliseconds: 600));
          if (!mounted) return;
          final dormNote = _detectedDormName != null ? ' • $_detectedDormName' : '';
          toast(context, '${AppI18n.t(context, 'GSB Wi-Fi ilk kaydınız tamamlandı', 'GSB Wi-Fi sign up complete')}$dormNote.');
          _enterLocalSession(UserRole.student);
        }
      } else {
        await ref.read(coreRepoProvider).verifySignupOtp(e, _code.text);
      }
    } catch (err) {
      if (mounted) {
        final msg = errorMessage(err);
        setState(() => _otpError = msg);
        toast(context, msg, error: true);
      }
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
        GsbWifiStatus(
          connected: false,
          message: AppI18n.t(context, 'GSB Wi-Fi bağlantısı kontrol ediliyor...', 'Checking GSB Wi-Fi connection...'),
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
        ? (_otpSent
            ? AppI18n.t(context, 'Kodu Doğrula ve Hesabı Aç', 'Verify Code & Create Account')
            : AppI18n.t(context, 'Kayıt Ol ve Kod Gönder', 'Sign Up & Send Code'))
        : (_useLoginOtp
            ? (_otpSent
                ? AppI18n.t(context, 'Doğrula ve Giriş Yap', 'Verify & Sign In')
                : AppI18n.t(context, 'Tek Kullanımlık Kod Gönder', 'Send One-Time Code'))
            : AppI18n.t(context, 'Giriş Yap', 'Sign In'));

    final currentLang = ref.watch(localeProvider).languageCode;

    final headerBase = Color.lerp(
      ref.watch(appearanceProvider).seedColor,
      Colors.black,
      Theme.of(context).brightness == Brightness.dark ? 0.22 : 0.0,
    )!;

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          // Katmanlı dalgalı başlık (Duet stili, cepteYURT teal-slate paleti)
          SizedBox(
            height: 196 + MediaQuery.of(context).padding.top,
            child: Stack(children: [
              // Arka katman dalga (yumuşak derin teal)
              Positioned.fill(
                child: ClipPath(
                  clipper: _BackWaveClipper(),
                  child: Container(
                    color: headerBase.withValues(alpha: 0.28),
                  ),
                ),
              ),
              // Ön ana dalga
              Positioned.fill(
                bottom: 10,
                child: ClipPath(
                  clipper: _WaveHeaderClipper(),
                  child: Container(
                    padding: EdgeInsets.fromLTRB(22, MediaQuery.of(context).padding.top + 14, 22, 34),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [headerBase, Color.lerp(headerBase, Colors.black, 0.16)!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 40,
                            height: 40,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'cepteYURT',
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            _LangChip(label: 'TR', active: currentLang != 'en', onTap: () => ref.read(localeProvider.notifier).setLanguage('tr')),
                            _LangChip(label: 'EN', active: currentLang == 'en', onTap: () => ref.read(localeProvider.notifier).setLanguage('en')),
                          ]),
                        ),
                      ]),
                      const Spacer(),
                      Text(
                        isRegister
                            ? AppI18n.t(context, 'Yurduna Hoş Geldin', 'Create Account')
                            : AppI18n.t(context, 'Tekrar Hoş Geldin', 'Welcome Back'),
                        style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isRegister
                            ? AppI18n.t(context, 'GSB Wi-Fi ile yurdunu otomatik doğrula', 'Auto-verify your dorm with GSB Wi-Fi')
                            : AppI18n.t(context, 'Malatya Yurt Öğrencileri Platformu', 'Malatya Dormitory Student Platform'),
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      ),
                      const SizedBox(height: 6),
                    ]),
                  ),
                ),
              ),
            ]),
          ),

          Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(
                    child: Pill(
                      AppI18n.t(context, 'Öğrenci Kaydı ve Girişi', 'Student Sign Up & Login'),
                      color: scheme.primary,
                      icon: Icons.school_outlined,
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Mod Seçici (Giriş Yap / İlk Kayıt)
                  SegmentedButton<_StudentAuthMode>(
                    segments: [
                      ButtonSegment(
                        value: _StudentAuthMode.login,
                        label: Text(AppI18n.t(context, 'Giriş Yap', 'Sign In')),
                        icon: const Icon(Icons.login, size: 17),
                      ),
                      ButtonSegment(
                        value: _StudentAuthMode.register,
                        label: Text(AppI18n.t(context, 'İlk Kayıt', 'First Sign Up')),
                        icon: const Icon(Icons.wifi_lock_outlined, size: 17),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => _switchMode(s.first),
                  ),
                  const SizedBox(height: 18),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    child: _verifiedSuccess
                        ? _VerifiedCelebrationCard(
                            key: const ValueKey('verified'),
                            dormName: liveDorm,
                          )
                        : (isRegister && _otpSent)
                            ? _SixBoxOtpCard(
                                key: const ValueKey('reg-otp'),
                                email: _email.text.trim().toLowerCase(),
                                dormName: liveDorm,
                                controller: _code,
                                errorText: _otpError,
                                onChanged: () => setState(() => _otpError = null),
                                onSubmit: () => _submitRegister(wifi),
                              )
                            : isRegister
                                ? Column(
                                    key: const ValueKey('reg-form'),
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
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
                                      const SizedBox(height: 18),

                                      _MiniSectionTitle(
                                        icon: Icons.person_outline_rounded,
                                        title: AppI18n.t(context, 'Hesap Bilgileri', 'Account Details'),
                                      ),
                                      TextField(
                                        controller: _fullName,
                                        textCapitalization: TextCapitalization.words,
                                        textInputAction: TextInputAction.next,
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'Ad Soyad', 'Full Name'),
                                          hint: AppI18n.t(context, 'Adınız ve soyadınız', 'Your full name'),
                                          icon: Icons.person_outline_rounded,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: _email,
                                        keyboardType: TextInputType.emailAddress,
                                        autofillHints: const [AutofillHints.email],
                                        textInputAction: TextInputAction.next,
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'E-posta adresi', 'Email address'),
                                          hint: 'ornek@gmail.com',
                                          helper: AppI18n.t(
                                            context,
                                            '.edu.tr zorunlu değil; istersen profilden doğrulayabilirsin.',
                                            '.edu.tr is optional; you can verify later in profile.',
                                          ),
                                          icon: Icons.mail_outline_rounded,
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: _password,
                                        obscureText: _obscurePwd,
                                        textInputAction: TextInputAction.next,
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'Şifre (en az 6 karakter)', 'Password (min. 6 chars)'),
                                          icon: Icons.lock_outline_rounded,
                                          suffix: IconButton(
                                            tooltip: _obscurePwd
                                                ? AppI18n.t(context, 'Şifreyi göster', 'Show password')
                                                : AppI18n.t(context, 'Şifreyi gizle', 'Hide password'),
                                            icon: Icon(_obscurePwd ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                                            onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: _passwordConfirm,
                                        obscureText: _obscureConfirm,
                                        textInputAction: TextInputAction.next,
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'Şifre Tekrar', 'Confirm Password'),
                                          icon: Icons.lock_reset_outlined,
                                          suffix: IconButton(
                                            tooltip: _obscureConfirm
                                                ? AppI18n.t(context, 'Şifreyi göster', 'Show password')
                                                : AppI18n.t(context, 'Şifreyi gizle', 'Hide password'),
                                            icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                                            onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 22),

                                      _MiniSectionTitle(
                                        icon: Icons.wifi_tethering_rounded,
                                        title: AppI18n.t(context, 'GSB Wi-Fi & Otomatik Yurt', 'GSB Wi-Fi & Auto Dorm'),
                                        trailing: Pill(
                                          AppI18n.t(context, 'Cihazda Şifreli', 'Encrypted on Device'),
                                          color: successColor,
                                          icon: Icons.verified_user_outlined,
                                        ),
                                      ),
                                      TextField(
                                        controller: _tc,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                        maxLength: 11,
                                        textInputAction: TextInputAction.next,
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'T.C. Kimlik Numarası (GSB Wi-Fi)', 'Turkish ID Number (GSB Wi-Fi)'),
                                          hint: AppI18n.t(context, '11 haneli T.C. Kimlik No', '11-digit ID number'),
                                          icon: Icons.badge_outlined,
                                        ).copyWith(counterText: ''),
                                      ),
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: _gsbPassword,
                                        obscureText: _obscureGsbPwd,
                                        onSubmitted: (_) => _submitRegister(wifi),
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'GSB Wi-Fi Şifresi', 'GSB Wi-Fi Password'),
                                          icon: Icons.key_outlined,
                                          suffix: IconButton(
                                            tooltip: _obscureGsbPwd
                                                ? AppI18n.t(context, 'Şifreyi göster', 'Show password')
                                                : AppI18n.t(context, 'Şifreyi gizle', 'Hide password'),
                                            icon: Icon(_obscureGsbPwd ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                                            onPressed: () => setState(() => _obscureGsbPwd = !_obscureGsbPwd),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      TextFormField(
                                        key: ValueKey('reg-dorm-${liveDorm ?? "pending"}'),
                                        initialValue: liveDorm ??
                                            AppI18n.t(context, 'GSB bağlantısı sonrası otomatik alınacak', 'Auto-detected after GSB connection'),
                                        readOnly: true,
                                        enabled: false,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: liveDorm != null ? FontWeight.w700 : FontWeight.w500,
                                          color: liveDorm != null ? scheme.onSurface : muted,
                                        ),
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'Kaldığı Yurt (GSB’den otomatik)', 'Dormitory (auto from GSB)'),
                                          icon: Icons.lock_outline_rounded,
                                          accent: liveDorm != null ? successColor : muted,
                                          helper: liveDorm != null
                                              ? AppI18n.t(context, 'GSB Wi-Fi bilgilerinden doğrulandı — değiştirilemez.', 'Verified from GSB Wi-Fi — locked.')
                                              : AppI18n.t(context, 'Kayıt başlatıldığında GSB Wi-Fi’den otomatik çekilir.', 'Auto-fetched from GSB Wi-Fi on submit.'),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        Icon(Icons.shield_outlined, size: 15, color: successColor),
                                        const SizedBox(width: 7),
                                        Expanded(
                                          child: Text(
                                            AppI18n.t(
                                              context,
                                              'T.C. ve GSB şifreniz yalnızca cihazınızda şifreli saklanır; sunuculara gönderilmez.',
                                              'Your ID & GSB password stay encrypted on-device and are never sent to servers.',
                                            ),
                                            style: TextStyle(fontSize: 11.2, color: muted, height: 1.35),
                                          ),
                                        ),
                                      ]),
                                    ],
                                  )
                                : (_useLoginOtp && _otpSent)
                                    ? _SixBoxOtpCard(
                                        key: const ValueKey('login-otp'),
                                        email: _email.text.trim().toLowerCase(),
                                        controller: _code,
                                        errorText: _otpError,
                                        onChanged: () => setState(() => _otpError = null),
                                        onSubmit: _submitLogin,
                                      )
                                    : Column(
                                        key: const ValueKey('login-form'),
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          TextField(
                                            controller: _email,
                                            enabled: !_otpSent,
                                            keyboardType: TextInputType.emailAddress,
                                            autofillHints: const [AutofillHints.email],
                                            decoration: _cleanUnderline(
                                              context,
                                              label: AppI18n.t(context, 'E-posta adresi', 'Email address'),
                                              hint: 'ornek@gmail.com',
                                              icon: Icons.mail_outline_rounded,
                                            ),
                                          ),
                                          if (!_useLoginOtp) ...[
                                            const SizedBox(height: 12),
                                            TextField(
                                              controller: _password,
                                              obscureText: _obscurePwd,
                                              textInputAction: TextInputAction.done,
                                              onSubmitted: (_) => _submitLogin(),
                                              decoration: _cleanUnderline(
                                                context,
                                                label: AppI18n.t(context, 'Şifre', 'Password'),
                                                icon: Icons.lock_outline_rounded,
                                                suffix: IconButton(
                                                  tooltip: _obscurePwd
                                                      ? AppI18n.t(context, 'Şifreyi göster', 'Show password')
                                                      : AppI18n.t(context, 'Şifreyi gizle', 'Hide password'),
                                                  icon: Icon(_obscurePwd ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 19),
                                                  onPressed: () => setState(() => _obscurePwd = !_obscurePwd),
                                                ),
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          Row(children: [
                                            Icon(Icons.public_rounded, size: 15, color: scheme.primary),
                                            const SizedBox(width: 7),
                                            Expanded(
                                              child: Text(
                                                AppI18n.t(
                                                  context,
                                                  'GSB Wi-Fi ile bir kez kayıt olduysanız mobil veri veya farklı ağlardan da güvenle giriş yapabilirsiniz.',
                                                  'Once registered on GSB Wi-Fi, sign in securely from any network.',
                                                ),
                                                style: TextStyle(fontSize: 11.5, color: muted, height: 1.35),
                                              ),
                                            ),
                                          ]),
                                        ],
                                      ),
                  ),

                  if (!_verifiedSuccess) ...[
                    const SizedBox(height: 22),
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
                  ],
                  if (registerBlocked) ...[
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.info_outline_rounded, size: 15, color: errorColor),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          AppI18n.t(
                            context,
                            'GSB Wi-Fi ve Malatya konumu doğrulanmadan ilk kayıt butonu açılmaz.',
                            'GSB Wi-Fi and Malatya location are required before registering.',
                          ),
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11.5, color: errorColor, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ]),
                  ],
                  if (_otpSent && !_verifiedSuccess)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _otpSent = false;
                                _otpError = null;
                                _code.clear();
                              }),
                      child: Text(AppI18n.t(context, 'Bilgileri düzenle / geri dön', 'Edit details / back')),
                    )
                  else if (!isRegister && !_verifiedSuccess)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => setState(() {
                          _useLoginOtp = !_useLoginOtp;
                          _otpSent = false;
                          _otpError = null;
                          _code.clear();
                        }),
                        child: Text(
                          _useLoginOtp
                              ? AppI18n.t(context, 'Şifre ile giriş yap', 'Sign in with password')
                              : AppI18n.t(context, 'Şifremi unuttum / E-posta koduyla giriş', 'Forgot password / Sign in with code'),
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StaffLoginScreen())),
                    icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                    label: Text(AppI18n.t(context, 'Personel / Yönetici Girişi', 'Staff / Admin Login')),
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(44)),
                  ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _MiniSectionTitle extends StatelessWidget {
  const _MiniSectionTitle({required this.icon, required this.title, this.trailing});
  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: [
        Icon(icon, size: 17, color: scheme.primary),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: scheme.onSurface),
          ),
        ),
        ?trailing,
      ]),
    );
  }
}

class _GsbWifiCard extends StatefulWidget {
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
  State<_GsbWifiCard> createState() => _GsbWifiCardState();
}

class _GsbWifiCardState extends State<_GsbWifiCard> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = mutedTextColor(context);
    final successColor = isDark ? const Color(0xFF5FC29A) : AppColors.success;
    final warnColor = isDark ? const Color(0xFFE5A95C) : const Color(0xFFB76E1E);
    final accent = widget.status.connected ? successColor : warnColor;

    final String locationSub;
    VoidCallback? locationTap;
    if (widget.status.inMalatya) {
      locationSub = AppI18n.t(context, 'Doğrulandı', 'Verified');
    } else if (widget.status.permissionMissing) {
      locationSub = AppI18n.t(context, 'İzin Ver →', 'Allow →');
      locationTap = widget.onRequestPermission;
    } else if (widget.status.locationServiceDisabled) {
      locationSub = AppI18n.t(context, 'Konumu Aç →', 'Enable GPS →');
      locationTap = widget.onOpenLocationSettings;
    } else {
      locationSub = AppI18n.t(context, 'Gerekli', 'Required');
    }

    final showNote = _showDetails || widget.liveLine != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: isDark ? scheme.surfaceContainerHigh.withValues(alpha: 0.55) : scheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.status.connected ? successColor.withValues(alpha: 0.35) : subtleBorderColor(context)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.18 : 0.11),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              widget.loading
                  ? Icons.wifi_find_rounded
                  : widget.status.connected
                      ? Icons.verified_user_outlined
                      : Icons.wifi_tethering_rounded,
              color: accent,
              size: 16,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.status.connected
                  ? AppI18n.t(context, 'GSB Wi-Fi ve Malatya Doğrulandı', 'GSB Wi-Fi & Malatya Verified')
                  : AppI18n.t(context, 'GSB Wi-Fi ve Malatya Konumu Gerekli', 'GSB Wi-Fi & Malatya Location Required'),
              style: TextStyle(fontWeight: FontWeight.w700, color: scheme.onSurface, fontSize: 12.6),
            ),
          ),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => setState(() => _showDetails = !_showDetails),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(Icons.info_outline_rounded, size: 16, color: _showDetails ? scheme.primary : muted),
            ),
          ),
          const SizedBox(width: 2),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: widget.loading ? null : widget.onRetry,
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(
                widget.loading ? Icons.hourglass_top_rounded : Icons.refresh_rounded,
                size: 17,
                color: widget.loading ? muted : scheme.primary,
              ),
            ),
          ),
        ]),
        const SizedBox(height: 9),
        Row(children: [
          Expanded(
            child: _StatusMiniTile(
              icon: widget.status.isGsbWifi ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              title: 'GSB Wi-Fi',
              subtitle: widget.status.isGsbWifi
                  ? AppI18n.t(context, 'Bağlı', 'Connected')
                  : AppI18n.t(context, 'Gerekli', 'Required'),
              ok: widget.status.isGsbWifi,
              accent: widget.status.isGsbWifi ? successColor : warnColor,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _StatusMiniTile(
              icon: widget.status.inMalatya ? Icons.location_on_outlined : Icons.location_off_outlined,
              title: AppI18n.t(context, 'Malatya Konumu', 'Malatya Location'),
              subtitle: locationSub,
              ok: widget.status.inMalatya,
              accent: widget.status.inMalatya ? successColor : warnColor,
              onTap: locationTap,
            ),
          ),
        ]),
        if (showNote) ...[
          const SizedBox(height: 8),
          Text(
            widget.liveLine ?? widget.status.message,
            style: TextStyle(fontSize: 11.3, color: muted, height: 1.35),
          ),
        ],
      ]),
    );
  }
}

class _StatusMiniTile extends StatelessWidget {
  const _StatusMiniTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.ok,
    required this.accent,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool ok;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final tile = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: isDark ? 0.28 : 0.2)),
      ),
      child: Row(children: [
        Icon(icon, size: 16, color: accent),
        const SizedBox(width: 7),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.3, fontWeight: FontWeight.w700, color: scheme.onSurface),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.8, fontWeight: FontWeight.w600, color: accent),
            ),
          ]),
        ),
      ]),
    );

    if (onTap == null) return tile;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(10), onTap: onTap, child: tile),
    );
  }
}

class _BackWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final p = Path()..lineTo(0, size.height - 14);
    p.quadraticBezierTo(size.width * 0.34, size.height - 34, size.width * 0.68, size.height - 8);
    p.quadraticBezierTo(size.width * 0.88, size.height + 2, size.width, size.height - 18);
    p.lineTo(size.width, 0);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final p = Path()..lineTo(0, size.height - 24);
    p.quadraticBezierTo(size.width * 0.28, size.height, size.width * 0.58, size.height - 16);
    p.quadraticBezierTo(size.width * 0.84, size.height - 30, size.width, size.height - 8);
    p.lineTo(size.width, 0);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _LangChip extends StatelessWidget {
  const _LangChip({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primary : Colors.white,
            ),
          ),
        ),
      );
}

class _SixBoxOtpCard extends StatelessWidget {
  const _SixBoxOtpCard({
    super.key,
    required this.email,
    required this.controller,
    required this.onChanged,
    required this.onSubmit,
    this.dormName,
    this.errorText,
  });

  final String email;
  final String? dormName;
  final TextEditingController controller;
  final String? errorText;
  final VoidCallback onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = mutedTextColor(context);
    final successColor = isDark ? const Color(0xFF5FC29A) : AppColors.success;
    final errorColor = isDark ? const Color(0xFFE08585) : AppColors.danger;
    final code = controller.text;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(Icons.mark_email_read_outlined, color: scheme.primary, size: 28),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            errorText != null
                ? AppI18n.t(context, 'Tekrar Deneyelim', 'Let’s try again')
                : AppI18n.t(context, 'E-posta Doğrulaması', 'Verify your email'),
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: scheme.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            errorText ?? email,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: errorText != null ? errorColor : muted),
          ),
          if (dormName != null) ...[
            const SizedBox(height: 10),
            Center(
              child: Pill(
                '${AppI18n.t(context, 'Yurt', 'Dorm')}: $dormName',
                color: successColor,
                icon: Icons.lock_outline_rounded,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            AppI18n.t(context, '6 haneli doğrulama kodu', '6-digit verification code'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: muted),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 50,
            child: Stack(alignment: Alignment.center, children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < 6; i++)
                    Expanded(
                      child: Container(
                        height: 48,
                        margin: EdgeInsets.symmetric(horizontal: i == 0 || i == 5 ? 2 : 3),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: errorText != null
                                ? errorColor
                                : (i == code.length || (code.length == 6 && i == 5))
                                    ? scheme.primary
                                    : subtleBorderColor(context),
                            width: (i == code.length || errorText != null) ? 1.6 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          i < code.length ? code[i] : '',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: scheme.onSurface),
                        ),
                      ),
                    ),
                ],
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: 0.01,
                  child: TextField(
                    controller: controller,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    maxLength: 6,
                    showCursor: false,
                    enableInteractiveSelection: false,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (_) => onChanged(),
                    onSubmitted: (_) => onSubmit(),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          Text(
            AppI18n.t(context, 'E-posta gelen kutunuzu (ve spam klasörünü) kontrol edin.', 'Check your email inbox (and spam folder).'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: muted, height: 1.35),
          ),
        ]),
      ),
    );
  }
}

class _VerifiedCelebrationCard extends StatelessWidget {
  const _VerifiedCelebrationCard({super.key, this.dormName});
  final String? dormName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final successColor = isDark ? const Color(0xFF5FC29A) : AppColors.success;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
        child: Column(children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: successColor.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.verified_rounded, color: successColor, size: 36),
          ),
          const SizedBox(height: 14),
          Text(
            AppI18n.t(context, 'Doğrulandı!', 'You’re verified'),
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: scheme.onSurface),
          ),
          const SizedBox(height: 4),
          Text(
            dormName != null
                ? AppI18n.t(context, '$dormName hesabınız hazırlanıyor…', 'Setting up your $dormName account…')
                : AppI18n.t(context, 'Hesabınız hazırlanıyor…', 'Your account is ready…'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: mutedTextColor(context)),
          ),
        ]),
      ),
    );
  }
}
