import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/core.dart';
import 'data/demo_backend.dart';
import 'data/providers.dart';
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
  runApp(ProviderScope(retry: (_, _) => null, child: const MalatyaYurtApp()));
}

class MalatyaYurtApp extends ConsumerWidget {
  const MalatyaYurtApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: 'Malatya Yurt',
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

/// Oturum ve rol durumuna göre doğru arayüzü seçer:
/// giriş yok → Login, öğrenci (profil eksik) → Kurulum, öğrenci → Öğrenci arayüzü,
/// memur/yönetici → Personel paneli (öğrenci arayüzü gizlenir).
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
        'admin' => const StaffShell(initialIndex: 3),
        _ => const StudentShell(initialIndex: 0),
      };
      return Column(children: [
        const _DemoRoleBanner(),
        Expanded(child: preview),
      ]);
    }

    final isDemo = ref.watch(demoModeProvider);
    if (!AppConfig.isConfigured && !isDemo) return const _ConfigMissingScreen();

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
        final child = p.isStaff
            ? const StaffShell()
            : p.needsSetup
                ? const ProfileSetupScreen()
                : const StudentShell();
        if (!isDemo) return child;
        return Column(children: [
          const _DemoRoleBanner(),
          Expanded(child: child),
        ]);
      },
    );
  }
}

/// Demo modundayken Öğrenci / Yurt Memuru / Sistem Yöneticisi
/// rolleri arasında anında geçiş yapmayı sağlayan üst şerit.
class _DemoRoleBanner extends ConsumerWidget {
  const _DemoRoleBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(demoRoleProvider);
    void switchRole(UserRole r) {
      ref.read(demoRoleProvider.notifier).setRole(r);
      ref.invalidate(profileProvider);
      ref.invalidate(staffDormProvider);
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

class _ConfigMissingScreen extends ConsumerWidget {
  const _ConfigMissingScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void startDemo(UserRole role) {
      ref.read(demoModeProvider.notifier).enable(role);
      ref.read(demoRoleProvider.notifier).setRole(role);
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Center(
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF14B8A6)]),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.apartment_rounded, size: 42, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Malatya Yurt Mobil Platformu',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                const Text(
                  'İki Bölgeli (Resmi Yurt İşlemleri & Öğrenci Meydanı) Mimari',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      const Row(children: [
                        Icon(Icons.rocket_launch_outlined, color: AppColors.primary),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Canlı Demo / Sunum Modunda Başlat',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      const Text(
                        'Malatya’daki 4 yurt, 18 hizmet modülü, canlı çamaşırhane sayacı, arıza/şikayet biletleri, becayiş çapraz eşleşmesi ve personel/yönetici panellerini örnek verilerle hemen inceleyin:',
                        style: TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: () => startDemo(UserRole.student),
                        icon: const Icon(Icons.school_outlined),
                        label: const Text('Öğrenci Arayüzü ile Başlat'),
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => startDemo(UserRole.staff),
                            icon: const Icon(Icons.support_agent, size: 18),
                            label: const Text('Yurt Memuru'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => startDemo(UserRole.admin),
                            icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                            label: const Text('Yönetici'),
                          ),
                        ),
                      ]),
                    ]),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Row(children: [
                        Icon(Icons.storage_outlined, size: 18, color: Colors.black54),
                        SizedBox(width: 6),
                        Expanded(child: Text('Supabase Veritabanı Bağlantısı', style: TextStyle(fontWeight: FontWeight.w700))),
                      ]),
                      const SizedBox(height: 8),
                      const SelectableText(
                        'Gerçek Supabase arka ucuyla çalıştırmak için:\n'
                        '1) supabase/migrations/ altındaki 0001, 0002, 0003 SQL dosyalarını ve supabase/seed.sql dosyasını çalıştırın.\n'
                        '2) Uygulamayı şu parametrelerle başlatın:\n'
                        'flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_ANON_KEY=eyJ...',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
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
