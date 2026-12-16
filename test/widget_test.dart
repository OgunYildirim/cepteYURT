import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:malatya_yurt/core/gsb_wifi_service.dart';
import 'package:malatya_yurt/main.dart';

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

  testWidgets('GSB Wi-Fi ilk kayıt engeli, ağdan bağımsız giriş ve personel kullanıcı adı girişi çalışır', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Ayrı Öğrenci giriş/kayıt ekranı
    expect(find.text('cepteYURT'), findsOneWidget);
    expect(find.text('Öğrenci Kaydı ve Girişi'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsWidgets);
    expect(find.text('İlk Kayıt'), findsOneWidget);
    expect(find.text('Personel / Yönetici Girişi'), findsOneWidget);

    // 2. İlk Kayıt: GSB Wi-Fi kapalıyken kayıt butonu kilitli olmalı
    await tester.tap(find.text('İlk Kayıt'));
    await tester.pumpAndSettle();
    expect(find.text('GSB Wi-Fi Bağlantısı Gerekli'), findsOneWidget);
    final blockedBtn = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Kayıt Ol ve Kod Gönder'));
    expect(blockedBtn.onPressed, isNull);

    // 3. Demo GSB Wi-Fi açılınca ilk kayıt + 6 haneli OTP tamamlanır
    await tester.ensureVisible(find.text('GSB Wi-Fi Bağlantı Simülasyonu (Demo)'));
    await tester.tap(find.text('GSB Wi-Fi Bağlantı Simülasyonu (Demo)'));
    await tester.pumpAndSettle();
    expect(find.text('GSB Wi-Fi Doğrulandı'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'yeni.ogrenci@inonu.edu.tr');
    await tester.enterText(fields.at(1), '123456');
    await tester.enterText(fields.at(2), '123456');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kayıt Ol ve Kod Gönder'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kayıt Ol ve Kod Gönder'));
    await tester.pumpAndSettle();

    expect(find.text('6 haneli doğrulama kodu'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '654321');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kodu Doğrula ve Hesabı Aç'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kodu Doğrula ve Hesabı Aç'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hoş geldin'), findsOneWidget);

    // Demo modundan çık
    await tester.tap(find.byTooltip('Demo modundan çık'));
    await tester.pumpAndSettle();

    // 4. Kayıtlı öğrenci GSB Wi-Fi olmadan (Giriş Yap) e-posta + şifre ile girebilir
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

    // Demo modundan çık
    await tester.tap(find.byTooltip('Demo modundan çık'));
    await tester.pumpAndSettle();

    // 5. Personel / Yönetici girişi: kullanıcı adı + şifre (GSB Wi-Fi ve .edu.tr yok)
    await tester.ensureVisible(find.text('Personel / Yönetici Girişi'));
    await tester.tap(find.text('Personel / Yönetici Girişi'));
    await tester.pumpAndSettle();
    expect(find.text('cepteYURT Yönetim'), findsOneWidget);
    expect(find.text('GSB Wi-Fi Bağlantısı Gerekli'), findsNothing);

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

    // Demo modundan çık ve Yönetici kullanıcı adı ile giriş yap
    await tester.tap(find.byTooltip('Demo modundan çık'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Personel / Yönetici Girişi'));
    await tester.tap(find.text('Personel / Yönetici Girişi'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'yonetici');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.tap(find.widgetWithText(FilledButton, 'Kurumsal Giriş Yap'));
    await tester.pumpAndSettle();

    // İzole 4 sekmeli Sistem Yöneticisi Paneli ve 7 güncel yurt adı
    expect(find.text('Genel Bakış & İstatistik'), findsOneWidget);
    expect(find.text('Genel Bakış'), findsOneWidget);
    expect(find.text('Yurtlar'), findsOneWidget);
    expect(find.text('Yetki & Rol'), findsOneWidget);
    expect(find.text('Moderasyon'), findsOneWidget);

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
}
