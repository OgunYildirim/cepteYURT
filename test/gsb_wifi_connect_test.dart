import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('GsbWifiConnectScreen ilk girişte gizlilik notu, akan mesaj ve T.C./şifre formunu gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: GsbWifiConnectScreen(initialHasCreds: false)));
    await tester.pump();

    expect(find.textContaining('GSB Wi-Fi ağına bağlanılıyor, lütfen bekleyin'), findsOneWidget);
    expect(find.textContaining('bizim tarafımızdan görülmez'), findsOneWidget);
    expect(find.text('T.C. Kimlik Numarası'), findsOneWidget);
    expect(find.text('GSB Wi-Fi Şifresi'), findsOneWidget);
    expect(find.text('Şifrele ve GSB Wi-Fi’ye Bağlan'), findsOneWidget);

    // 3 saniye sonra akan bilgilendirici mesaj değişmeli
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('wifi.gsb.gov.tr'), findsWidgets);
  });

  testWidgets('GsbWifiConnectScreen kayıtlı bilgide tek tıkla bağlanma ve silme seçeneği sunar', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: GsbWifiConnectScreen(initialHasCreds: true)));
    await tester.pump();

    expect(find.text('GSB Wi-Fi’ye Otomatik Bağlan'), findsOneWidget);
    expect(find.text('Kayıtlı Bilgileri Sil'), findsOneWidget);
    expect(find.text('T.C. Kimlik Numarası'), findsNothing);
  });
}
