import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/core.dart';
import 'core/push_notification_service.dart';
import 'core/session_storage.dart';
import 'data/demo_backend.dart';
import 'data/providers.dart';
import 'features/admin/admin_shell.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/motion/opening_splash_overlay.dart';
import 'features/auth/profile_setup_screen.dart';
import 'features/modules/laundry_screen.dart';
import 'features/modules/meals_screen.dart';
import 'features/shell/student_shell.dart';
import 'features/staff/staff_shell.dart';
import 'models/models.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  final savedAppearance = await loadSavedAppearancePrefs();
  SavedLocalSession? savedSession;
  if (AppConfig.isConfigured) {
    // ignore: deprecated_member_use
    await Supabase.initialize(url: AppConfig.url, anonKey: AppConfig.anonKey);
    await PushNotificationService.init();
  } else {
    savedSession = await SessionStorage.load();
    if (savedSession != null) {
      SessionStorage.applyToDemoBackend(savedSession);
    }
  }
  runApp(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        themeModeProvider.overrideWith(() => ThemeModeNotifier(initial: savedAppearance.themeMode)),
        appearanceProvider.overrideWith(() => AppearanceNotifier(initial: savedAppearance.appearance)),
        localeProvider.overrideWith(() => LocaleNotifier(initial: savedAppearance.locale)),
        if (savedSession != null) ...[
          demoModeProvider.overrideWith(() => DemoModeNotifier(initialActive: true)),
          demoRoleProvider.overrideWith(() => DemoRoleNotifier(initialRole: savedSession!.role)),
        ],
      ],
      child: const CepteYurtApp(),
    ),
  );
}

class CepteYurtApp extends ConsumerWidget {
  const CepteYurtApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);
    final appearance = ref.watch(appearanceProvider);
    return MaterialApp(
      title: 'cepteYURT',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(
        brightness: Brightness.light,
        seedColor: appearance.seedColor,
        uiStyle: appearance.uiStyle,
      ),
      darkTheme: buildTheme(
        brightness: Brightness.dark,
        seedColor: appearance.seedColor,
        uiStyle: appearance.uiStyle,
      ),
      themeMode: themeMode,
      locale: locale,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(appearance.textScale)),
        child: child ?? const SizedBox.shrink(),
      ),
      supportedLocales: const [Locale('tr', 'TR'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AuthGate(),
    );
  }
}

/// Oturum ve rol durumuna göre 3 tamamen ayrı arayüzden birini açar:
/// - Giriş yok → Öğrenci giriş/kayıt ekranı (Personel / Yönetici girişi ayrı ekrandadır)
/// - `UserRole.student` → Profil eksikse Kurulum, tamsa Öğrenci Paneli (`StudentShell`)
/// - `UserRole.staff` → 3 sekmeli Yurt Memuru Paneli (`StaffShell`)
/// - `UserRole.admin` → 4 sekmeli Sistem Yöneticisi Paneli (`AdminShell`)
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  bool _sawLoggedOut = false;
  bool _openingOverlayDone = false;

  bool get _isLiveBinding =>
      !WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  @override
  Widget build(BuildContext context) {
    final screenParam = Uri.base.queryParameters['screen'];
    if (screenParam != null && screenParam.isNotEmpty) {
      final isStaffScreen = screenParam == 'staff';
      final isAdminScreen = screenParam == 'admin';
      DemoBackend.instance.currentRole = isAdminScreen
          ? UserRole.admin
          : isStaffScreen
              ? UserRole.staff
              : UserRole.student;
      final preview = switch (screenParam) {
        'home' => const StudentShell(initialIndex: 0),
        'services' => const StudentShell(initialIndex: 1),
        'square' => const StudentShell(initialIndex: 2),
        'profile' => const StudentShell(initialIndex: 3),
        'laundry' => const LaundryScreen(),
        'meals' => const MealsScreen(),
        'staff' => const StaffShell(initialIndex: 0),
        'admin' => const AdminShell(initialIndex: 0),
        _ => const StudentShell(initialIndex: 0),
      };
      return preview;
    }

    final uid = ref.watch(userIdProvider);
    final pendingLoginOtp = ref.watch(pendingLoginOtpProvider);

    Widget target;
    if (uid.isLoading) {
      target = const _Splash(key: ValueKey('auth-splash'));
    } else if (uid.value == null || pendingLoginOtp) {
      _sawLoggedOut = true;
      target = const LoginScreen(key: ValueKey('auth-login'));
    } else {
      if (_isLiveBinding) {
        unawaited(PushNotificationService.syncTokenForCurrentUser());
      }
      final profile = ref.watch(profileProvider);
      target = profile.when(
        loading: () => const _Splash(key: ValueKey('auth-profile-load')),
        error: (e, _) => Scaffold(
          key: const ValueKey('auth-error'),
          body: AsyncView<void>(
            value: AsyncError(e, StackTrace.empty),
            builder: (_) => const SizedBox(),
            onRetry: () => ref.invalidate(profileProvider),
          ),
        ),
        data: (p) {
          if (p == null) return const LoginScreen(key: ValueKey('auth-login-null'));
          return switch (p.role) {
            UserRole.admin => const AdminShell(key: ValueKey('shell-admin')),
            UserRole.staff => const StaffShell(key: ValueKey('shell-staff')),
            UserRole.student => p.needsSetup
                ? const ProfileSetupScreen(key: ValueKey('shell-setup'))
                : const StudentShell(key: ValueKey('shell-student')),
          };
        },
      );
    }

    final still = MediaQuery.disableAnimationsOf(context);
    final isSigningOut = uid.value == null || pendingLoginOtp;
    final showStartupOverlay = !still &&
        _isLiveBinding &&
        !_sawLoggedOut &&
        !_openingOverlayDone &&
        uid.value != null &&
        !pendingLoginOtp;

    final switcher = AnimatedSwitcher(
      duration: (still || isSigningOut) ? Duration.zero : const Duration(milliseconds: 620),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.center,
        children: [
          if (!isSigningOut) ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: anim.drive(Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero)),
          child: ScaleTransition(
            scale: anim.drive(Tween<double>(begin: 0.965, end: 1.0)),
            child: child,
          ),
        ),
      ),
      child: target,
    );

    if (!showStartupOverlay) return switcher;

    return Stack(
      fit: StackFit.expand,
      children: [
        switcher,
        CepteYurtOpeningOverlay(
          onFinished: () {
            if (mounted) setState(() => _openingOverlayDone = true);
          },
        ),
      ],
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: Color(0xFF0E3B39),
        body: Center(child: CircularProgressIndicator(color: Colors.white70)),
      );
}
