import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malatya_yurt/core/core.dart';
import 'package:malatya_yurt/core/gsb_wifi_service.dart';
import 'package:malatya_yurt/features/modules/gsb_wifi_connect_screen.dart';

void main() {
  test('isValidTcKimlikNo 11 haneli geçerli biçimi kabul eder, diğerlerini reddeder', () {
    expect(GsbWifiService.isValidTcKimlikNo('12345678901'), isTrue);
    expect(GsbWifiService.isValidTcKimlikNo('02345678901'), isFalse);
    expect(GsbWifiService.isValidTcKimlikNo('12345'), isFalse);
    expect(GsbWifiService.isValidTcKimlikNo('1234567890a'), isFalse);
  });

  testWidgets('GsbWifiConnectCard ana sayfa kartını doğru gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: GsbWifiConnectCard())));
    expect(find.text('Otomatik GSB Wi-Fi'), findsOneWidget);
    expect(find.text('Hızlı Bağlan'), findsOneWidget);
  });

  testWidgets('GsbWifiConnectScreen ilk girişte tarayıcı butonu ve dönen mesaj olmadan sabit durum, gizlilik notu ve form gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(brightness: Brightness.dark),
        home: const GsbWifiConnectScreen(initialHasCreds: false, initialConnected: false),
      ),
    );
    await tester.pump();

    expect(find.textContaining('İlk bağlantı için T.C. Kimlik Numaran'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('bizim tarafımızdan görülmez'), findsOneWidget);
    expect(find.text('T.C. Kimlik Numarası'), findsOneWidget);
    expect(find.text('GSB Wi-Fi Şifresi'), findsOneWidget);
    expect(find.text('Şifrele ve GSB Wi-Fi’ye Bağlan'), findsOneWidget);
    // Kullanıcıyı tarayıcıya yönlendiren buton olmamalı
    expect(find.text('wifi.gsb.gov.tr Aç'), findsNothing);

    // 3 saniye sonra mesaj kendi kendine değişmemeli
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.textContaining('İlk bağlantı için T.C. Kimlik Numaran'), findsOneWidget);
  });

  testWidgets('GsbWifiConnectScreen bağlantı sağlandığında tek onay mesajına döner ve yurdu gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(brightness: Brightness.dark),
        home: const GsbWifiConnectScreen(
          initialHasCreds: true,
          initialConnected: true,
          initialDetectedDorm: 'BEYDAĞI ÖĞRENCİ YURDU',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('GSB Wi-Fi bağlantısı sağlandı'), findsOneWidget);
    expect(find.text('Algılanan yurt: BEYDAĞI ÖĞRENCİ YURDU'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Bağlantıyı Yenile'), findsOneWidget);
    expect(find.text('Kayıtlı Bilgileri Sil'), findsOneWidget);
    expect(find.text('wifi.gsb.gov.tr Aç'), findsNothing);
  });
}
