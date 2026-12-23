import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:malatya_yurt/core/session_storage.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/providers.dart';
import 'package:malatya_yurt/main.dart';
import 'package:malatya_yurt/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('SessionStorage oturumu kaydeder, geri yükler ve çıkışta temizler', () async {
    final profile = Profile(
      id: 'u-persist-1',
      email: 'ogrenci.kalici@gmail.com',
      role: UserRole.student,
      fullName: 'Deniz Yılmaz',
      dormitoryId: 'dorm-4',
      isVerified: true,
      registeredViaGsb: true,
      registeredInMalatya: true,
      registeredWifiSsid: 'GSBWIFI',
    );

    expect(await SessionStorage.load(), isNull);
    await SessionStorage.save(profile);

    final loaded = await SessionStorage.load();
    expect(loaded, isNotNull);
    expect(loaded!.role, UserRole.student);
    expect(loaded.profile.email, 'ogrenci.kalici@gmail.com');
    expect(loaded.profile.fullName, 'Deniz Yılmaz');
    expect(loaded.profile.registeredViaGsb, isTrue);
    expect(loaded.profile.registeredInMalatya, isTrue);

    await SessionStorage.clear();
    expect(await SessionStorage.load(), isNull);
  });

  testWidgets('Kayıtlı öğrenci oturumu uygulama açılışında login yerine doğrudan ana sayfayı açar ve çıkışta temizlenir', (WidgetTester tester) async {
    final student = DemoBackend.instance.studentProfile;
    await SessionStorage.save(student);
    final saved = await SessionStorage.load();
    expect(saved, isNotNull);
    SessionStorage.applyToDemoBackend(saved!);

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => DemoModeNotifier(initialActive: true)),
          demoRoleProvider.overrideWith(() => DemoRoleNotifier(initialRole: saved.role)),
        ],
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Login ekranına düşmeden doğrudan StudentShell açılmalı
    expect(find.text('Öğrenci Kaydı ve Girişi'), findsNothing);
    expect(find.textContaining('Hoş geldin'), findsOneWidget);

    // Açıkça çıkış yapılınca oturum silinmeli ve LoginScreen dönmeli
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    final profileScroll = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.text('Çıkış Yap'), 200, scrollable: profileScroll);
    await tester.drag(profileScroll, const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış Yap'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Çıkış Yap'));
    await tester.pumpAndSettle();

    expect(find.text('Öğrenci Kaydı ve Girişi'), findsOneWidget);
    expect(await SessionStorage.load(), isNull);
  });

  testWidgets('Kayıtlı personel ve yönetici oturumları doğrudan kendi panellerinde açılır', (WidgetTester tester) async {
    await SessionStorage.save(DemoBackend.instance.staffProfile);
    final staffSaved = (await SessionStorage.load())!;
    SessionStorage.applyToDemoBackend(staffSaved);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('staff-restore'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => DemoModeNotifier(initialActive: true)),
          demoRoleProvider.overrideWith(() => DemoRoleNotifier(initialRole: staffSaved.role)),
        ],
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gelen Talepler'), findsOneWidget);
    expect(find.text('Öğrenci Kaydı ve Girişi'), findsNothing);

    await SessionStorage.save(DemoBackend.instance.adminProfile);
    final adminSaved = (await SessionStorage.load())!;
    SessionStorage.applyToDemoBackend(adminSaved);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('admin-restore'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => DemoModeNotifier(initialActive: true)),
          demoRoleProvider.overrideWith(() => DemoRoleNotifier(initialRole: adminSaved.role)),
        ],
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Genel Bakış & İstatistik'), findsOneWidget);
    expect(find.text('Öğrenci Kaydı ve Girişi'), findsNothing);
  });
}
