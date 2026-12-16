import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:malatya_yurt/core/gsb_wifi_service.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/providers.dart';
import 'package:malatya_yurt/features/modules/meals_screen.dart';
import 'package:malatya_yurt/main.dart';
import 'package:malatya_yurt/models/models.dart';

void _expectNoDemoLabels() {
  expect(find.textContaining('DEMO', findRichText: true), findsNothing);
  expect(find.textContaining('Demo', findRichText: true), findsNothing);
  expect(find.textContaining('demo', findRichText: true), findsNothing);
  expect(find.textContaining('Önizleme', findRichText: true), findsNothing);
  expect(find.textContaining('Simülasyon', findRichText: true), findsNothing);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  test('GsbWifiService SSID eşleştirmesi GSB/KYK ağlarını kabul eder, diğerlerini reddeder', () {
    expect(GsbWifiService.isAllowedSsid('GSBWIFI'), isTrue);
    expect(GsbWifiService.isAllowedSsid('"GSB-WiFi-44"'), isTrue);
    expect(GsbWifiService.isAllowedSsid('kyk_wifi'), isTrue);
    expect(GsbWifiService.isAllowedSsid('Ev-Fiber-5G'), isFalse);
    expect(GsbWifiService.isAllowedSsid('NOTGSB'), isFalse);
    expect(GsbWifiService.isAllowedSsid(null), isFalse);
  });

  testWidgets('Ekranda hiçbir Demo etiketi yok; İlk Kayıt GSB Wi-Fi yokken kilitli, Giriş Yap ve personel girişi çalışır', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Ayrı Öğrenci giriş/kayıt ekranı — sıfır Demo etiketi
    expect(find.text('cepteYURT'), findsOneWidget);
    expect(find.text('Öğrenci Kaydı ve Girişi'), findsOneWidget);
    expect(find.text('Personel / Yönetici Girişi'), findsOneWidget);
    _expectNoDemoLabels();

    // 2. İlk Kayıt: GSB Wi-Fi doğrulanmadan buton kilitli olmalı
    await tester.tap(find.text('İlk Kayıt'));
    await tester.pumpAndSettle();
    expect(find.text('GSB Wi-Fi Bağlantısı Gerekli'), findsOneWidget);
    _expectNoDemoLabels();
    final blockedBtn = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Kayıt Ol ve Kod Gönder'));
    expect(blockedBtn.onPressed, isNull);

    // 3. Giriş Yap GSB Wi-Fi olmadan e-posta + şifre ile çalışır
    await tester.tap(find.text('Giriş Yap').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'ogun.yildirim@inonu.edu.tr');
    await tester.enterText(find.byType(TextField).at(1), 'herhangisifre');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Giriş Yap'));
    await tester.tap(find.widgetWithText(FilledButton, 'Giriş Yap'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hoş geldin'), findsOneWidget);
    expect(find.text('Ana Sayfa'), findsOneWidget);
    expect(find.text('Hizmetler'), findsOneWidget);
    expect(find.text('Meydan'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
    _expectNoDemoLabels();

    // Öğrenci panelinden normal Çıkış Yap
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Çıkış Yap'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Çıkış Yap'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Çıkış Yap'));
    await tester.pumpAndSettle();

    // 4. Personel girişi: kullanıcı adı + şifre (GSB Wi-Fi ve .edu.tr yok)
    await tester.ensureVisible(find.text('Personel / Yönetici Girişi'));
    await tester.tap(find.text('Personel / Yönetici Girişi'));
    await tester.pumpAndSettle();
    expect(find.text('cepteYURT Yönetim'), findsOneWidget);
    expect(find.text('GSB Wi-Fi Bağlantısı Gerekli'), findsNothing);
    _expectNoDemoLabels();

    await tester.enterText(find.byType(TextField).at(0), 'memur.ilhanakinci');
    await tester.enterText(find.byType(TextField).at(1), 'memur123');
    await tester.tap(find.widgetWithText(FilledButton, 'Kurumsal Giriş Yap'));
    await tester.pumpAndSettle();

    // İzole 3 sekmeli Yurt Memuru Paneli
    expect(find.text('Gelen Talepler'), findsOneWidget);
    expect(find.text('Talepler'), findsOneWidget);
    expect(find.text('Duyuru & Tesis'), findsOneWidget);
    expect(find.text('Yemek & Kantin'), findsOneWidget);
    expect(find.text('Yetki & Rol'), findsNothing);
    _expectNoDemoLabels();

    // Memur panelinden çıkış (AppBar üç nokta menüsü)
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış yap'));
    await tester.pumpAndSettle();

    // 5. Yönetici girişi: kullanıcı adı + şifre → 4 sekmeli AdminShell ve 7 yurt
    await tester.ensureVisible(find.text('Personel / Yönetici Girişi'));
    await tester.tap(find.text('Personel / Yönetici Girişi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'yonetici');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.tap(find.widgetWithText(FilledButton, 'Kurumsal Giriş Yap'));
    await tester.pumpAndSettle();

    expect(find.text('Genel Bakış & İstatistik'), findsOneWidget);
    expect(find.text('Genel Bakış'), findsOneWidget);
    expect(find.text('Yurtlar'), findsOneWidget);
    expect(find.text('Yetki & Rol'), findsOneWidget);
    expect(find.text('Moderasyon'), findsOneWidget);
    _expectNoDemoLabels();

    await tester.tap(find.text('Yurtlar'));
    await tester.pumpAndSettle();
    const expectedDorms = [
      'Eşref Bitlis Kız Öğrenci Yurdu',
      'Malatya Kız Öğrenci Yurdu',
      'Gözde Kız Öğrenci Yurdu',
      'İlhan Akıncı Erkek Öğrenci Yurdu',
      'Beydağı A Blok Erkek Öğrenci Yurdu',
      'Beydağı B Blok Erkek Öğrenci Yurdu',
      'Battalgazi Erkek Öğrenci Yurdu',
    ];
    for (final name in expectedDorms) {
      await tester.scrollUntilVisible(find.text(name), 150, scrollable: find.byType(Scrollable).last);
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('GSB Wi-Fi bağlıyken İlk Kayıt .edu.tr + şifre + OTP adımını tamamlar', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          gsbWifiStatusProvider.overrideWith(
            (ref) async => const GsbWifiStatus(
              connected: true,
              isWifi: true,
              ssid: 'GSBWIFI',
              message: 'GSB Wi-Fi doğrulandı (GSBWIFI). İlk kaydınızı tamamlayabilirsiniz.',
            ),
          ),
        ],
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('İlk Kayıt'));
    await tester.pumpAndSettle();
    expect(find.text('GSB Wi-Fi Doğrulandı'), findsOneWidget);
    _expectNoDemoLabels();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'yeni.ogrenci@inonu.edu.tr');
    await tester.enterText(fields.at(1), '123456');
    await tester.enterText(fields.at(2), '123456');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kayıt Ol ve Kod Gönder'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kayıt Ol ve Kod Gönder'));
    await tester.pumpAndSettle();

    expect(find.text('6 haneli doğrulama kodu'), findsOneWidget);
    _expectNoDemoLabels();

    await tester.enterText(find.byType(TextField).last, '654321');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kodu Doğrula ve Hesabı Aç'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kodu Doğrula ve Hesabı Aç'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hoş geldin'), findsOneWidget);
    _expectNoDemoLabels();
  });

  test('Yemekhane yorum saat penceresi sınırları doğru çalışır (06–16 kahvaltı, 16–23 akşam)', () {
    expect(activeMealCommentKind(DateTime(2026, 12, 16, 5, 59)), isNull);
    expect(activeMealCommentKind(DateTime(2026, 12, 16, 6, 0)), 'kahvalti');
    expect(activeMealCommentKind(DateTime(2026, 12, 16, 15, 59)), 'kahvalti');
    expect(activeMealCommentKind(DateTime(2026, 12, 16, 16, 0)), 'aksam');
    expect(activeMealCommentKind(DateTime(2026, 12, 16, 22, 59)), 'aksam');
    expect(activeMealCommentKind(DateTime(2026, 12, 16, 23, 0)), isNull);
  });

  testWidgets('MealsScreen günlük yorumlar saatine göre açılır, eklenir/silinir ve gece gizlenir', (WidgetTester tester) async {
    DemoBackend.instance.currentRole = UserRole.student;
    final today = DateTime.now();

    // 1. 09:00 → Kahvaltı yorumları açık, akşam yorumları kapalı ve gizli
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.studentProfile),
          mealClockProvider.overrideWithValue(() => DateTime(today.year, today.month, today.day, 9, 0)),
        ],
        child: const MaterialApp(home: MealsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final verticalScroll = find
        .descendant(
          of: find.byType(TabBarView),
          matching: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down),
        )
        .first;
    await tester.scrollUntilVisible(find.text('Günlük Yemekhane Yorumları'), 200, scrollable: verticalScroll);
    expect(find.text('Açık • 06:00–16:00'), findsOneWidget);
    expect(find.textContaining('menemen ve çay'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'Çaylar çok güzeldi!');
    await tester.ensureVisible(find.byIcon(Icons.send));
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text('Çaylar çok güzeldi!'), findsOneWidget);

    // Kendi yorumunu silme akışı
    await tester.ensureVisible(find.byTooltip('Yorumu sil').first);
    await tester.tap(find.byTooltip('Yorumu sil').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Çaylar çok güzeldi!'), findsNothing);

    // Akşam sekmesinde 09:00'da yorumlar gizli ve kapalı olmalı
    await tester.scrollUntilVisible(find.text('Akşam Yemeği'), -200, scrollable: verticalScroll);
    await tester.tap(find.text('Akşam Yemeği'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Günlük Yemekhane Yorumları'), 200, scrollable: verticalScroll);
    expect(find.text('Kapalı'), findsOneWidget);
    expect(find.textContaining('Akşam çorbası çok iyiydi'), findsNothing);

    // 2. 23:30 → Yorumlar tamamen kapalı ve gizli
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('night'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.studentProfile),
          mealClockProvider.overrideWithValue(() => DateTime(today.year, today.month, today.day, 23, 30)),
        ],
        child: const MaterialApp(home: MealsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Günlük Yemekhane Yorumları'), 200, scrollable: verticalScroll);
    expect(find.text('Kapalı'), findsOneWidget);
    expect(find.textContaining('menemen ve çay'), findsNothing);
    expect(find.textContaining('Akşam çorbası çok iyiydi'), findsNothing);
  });
}

class _FixedBoolNotifier extends DemoModeNotifier {
  _FixedBoolNotifier(this._val);
  final bool _val;
  @override
  bool build() => _val;
}
