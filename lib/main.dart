import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/core.dart';
import 'data/demo_backend.dart';
import 'data/providers.dart';
import 'features/admin/admin_shell.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/profile_setup_screen.dart';
import 'features/modules/laundry_screen.dart';
import 'features/modules/meals_screen.dart';
import 'features/shell/student_shell.dart';
import 'features/staff/staff_shell.dart';
import 'models/models.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  if (AppConfig.isConfigured) {
    // ignore: deprecated_member_use
    await Supabase.initialize(url: AppConfig.url, anonKey: AppConfig.anonKey);
  }
  runApp(ProviderScope(retry: (_, _) => null, child: const CepteYurtApp()));
}

class CepteYurtApp extends ConsumerWidget {
  const CepteYurtApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'cepteYURT',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(brightness: Brightness.light),
      darkTheme: buildTheme(brightness: Brightness.dark),
      themeMode: themeMode,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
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
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
      return Column(children: [
        const _DemoRoleBanner(),
        Expanded(child: preview),
      ]);
    }

    final isDemo = ref.watch(demoModeProvider);
    final uid = ref.watch(userIdProvider);
    if (uid.isLoading) return const _Splash();
    if (uid.value == null) return const LoginScreen();

    final profile = ref.watch(profileProvider);
    return profile.when(
      loading: () => const _Splash(),
      error: (e, _) => Scaffold(
        body: AsyncView<void>(
          value: AsyncError(e, StackTrace.empty),
          builder: (_) => const SizedBox(),
          onRetry: () => ref.invalidate(profileProvider),
        ),
      ),
      data: (p) {
        if (p == null) return const LoginScreen();
        final child = switch (p.role) {
          UserRole.admin => const AdminShell(),
          UserRole.staff => const StaffShell(),
          UserRole.student => p.needsSetup ? const ProfileSetupScreen() : const StudentShell(),
        };
        if (!isDemo) return child;
        return Column(children: [
          const _DemoRoleBanner(),
          Expanded(child: child),
        ]);
      },
    );
  }
}

/// Yalnızca Demo / Önizleme modundayken Öğrenci / Yurt Memuru / Sistem Yöneticisi
/// panelleri arasında geçiş yapılmasını sağlayan üst şerit.
class _DemoRoleBanner extends ConsumerWidget {
  const _DemoRoleBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(demoRoleProvider);
    void switchRole(UserRole r) {
      ref.read(demoRoleProvider.notifier).setRole(r);
      ref.invalidate(profileProvider);
      ref.invalidate(staffTicketsProvider);
      ref.invalidate(myTicketsProvider);
      ref.invalidate(swapListingsProvider);
    }

    return Material(
      color: const Color(0xFF134E4A),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(children: [
            const Icon(Icons.visibility_outlined, color: Colors.white70, size: 16),
            const SizedBox(width: 6),
            const Text('DEMO:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
            const SizedBox(width: 8),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  _RolePill(label: 'Öğrenci', selected: role == UserRole.student, onTap: () => switchRole(UserRole.student)),
                  const SizedBox(width: 6),
                  _RolePill(label: 'Yurt Memuru', selected: role == UserRole.staff, onTap: () => switchRole(UserRole.staff)),
                  const SizedBox(width: 6),
                  _RolePill(label: 'Yönetici', selected: role == UserRole.admin, onTap: () => switchRole(UserRole.admin)),
                ]),
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: 'Demo modundan çık',
              onPressed: () => ref.read(demoModeProvider.notifier).disable(),
              icon: const Icon(Icons.close, color: Colors.white70, size: 18),
            ),
          ]),
        ),
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  const _RolePill({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? AppColors.apricot : Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.black : Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      );
}

class _Splash extends StatelessWidget {
  const _Splash();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}
