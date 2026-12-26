import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../core/gsb_wifi_service.dart';
import '../../data/demo_backend.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'auth_motion.dart';
import 'motion/auth_layout.dart';
import 'motion/choreography.dart';
import 'motion/code_bloom.dart';
import 'motion/curved_panel.dart';
import 'motion/letter.dart';
import 'motion/morph_column.dart';
import 'motion/reveal.dart';
import 'motion/silk.dart';

enum _StudentAuthMode { login, register }

enum _AuthAct { splash, closing, live }

/// `animated_login_app` referansındaki tek sahneli (Splash → Giriş ↔ İlk Kayıt ↔ Mektup/OTP)
/// sürekli animasyon mimarisinin **cepteYURT** teal-kayısı paleti ve GSB Wi-Fi
/// akışıyla birebir birleştirilmiş Öğrenci Kimlik Doğrulama ekranı.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> with TickerProviderStateMixin {
  final _fullName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordConfirm = TextEditingController();
  final _tc = TextEditingController();
  final _gsbPassword = TextEditingController();
  final _code = TextEditingController();
  final _scroll = ScrollController();
  final _otpScroll = ScrollController();

  late final AnimationController _splash = AnimationController(
    vsync: this,
    duration: SplashChoreography.length,
  );
  late final AnimationController _turn = AnimationController(vsync: this);
  late final AnimationController _recover = AnimationController(vsync: this);
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final AnimationController _surge = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  late final AnimationController _pull = AnimationController.unbounded(vsync: this);
  double _pullAt = 0.5;

  late final _opening = SplashChoreography(_splash);
  late final _turning = TurnChoreography(_turn);
  late final _recovering = RecoverChoreography(_recover);

  late final _loginSilk = SilkMotion(
    idle: _idle,
    rise: _opening.silk,
    surge: _surge,
    pull: _pull,
    pullAt: () => _pullAt,
  );
  late final _signUpSilk = SilkMotion(
    idle: _idle,
    rise: _turning.silk,
    surge: _surge,
    pull: _pull,
    pullAt: () => _pullAt,
  );

  _AuthAct? _act;
  final _paper = LetterPaper();
  bool _sealed = false;
  double _keyboardBefore = 0;

  _StudentAuthMode _mode = _StudentAuthMode.login;
  bool _useLoginOtp = false;
  bool _otpSent = false;
  bool _obscurePwd = true;
  bool _obscureConfirm = true;
  bool _obscureGsbPwd = true;
  bool _busy = false;
  bool _gsbConnecting = false;
  bool _gsbPortalConnected = false;
  bool _verifiedSuccess = false;
  String? _otpError;
  String? _gsbStatusLine;
  String? _detectedDormName;
  String? _formNotice;
  bool _formNoticeError = true;

  void _setNotice(String? msg, {bool error = true}) {
    if (!mounted) return;
    setState(() {
      _formNotice = msg;
      _formNoticeError = error;
    });
  }

  bool get _isLiveBinding =>
      !WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');
  bool get _onLogin => !_otpSent;

  @override
  void initState() {
    super.initState();
    _recover.addListener(_feelSeal);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context) || !_isLiveBinding;
    _breathe();
    if (_act != null) return;
    if (still) {
      _act = _AuthAct.live;
      _splash.value = 1;
    } else {
      _act = _AuthAct.splash;
      _openOnceVisible();
    }
  }

  @override
  void dispose() {
    _recover.removeListener(_feelSeal);
    _opening.dispose();
    _turning.dispose();
    _recovering.dispose();
    _splash.dispose();
    _turn.dispose();
    _recover.dispose();
    _idle.dispose();
    _surge.dispose();
    _pull.dispose();
    _paper.clear();
    _scroll.dispose();
    _otpScroll.dispose();
    _fullName.dispose();
    _email.dispose();
    _password.dispose();
    _passwordConfirm.dispose();
    _tc.dispose();
    _gsbPassword.dispose();
    _code.dispose();
    super.dispose();
  }

  void _breathe() {
    final away = _otpSent;
    if (MediaQuery.disableAnimationsOf(context) || !_isLiveBinding || away) {
      _idle.stop();
    } else if (!_idle.isAnimating) {
      _idle.repeat();
    }
  }

  Future<void> _openOnceVisible() async {
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized.timeout(
      const Duration(milliseconds: 800),
      onTimeout: () {},
    );
    if (mounted && _splash.value == 0 && !_splash.isAnimating) {
      _playSplash(SplashChoreography.opening);
    }
  }

  Future<void> _playSplash(Duration opening) async {
    await _splash.animateTo(SplashChoreography.close, duration: opening);
    if (!mounted) return;
    setState(() => _act = _AuthAct.closing);
    await _splash.animateTo(1, duration: SplashChoreography.closing);
    if (mounted) setState(() => _act = _AuthAct.live);
  }

  void _skipSplash() => _playSplash(const Duration(milliseconds: 360));

  Future<void> _carry(AnimationController page, double target) async {
    if (MediaQuery.disableAnimationsOf(context) || !_isLiveBinding) {
      page.value = target;
    } else {
      await page.animateWith(TurnSpring(page.value, to: target, speed: page.velocity));
    }
  }

  Future<void> _tell(AnimationController page, double target, Duration length) async {
    if (MediaQuery.disableAnimationsOf(context) || !_isLiveBinding) {
      page.value = target;
    } else {
      await page.animateWith(Cruise(page.value, to: target, speed: page.velocity, length: length));
    }
  }

  void _feelSeal() {
    final sealed = _recover.value >= RecoverChoreography.sealed;
    if (sealed && !_sealed && _otpSent && _recover.isAnimating) {
      HapticFeedback.mediumImpact();
    }
    _sealed = sealed;
  }

  void _openOtpStage() {
    HapticFeedback.lightImpact();
    setState(() {
      _otpSent = true;
      _keyboardBefore = MediaQuery.viewInsetsOf(context).bottom;
    });
    _breathe();
    _tell(_recover, 1, RecoverChoreography.there);
  }

  Future<void> _closeOtpStage() async {
    if (!_otpSent) return;
    FocusScope.of(context).unfocus();
    HapticFeedback.lightImpact();
    setState(() {
      _otpSent = false;
      _otpError = null;
      _code.clear();
    });
    await _tell(_recover, 0, RecoverChoreography.home);
    if (!mounted) return;
    _paper.clear();
    _breathe();
  }

  void _dragSilk(DragUpdateDetails drag, double width) {
    _pullAt = (drag.localPosition.dx / width).clamp(0.0, 1.0);
    final slack = 1 - (_pull.value.abs() / 130).clamp(0.0, 1.0);
    _pull.value += drag.delta.dy * (0.25 + 0.75 * slack);
  }

  void _releaseSilk(DragEndDetails drag) {
    if (MediaQuery.disableAnimationsOf(context) || !_isLiveBinding) {
      _pull.value = 0;
      return;
    }
    const spring = SpringDescription(mass: 1, stiffness: 90, damping: 7);
    final speed = drag.velocity.pixelsPerSecond.dy.clamp(-900.0, 900.0);
    _pull.animateWith(SpringSimulation(spring, _pull.value, 0, speed));
  }

  void _switchMode(_StudentAuthMode next) {
    if (_mode == next) return;
    FocusScope.of(context).unfocus();
    if (_isLiveBinding) HapticFeedback.lightImpact();
    _carry(_turn, next == _StudentAuthMode.register ? 1 : 0);
    if (_scroll.hasClients && _scroll.offset > 0) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic);
    }
    setState(() {
      _mode = next;
      _useLoginOtp = false;
      _otpSent = false;
      _verifiedSuccess = false;
      _gsbPortalConnected = false;
      _gsbConnecting = false;
      _otpError = null;
      _gsbStatusLine = null;
      _formNotice = null;
      _code.clear();
      _passwordConfirm.clear();
    });
    if (_recover.value > 0) _recover.value = 0;
    _breathe();
  }

  void _enterLocalSession(UserRole role) {
    ref.read(demoModeProvider.notifier).enable(role);
    ref.read(demoRoleProvider.notifier).setRole(role);
    ref.invalidate(profileProvider);
    ref.invalidate(staffTicketsProvider);
    ref.invalidate(myTicketsProvider);
  }

  String? _validateEmail(BuildContext context, {bool allowUsername = false}) {
    final e = _email.text.trim().toLowerCase();
    if (allowUsername && e.isNotEmpty && !e.contains(' ')) {
      if (e == 'admin' || (!e.contains('@') && e.length >= 3) || (e.contains('@') && e.contains('.'))) {
        return null;
      }
    }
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
    final emailErr = _validateEmail(context, allowUsername: !_useLoginOtp);
    if (emailErr != null) return _setNotice(emailErr);
    final e = _email.text.trim().toLowerCase();
    final pwd = _password.text;

    if (!_useLoginOtp && pwd.isEmpty) {
      return _setNotice(AppI18n.t(context, 'Şifrenizi girin.', 'Enter your password.'));
    }
    if (_useLoginOtp && _otpSent && _code.text.trim().length < 6) {
      setState(() => _otpError = AppI18n.t(context, '6 haneli doğrulama kodunu girin.', 'Enter the 6-digit verification code.'));
      return;
    }

    setState(() {
      _busy = true;
      _otpError = null;
      _formNotice = null;
    });
    try {
      if (!_useLoginOtp) {
        // Yönetici girişi (admin@cepteyurt.com veya kullanıcı adı): OTP kodu olmadan doğrudan Supabase Auth ile giriş.
        if (e == 'admin@cepteyurt.com' || !e.contains('@')) {
          if (!AppConfig.isConfigured) {
            final role = DemoBackend.instance.signInStaffDemo(identifier: e, password: pwd);
            if (mounted) _enterLocalSession(role);
          } else {
            await ref.read(coreRepoProvider).staffSignIn(e, pwd);
          }
          return;
        }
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
              _useLoginOtp = true;
              _otpError = null;
              _formNotice = null;
              _openOtpStage();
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
          _formNotice = null;
          _openOtpStage();
        }
      } else {
        final started = DateTime.now();
        if (!AppConfig.isConfigured) {
          DemoBackend.instance.signInStudentDemo(email: e, password: 'otp');
          await _finishBloomVerification(started);
          if (mounted) _enterLocalSession(UserRole.student);
        } else {
          final pendingOtp = ref.read(pendingLoginOtpProvider.notifier);
          pendingOtp.set(true);
          try {
            await ref.read(coreRepoProvider).verifyOtp(e, _code.text);
            await _finishBloomVerification(started);
          } finally {
            pendingOtp.set(false);
          }
        }
      }
    } catch (err) {
      if (mounted) {
        final msg = errorMessage(err);
        if (_otpSent) {
          await _handleOtpFailure(msg);
        } else {
          _setNotice(msg);
        }
      }
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  Future<void> _connectGsbForRegister(GsbWifiStatus wifi) async {
    if (_gsbConnecting || _busy) return;
    final tcClean = _tc.text.replaceAll(RegExp(r'[^0-9]'), '');
    final gsbPwd = _gsbPassword.text;
    if (!GsbWifiService.isValidTcKimlikNo(tcClean)) {
      return _setNotice(AppI18n.t(context, 'Lütfen 11 haneli geçerli T.C. Kimlik Numaranızı girin.', 'Enter a valid 11-digit Turkish ID number.'));
    }
    if (gsbPwd.isEmpty) {
      return _setNotice(AppI18n.t(context, 'GSB Wi-Fi şifrenizi girin.', 'Enter your GSB Wi-Fi password.'));
    }

    if (!wifi.isGsbWifi && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await GsbWifiService.openWifiSettings();
      ref.invalidate(gsbWifiStatusProvider);
      if (mounted) {
        _setNotice(AppI18n.t(context, 'Lütfen GSBWIFI ağına bağlanıp tekrar dene.', 'Please connect to GSBWIFI and try again.'));
      }
      return;
    }

    if (!wifi.inMalatya) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android && wifi.permissionMissing) {
        await GsbWifiService.requestLocationPermission();
        ref.invalidate(gsbWifiStatusProvider);
      }
      if (mounted) {
        _setNotice(AppI18n.t(context, 'Malatya konumu doğrulanmadan GSB kaydı yapılamaz.', 'Malatya location must be verified first.'));
      }
      return;
    }

    setState(() {
      _gsbConnecting = true;
      _gsbStatusLine = AppI18n.t(
        context,
        'GSB Wi-Fi ağına arka planda bağlanılıyor ve yurt bilgisi alınıyor...',
        'Connecting to GSB Wi-Fi in the background and reading dorm info...',
      );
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
          ref.invalidate(gsbWifiStatusProvider);
        } else if (portalRes.status == 'auth_error' || portalRes.status == 'captcha') {
          if (mounted) {
            setState(() {
              _gsbStatusLine = portalRes.message;
              _formNotice = portalRes.message;
              _formNoticeError = true;
            });
          }
          return;
        }
      }
      _detectedDormName = dormName;
      _tc.clear();
      _gsbPassword.clear();
      if (mounted) {
        setState(() {
          _gsbPortalConnected = true;
          _gsbStatusLine = dormName != null && dormName.isNotEmpty
              ? '${AppI18n.t(context, 'GSB Wi-Fi bağlantısı sağlandı', 'GSB Wi-Fi connected')} • $dormName'
              : AppI18n.t(context, 'GSB Wi-Fi bağlantısı doğrulandı.', 'GSB Wi-Fi verified.');
          _formNotice = AppI18n.t(context, 'GSB Wi-Fi bağlandı! Şimdi hesap bilgilerini girip kayıt olabilirsin.', 'GSB Wi-Fi connected! You can now complete sign up.');
          _formNoticeError = false;
        });
      }
    } catch (err) {
      if (mounted) _setNotice(errorMessage(err));
    } finally {
      if (mounted) setState(() => _gsbConnecting = false);
    }
  }

  Future<void> _submitRegister(GsbWifiStatus wifi) async {
    if (!_otpSent) {
      if (!wifi.connected || !_gsbPortalConnected) {
        return _setNotice(
          AppI18n.t(context, 'Önce yukarıdan GSB Wi-Fi’ye bağlanmalısın.', 'Please connect to GSB Wi-Fi above first.'),
        );
      }
      final name = _fullName.text.trim();
      if (name.length < 3) {
        return _setNotice(AppI18n.t(context, 'Lütfen adınızı ve soyadınızı girin.', 'Enter your full name.'));
      }
      final emailErr = _validateEmail(context);
      if (emailErr != null) return _setNotice(emailErr);
      if (_password.text.length < 6) {
        return _setNotice(AppI18n.t(context, 'Şifre en az 6 karakter olmalıdır.', 'Password must be at least 6 characters.'));
      }
      if (_password.text != _passwordConfirm.text) {
        return _setNotice(AppI18n.t(context, 'Şifreler birbiriyle eşleşmiyor.', 'Passwords do not match.'));
      }

      setState(() {
        _busy = true;
        _formNotice = null;
      });
      try {
        final dormName = _detectedDormName ?? wifi.portalLastActionsDorm ?? wifi.portalDormName;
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
          _formNotice = null;
          _openOtpStage();
        }
      } catch (err) {
        if (mounted) _setNotice(errorMessage(err));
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
      final started = DateTime.now();
      final e = _email.text.trim().toLowerCase();
      if (!AppConfig.isConfigured) {
        DemoBackend.instance.verifySignupOtpDemo(email: e, code: _code.text);
        await _finishBloomVerification(started);
        if (!mounted) return;
        _enterLocalSession(UserRole.student);
      } else {
        final pendingOtp = ref.read(pendingLoginOtpProvider.notifier);
        pendingOtp.set(true);
        try {
          await ref.read(coreRepoProvider).verifySignupOtp(e, _code.text);
          await _finishBloomVerification(started);
        } finally {
          pendingOtp.set(false);
        }
      }
    } catch (err) {
      if (mounted) {
        final msg = errorMessage(err);
        if (_otpSent) {
          await _handleOtpFailure(msg);
        } else {
          _setNotice(msg);
        }
      }
    } finally {
      if (mounted && _busy) setState(() => _busy = false);
    }
  }

  Future<void> _handleOtpFailure(String msg) async {
    setState(() {
      _busy = false;
      _otpError = msg;
    });
    if (_isLiveBinding) {
      await Future<void>.delayed(const Duration(milliseconds: 850));
    }
    if (!mounted) return;
    _code.clear();
    setState(() {});
  }

  Future<void> _finishBloomVerification(DateTime startedAt) async {
    if (!_isLiveBinding) {
      if (mounted) setState(() => _verifiedSuccess = true);
      return;
    }
    const minSpin = Duration(milliseconds: 1900);
    final elapsed = DateTime.now().difference(startedAt);
    if (elapsed < minSpin) {
      await Future<void>.delayed(minSpin - elapsed);
    }
    if (!mounted) return;
    setState(() => _verifiedSuccess = true);
    await Future<void>.delayed(const Duration(milliseconds: 1350));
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

    final registerBlocked = isRegister && !_otpSent && (!wifi.connected || !_gsbPortalConnected);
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

    return PopScope(
      canPop: _onLogin && !isRegister,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_otpSent) {
          _closeOtpStage();
        } else if (isRegister) {
          _switchMode(_StudentAuthMode.login);
        }
      },
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.35,
        child: Scaffold(
          backgroundColor: scheme.surface,
          resizeToAvoidBottomInset: false,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final media = MediaQuery.of(context);
              AuthLayout makeLayout(double kb) => AuthLayout(
                    size: constraints.biggest,
                    safe: media.viewPadding,
                    keyboard: kb,
                  );
              final keyboard = media.viewInsets.bottom;
              final layout = makeLayout(_otpSent ? _keyboardBefore : keyboard);
              return _buildUnifiedScene(
                context: context,
                layout: layout,
                keyboard: keyboard,
                wifiAsync: wifiAsync,
                wifi: wifi,
                liveDorm: liveDorm,
                isRegister: isRegister,
                registerBlocked: registerBlocked,
                buttonLabel: buttonLabel,
                currentLang: currentLang,
                successColor: successColor,
                errorColor: errorColor,
                muted: muted,
                scheme: scheme,
              );
            },
          ),
        ),
      ),
    );
  }

  static const _trails = [
    LinearGradient(colors: [Color(0xFFF1B888), Color(0xFFD97736)]),
    LinearGradient(colors: [Color(0xFF56B3A9), Color(0xFF237B75)]),
  ];
  static const _noTrails = [
    LinearGradient(colors: [Colors.transparent, Colors.transparent]),
    LinearGradient(colors: [Colors.transparent, Colors.transparent]),
  ];

  static double _fadeWithKeyboard(double openness) => ((openness - 0.45) / 0.4).clamp(0.0, 1.0);

  Silk _loginArt(AuthLayout layout) => Silk(
        folds: cepteLoginFolds,
        drape: layout.loginSilk,
        motion: _loginSilk,
        ground: AppColors.primary,
      );

  Widget _brandMark({Animation<double>? word}) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: Image.asset('assets/images/logo.png', width: 38, height: 38, fit: BoxFit.cover),
      ),
      const SizedBox(width: 9),
      if (word == null)
        const Text(
          'cepteYURT',
          style: TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w800, letterSpacing: -0.3),
        )
      else
        FadeTransition(
          opacity: word,
          child: const Text(
            'cepteYURT',
            style: TextStyle(color: Colors.white, fontSize: 17.5, fontWeight: FontWeight.w800, letterSpacing: -0.3),
          ),
        ),
    ]);
  }

  Widget _buildUnifiedScene({
    required BuildContext context,
    required AuthLayout layout,
    required double keyboard,
    required AsyncValue<GsbWifiStatus> wifiAsync,
    required GsbWifiStatus wifi,
    required String? liveDorm,
    required bool isRegister,
    required bool registerBlocked,
    required String buttonLabel,
    required String currentLang,
    required Color successColor,
    required Color errorColor,
    required Color muted,
    required ColorScheme scheme,
  }) {
    const sway = SheetClipper.sway;
    final drop = layout.size.height - layout.seam;
    final lift = layout.seam - layout.sheetTop;
    final overhang = math.max(120.0, lift + SheetClipper.crest * 2);

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Giriş İpek Arka Planı + Dokunmatik Sürükleme + Başlık
        GestureDetector(
          excludeFromSemantics: true,
          onVerticalDragUpdate: (d) => _dragSilk(d, layout.size.width),
          onVerticalDragEnd: _releaseSilk,
          child: AnimatedBuilder(
            animation: Listenable.merge([_turn, _recover]),
            builder: (context, art) => Visibility(
              visible: _turn.value != 1 && _recover.value == 0,
              maintainState: true,
              maintainAnimation: true,
              maintainSize: true,
              maintainInteractivity: true,
              maintainSemantics: true,
              child: art!,
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _loginArt(layout),
                Positioned(
                  left: layout.columnLeft,
                  width: layout.columnWidth,
                  bottom: layout.size.height - layout.seam + 22,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: _fadeWithKeyboard(layout.loginOpenness),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          LightReveal(
                            presence: _opening.heading(0),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                AppI18n.t(context, 'Tekrar Hoş Geldin', 'Welcome Back'),
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: layout.loginTitleSize,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  height: 1.05,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          LightReveal(
                            presence: _opening.heading(1),
                            child: Text(
                              AppI18n.t(context, 'Malatya Yurt Öğrencileri Platformu', 'Malatya Dormitory Student Platform'),
                              style: const TextStyle(color: Colors.white70, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // 2. İlk Kayıt İpek Dalga Katmanı (Giriş → Kayıt geçişinde arkadan yükselir)
        IgnorePointer(
          child: Silk(
            folds: cepteSignUpFolds,
            drape: layout.signUpSilk,
            motion: _signUpSilk,
            source: layout.seam + SheetClipper.sway + 6,
            ease: Curves.easeInOutSine,
            curl: layout.seam * 0.26,
          ),
        ),

        // 3. İlk Kayıt Başlığı + Ortak Üst Logo / Dil Seçici (Giriş ok butonu yok)
        if (_act == _AuthAct.live && !_otpSent)
          Positioned(
            left: layout.logoCorner.dx,
            top: layout.logoCorner.dy,
            child: _brandMark(),
          ),
        if (!_otpSent)
          Positioned(
            right: AuthLayout.gutter,
            top: layout.safe.top + 16,
            child: Container(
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
          ),
        Positioned(
          left: layout.columnLeft,
          width: layout.columnWidth,
          bottom: layout.size.height - layout.sheetTop + 26,
          child: IgnorePointer(
            child: Opacity(
              opacity: _fadeWithKeyboard(layout.signUpOpenness),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LightReveal(
                    presence: _turning.title(0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AppI18n.t(context, 'Yurduna Hoş Geldin', 'Create Account'),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: layout.loginTitleSize,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1.05,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  LightReveal(
                    presence: _turning.title(1),
                    child: Text(
                      AppI18n.t(context, 'GSB Wi-Fi ile yurdunu otomatik doğrula', 'Auto-verify your dorm with GSB Wi-Fi'),
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // 4. Arkasında 2 Renkli Katman Sürüklenen Kıvrımlı Form Sayfası + MorphColumn
        Positioned(
          key: const ValueKey('form-sheet'),
          top: layout.seam - overhang,
          left: 0,
          right: 0,
          height: drop + overhang,
          child: TrailingPanel(
            motions: _opening.form,
            slide: Tween(
              begin: Offset.zero,
              end: Offset(0, (drop + sway + 4) / (drop + overhang)),
            ),
            shapes: [
              for (final (i, open) in _opening.form.indexed)
                SheetClipper(
                  open: open,
                  turn: _turning.sheet[i],
                  overhang: overhang,
                  lift: lift,
                ),
            ],
            trails: _otpSent ? _noTrails : _trails,
            child: ColoredBox(
              color: scheme.surface,
              child: AnimatedBuilder(
                animation: _turning.form,
                builder: (context, form) => Padding(
                  padding: EdgeInsets.only(
                    top: overhang + ui.lerpDouble(sway, 24 - lift, MorphColumn.glide.transform(_turning.form.value))!,
                  ),
                  child: form,
                ),
                child: Available(
                  when: _act == _AuthAct.live && _onLogin,
                  child: FadeTransition(
                    opacity: _recovering.form,
                    child: SingleChildScrollView(
                      controller: _scroll,
                      padding: EdgeInsets.fromLTRB(
                        24,
                        4,
                        24,
                        math.max(keyboard, layout.safe.bottom) + 20,
                      ),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Reveal(
                              presence: _opening.row(0),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                Center(
                                  child: Pill(
                                    AppI18n.t(context, 'Öğrenci Kaydı ve Girişi', 'Student Sign Up & Login'),
                                    color: scheme.primary,
                                    icon: Icons.school_outlined,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _AuraModeSwitcher(mode: _mode, onChanged: _switchMode),
                              ]),
                            ),
                            const SizedBox(height: 14),
                            MorphColumn(
                              turn: _turning.form,
                              children: [
                                // Sadece İlk Kayıt: GSB Wi-Fi + T.C./Şifre Bağlantı Kartı
                                MorphRow(
                                  before: null,
                                  after: 4,
                                  child: Available(
                                    when: isRegister,
                                    hide: !isRegister && _turn.value == 0,
                                    child: Reveal(
                                      presence: _turning.extra,
                                      from: const Offset(0, -0.25),
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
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
                                          onOpenWifiSettings: () async {
                                            await GsbWifiService.openWifiSettings();
                                            ref.invalidate(gsbWifiStatusProvider);
                                          },
                                        ),
                                        const SizedBox(height: 14),
                                        AuraCard(
                                          tint: scheme.primary,
                                          variant: 1,
                                          child: Padding(
                                            padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
                                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                              _MiniSectionTitle(
                                                icon: Icons.wifi_tethering_rounded,
                                                title: AppI18n.t(context, '1. GSB Wi-Fi Bağlantısı & Yurt', '1. GSB Wi-Fi Connection & Dorm'),
                                                trailing: Pill(
                                                  _gsbPortalConnected
                                                      ? AppI18n.t(context, 'Bağlandı', 'Connected')
                                                      : AppI18n.t(context, 'Cihazda Şifreli', 'Encrypted on Device'),
                                                  color: successColor,
                                                  icon: Icons.verified_user_outlined,
                                                ),
                                              ),
                                              Text(
                                                AppI18n.t(
                                                  context,
                                                  'Önce T.C. Kimlik No ve GSB şifrenle bağlan; yurdun otomatik çekilip kayıt butonu açılacaktır.',
                                                  'Connect with your ID & GSB password first; your dorm will be fetched to unlock sign up.',
                                                ),
                                                style: TextStyle(fontSize: 11.3, color: muted, height: 1.3),
                                              ),
                                              const SizedBox(height: 6),
                                              TextField(
                                                controller: _tc,
                                                enabled: !_gsbPortalConnected,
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
                                              const SizedBox(height: 8),
                                              TextField(
                                                controller: _gsbPassword,
                                                enabled: !_gsbPortalConnected,
                                                obscureText: _obscureGsbPwd,
                                                onSubmitted: (_) => _connectGsbForRegister(wifi),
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
                                              const SizedBox(height: 12),
                                              FilledButton(
                                                onPressed: (_gsbConnecting || _gsbPortalConnected) ? null : () => _connectGsbForRegister(wifi),
                                                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                                  if (_gsbConnecting)
                                                    const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                                  else
                                                    Icon(_gsbPortalConnected ? Icons.check_circle_rounded : Icons.wifi_tethering_rounded, size: 18),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    _gsbPortalConnected
                                                        ? AppI18n.t(context, 'GSB Wi-Fi Bağlandı', 'GSB Wi-Fi Connected')
                                                        : AppI18n.t(context, 'GSB Wi-Fi’ye Bağlan', 'Connect GSB Wi-Fi'),
                                                  ),
                                                ]),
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
                                                      : AppI18n.t(context, 'Bağlan butonuna basınca GSB Wi-Fi’den otomatik çekilir.', 'Auto-fetched from GSB Wi-Fi on connect.'),
                                                ),
                                              ),
                                            ]),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          AppI18n.t(context, '2. Hesap Bilgileri', '2. Account Details'),
                                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ),

                                // Sadece İlk Kayıt: Ad Soyad
                                MorphRow(
                                  before: null,
                                  after: 8,
                                  child: Available(
                                    when: isRegister,
                                    hide: !isRegister && _turn.value == 0,
                                    child: Reveal(
                                      presence: _turning.name,
                                      from: const Offset(0, -0.3),
                                      child: TextField(
                                        controller: _fullName,
                                        textCapitalization: TextCapitalization.words,
                                        textInputAction: TextInputAction.next,
                                        decoration: _cleanUnderline(
                                          context,
                                          label: AppI18n.t(context, 'Ad Soyad', 'Full Name'),
                                          icon: Icons.person_outline_rounded,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),

                                // Ortak Satır 1: E-posta
                                MorphRow(
                                  before: 0,
                                  after: 8,
                                  child: Reveal(
                                    presence: _opening.row(1),
                                    child: TextField(
                                      controller: _email,
                                      enabled: !_otpSent,
                                      keyboardType: TextInputType.emailAddress,
                                      autofillHints: const [AutofillHints.email],
                                      decoration: _cleanUnderline(
                                        context,
                                        label: AppI18n.t(context, 'E-posta adresi', 'Email address'),
                                        hint: 'ornek@gmail.com',
                                        helper: isRegister
                                            ? AppI18n.t(context, '.edu.tr zorunlu değil; istersen profilden doğrulayabilirsin.', '.edu.tr is optional; you can verify later in profile.')
                                            : null,
                                        icon: Icons.mail_outline_rounded,
                                      ),
                                    ),
                                  ),
                                ),

                                // Ortak Satır 2: Şifre (+ İlk Kayıt'ta güç çubuğu)
                                if (!_useLoginOtp || isRegister)
                                  MorphRow(
                                    before: 10 + layout.loginAir * 0.14,
                                    after: 8,
                                    child: Reveal(
                                      presence: _opening.row(2),
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                        TextField(
                                          controller: _password,
                                          obscureText: _obscurePwd,
                                          textInputAction: isRegister ? TextInputAction.next : TextInputAction.done,
                                          onChanged: (_) => setState(() {}),
                                          onSubmitted: isRegister ? null : (_) => _submitLogin(),
                                          decoration: _cleanUnderline(
                                            context,
                                            label: isRegister
                                                ? AppI18n.t(context, 'Şifre (en az 6 karakter)', 'Password (min. 6 chars)')
                                                : AppI18n.t(context, 'Şifre', 'Password'),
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
                                        if (isRegister) MotionPasswordStrengthBar(password: _password.text),
                                      ]),
                                    ),
                                  ),

                                // Sadece İlk Kayıt: Şifre Tekrar
                                MorphRow(
                                  before: null,
                                  after: 8,
                                  child: Available(
                                    when: isRegister,
                                    hide: !isRegister && _turn.value == 0,
                                    child: Reveal(
                                      presence: _turning.confirm,
                                      from: const Offset(0, -0.35),
                                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                        TextField(
                                          controller: _passwordConfirm,
                                          obscureText: _obscureConfirm,
                                          textInputAction: TextInputAction.done,
                                          onSubmitted: (_) => _submitRegister(wifi),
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
                                        const SizedBox(height: 10),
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
                                      ]),
                                    ),
                                  ),
                                ),

                                // Sadece Giriş: Şifremi unuttum / E-posta koduyla giriş
                                MorphRow(
                                  before: layout.loginAir * 0.08,
                                  after: null,
                                  child: Available(
                                    when: !isRegister,
                                    child: FadeTransition(
                                      opacity: _turning.forgot,
                                      child: Reveal(
                                        presence: _opening.row(3),
                                        child: Align(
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
                                      ),
                                    ),
                                  ),
                                ),

                                // Ortak Ana Buton (Roll geçişli) + Bilgilendirme
                                MorphRow(
                                  before: 12 + layout.loginAir * 0.16,
                                  after: 18,
                                  child: Reveal(
                                    presence: _opening.row(4),
                                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                      InlineFormNotice(message: _formNotice, isError: _formNoticeError),
                                      MotionPrimaryButton(
                                        enabled: !registerBlocked,
                                        state: _busy ? SubmitButtonState.busy : SubmitButtonState.idle,
                                        onPressed: (_busy || registerBlocked)
                                            ? null
                                            : () => isRegister ? _submitRegister(wifi) : _submitLogin(),
                                        label: Roll(
                                          turn: _turning.labels,
                                          before: Text(_useLoginOtp
                                              ? AppI18n.t(context, 'Tek Kullanımlık Kod Gönder', 'Send One-Time Code')
                                              : AppI18n.t(context, 'Giriş Yap', 'Sign In')),
                                          after: Text(AppI18n.t(context, 'Kayıt Ol ve Kod Gönder', 'Sign Up & Send Code')),
                                        ),
                                      ),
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
                                      if (!isRegister) ...[
                                        const SizedBox(height: 14),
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
                                              style: TextStyle(fontSize: 11.3, color: muted, height: 1.35),
                                            ),
                                          ),
                                        ]),
                                      ],
                                    ]),
                                  ),
                                ),
                              ],
                            ),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        // 5. E-posta Kodu / OTP Sahnesi (Mektup Zarfı Katlama + 6 Haneli Kod)
        if (_otpSent) ...[
          Positioned.fill(
            child: FadeTransition(
              opacity: _recovering.boxes,
              child: SafeArea(
                child: SingleChildScrollView(
                  controller: _otpScroll,
                  padding: EdgeInsets.fromLTRB(
                    24,
                    layout.codeLetterRect.height + 76,
                    24,
                    math.max(keyboard, 24),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        _SixBoxOtpCard(
                          key: ValueKey(isRegister ? 'reg-otp' : 'login-otp'),
                          email: _email.text.trim().toLowerCase(),
                          dormName: isRegister ? liveDorm : null,
                          controller: _code,
                          entrance: _recovering.boxes,
                          stage: _verifiedSuccess
                              ? CodeStage.verified
                              : (_busy
                                  ? CodeStage.checking
                                  : (_otpError != null ? CodeStage.rejected : CodeStage.entering)),
                          errorText: _otpError,
                          onChanged: () => setState(() => _otpError = null),
                          onSubmit: () => isRegister ? _submitRegister(wifi) : _submitLogin(),
                        ),
                        const SizedBox(height: 16),
                        if (_verifiedSuccess)
                          Center(
                            child: Pill(
                              AppI18n.t(context, 'Doğrulandı! Yurduna geçiliyor…', 'Verified! Opening your dorm…'),
                              color: successColor,
                              icon: Icons.verified_rounded,
                            ),
                          )
                        else ...[
                          MotionPrimaryButton(
                            state: _busy ? SubmitButtonState.busy : SubmitButtonState.idle,
                            onPressed: _busy ? null : () => isRegister ? _submitRegister(wifi) : _submitLogin(),
                            label: Text(buttonLabel),
                          ),
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: _busy ? null : _closeOtpStage,
                            child: Text(AppI18n.t(context, 'Bilgileri düzenle / geri dön', 'Edit details / back')),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: layout.backCorner.dx,
            top: layout.backCorner.dy,
            child: FadeTransition(
              opacity: _recovering.back,
              child: IconButton(
                tooltip: 'Geri',
                onPressed: _busy ? null : _closeOtpStage,
                icon: Icon(Icons.arrow_back_rounded, color: scheme.onSurface),
              ),
            ),
          ),
          _buildLetterOverlay(layout),
        ],

        // 6. Açılış Logo Yolculuğu (Splash → Sol Üst Köşe)
        if (_act != _AuthAct.live) _buildSplashLogo(layout),
        if (_act == _AuthAct.splash)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _skipSplash,
          ),
      ],
    );
  }

  Widget _buildLetterOverlay(AuthLayout layout) {
    const disc = 38.0;
    final art = _loginArt(layout);
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final logoCenter = layout.logoCorner + const Offset(disc / 2, disc / 2);

    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: Listenable.merge([_recover, _otpScroll]),
          builder: (context, _) {
            if (_recover.value == 0) return const SizedBox.shrink();
            final scrollOffset = _otpScroll.hasClients ? _otpScroll.offset.clamp(0.0, 120.0) : 0.0;
            final collapse = (scrollOffset / 88.0).clamp(0.0, 1.0);
            final envScale = 1.0 - 0.46 * collapse;
            final envShiftY = -collapse * (layout.codeLetterRect.height * 0.52 + 18);
            final envOpacity = (1.0 - collapse).clamp(0.0, 1.0);
            if (envOpacity <= 0.01) return const SizedBox.shrink();
            final pose = LetterPose(
              page: layout.size,
              seam: layout.seam,
              rest: layout.codeLetterRect,
              settled: _recovering.settle.value,
              folds: [for (final f in _recovering.folds) f.value],
              flown: _recovering.flight.value,
              pressed: _recovering.press.value,
              risen: _recovering.rise.value,
            );
            final (seal, size) = pose.seal(logoCenter, disc);
            final anchor = layout.codeLetterRect.topCenter;
            return Opacity(
              opacity: envOpacity,
              child: Transform.translate(
                offset: Offset(0, envShiftY),
                child: Transform(
                  alignment: Alignment(
                    (anchor.dx / layout.size.width) * 2 - 1,
                    (anchor.dy / layout.size.height) * 2 - 1,
                  ),
                  transform: Matrix4.diagonal3Values(envScale, envScale, 1),
                  child: RepaintBoundary(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(
                          painter: LetterPainter(
                            pose: pose,
                            pixelRatio: pixelRatio,
                            print: pose.closed
                                ? null
                                : _paper.print(art, layout.size, layout.seam + SheetClipper.sway + 8, pixelRatio),
                          ),
                        ),
                        Transform(
                          transform: Matrix4.translationValues(seal.dx, seal.dy, 0)
                            ..multiply(Matrix4.diagonal3Values(size / disc, size / disc, 1))
                            ..multiply(Matrix4.translationValues(-disc / 2, -disc / 2, 0)),
                          child: Align(
                            alignment: Alignment.topLeft,
                            child: _brandMark(word: _recovering.name),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSplashLogo(AuthLayout layout) {
    const splashScale = 1.9;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomSingleChildLayout(
          delegate: _SplashLogoDelegate(
            travel: _opening.logo,
            scale: splashScale,
            corner: layout.logoCorner,
          ),
          child: ScaleTransition(
            alignment: Alignment.topLeft,
            scale: _opening.logo.drive(Tween<double>(begin: splashScale, end: 1)),
            child: FadeTransition(
              opacity: _opening.mark,
              child: _brandMark(word: _opening.name),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashLogoDelegate extends SingleChildLayoutDelegate {
  _SplashLogoDelegate({required this.travel, required this.scale, required this.corner})
      : super(relayout: travel);

  final Animation<double> travel;
  final double scale;
  final Offset corner;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final center = size.center(Offset.zero);
    final from = center - Offset(childSize.width, childSize.height) * (scale / 2);
    return Offset.lerp(from, corner, travel.value)!;
  }

  @override
  bool shouldRelayout(_SplashLogoDelegate old) =>
      old.corner != corner || old.travel != travel || old.scale != scale;
}

class _AuraModeSwitcher extends StatelessWidget {
  const _AuraModeSwitcher({required this.mode, required this.onChanged});
  final _StudentAuthMode mode;
  final ValueChanged<_StudentAuthMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackBg = isDark ? scheme.surfaceContainerHigh : const Color(0xFFF3F6F8);
    final border = isDark ? const Color(0xFF2A3640) : const Color(0xFFE0E8EC);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(children: [
        Expanded(
          child: _AuraModeTab(
            icon: Icons.login_rounded,
            label: AppI18n.t(context, 'Giriş Yap', 'Sign In'),
            selected: mode == _StudentAuthMode.login,
            variant: 0,
            onTap: () => onChanged(_StudentAuthMode.login),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _AuraModeTab(
            icon: Icons.wifi_lock_outlined,
            label: AppI18n.t(context, 'İlk Kayıt', 'First Sign Up'),
            selected: mode == _StudentAuthMode.register,
            variant: 1,
            onTap: () => onChanged(_StudentAuthMode.register),
          ),
        ),
      ]),
    );
  }
}

class _AuraModeTab extends StatelessWidget {
  const _AuraModeTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.variant,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final int variant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = mutedTextColor(context);
    final cardBg = isDark ? scheme.surface : Colors.white;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: selected ? cardBg : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: selected ? Border.all(color: scheme.primary.withValues(alpha: 0.28), width: 1.1) : null,
        boxShadow: selected
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: isDark ? 0.20 : 0.10),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Stack(children: [
            if (selected)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: 11,
                child: CustomPaint(
                  painter: _AuraTabWavePainter(
                    color: isDark ? Color.lerp(scheme.primary, Colors.black, 0.2)! : scheme.primary,
                    variant: variant,
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(10, selected ? 12 : 10, 10, 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(icon, size: 17, color: selected ? scheme.primary : muted),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? scheme.primary : muted,
                    ),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _AuraTabWavePainter extends CustomPainter {
  const _AuraTabWavePainter({required this.color, required this.variant});
  final Color color;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final back = Path()..lineTo(0, h * 0.72);
    final front = Path()..lineTo(0, h * 0.50);

    if (variant.isEven) {
      back
        ..quadraticBezierTo(w * 0.35, h * 1.05, w * 0.70, h * 0.65)
        ..quadraticBezierTo(w * 0.88, h * 0.45, w, h * 0.75);
      front
        ..quadraticBezierTo(w * 0.30, h * 0.22, w * 0.65, h * 0.62)
        ..quadraticBezierTo(w * 0.86, h * 0.85, w, h * 0.42);
    } else {
      back
        ..quadraticBezierTo(w * 0.32, h * 0.42, w * 0.68, h * 0.96)
        ..quadraticBezierTo(w * 0.88, h * 1.08, w, h * 0.62);
      front
        ..quadraticBezierTo(w * 0.28, h * 0.85, w * 0.62, h * 0.42)
        ..quadraticBezierTo(w * 0.86, h * 0.18, w, h * 0.56);
    }

    back
      ..lineTo(w, 0)
      ..close();
    front
      ..lineTo(w, 0)
      ..close();

    canvas.drawPath(back, Paint()..color = color.withValues(alpha: 0.16));
    canvas.drawPath(front, Paint()..color = color.withValues(alpha: 0.34));
  }

  @override
  bool shouldRepaint(covariant _AuraTabWavePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.variant != variant;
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
    required this.onOpenWifiSettings,
  });

  final GsbWifiStatus status;
  final bool loading;
  final String? liveLine;
  final VoidCallback onRetry;
  final VoidCallback onRequestPermission;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onOpenWifiSettings;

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

    return AuraCard(
      tint: scheme.primary,
      variant: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 10, 12),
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
                  : AppI18n.t(context, 'Wi-Fi Aç →', 'Open Wi-Fi →'),
              ok: widget.status.isGsbWifi,
              accent: widget.status.isGsbWifi ? successColor : warnColor,
              onTap: widget.status.isGsbWifi ? null : widget.onOpenWifiSettings,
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
      ),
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
    required this.entrance,
    required this.stage,
    required this.onChanged,
    required this.onSubmit,
    this.dormName,
    this.errorText,
  });

  final String email;
  final String? dormName;
  final TextEditingController controller;
  final Animation<double> entrance;
  final CodeStage stage;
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
          RollingLabel(
            stage == CodeStage.verified
                ? AppI18n.t(context, 'Doğrulandı!', 'Verified!')
                : errorText != null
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
          const SizedBox(height: 12),
          SizedBox(
            height: CodeBloom.height + 16,
            child: Stack(alignment: Alignment.center, children: [
              CodeBloom(
                code: controller.text,
                stage: stage,
                active: stage == CodeStage.entering,
                entrance: entrance,
                outcome: entrance,
                drop: 10,
                bloom: 0.78,
                source: const Offset(0, -110),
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
