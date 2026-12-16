import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:malatya_yurt/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('cepteYURT ayrı Öğrenci, Yurt Memuru ve Sistem Yöneticisi panellerini ve 7 yurdu gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Ayrı Öğrenci giriş ekranı
    expect(find.text('cepteYURT'), findsOneWidget);
    expect(find.text('Öğrenci Kaydı ve Girişi'), findsOneWidget);
    expect(find.text('Personel / Yönetici Girişi'), findsOneWidget);

    // 2. Ayrı Personel / Yönetici giriş ekranına geçiş
    await tester.tap(find.text('Personel / Yönetici Girişi'));
    await tester.pumpAndSettle();
    expect(find.text('cepteYURT Yönetim'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 3. Demo Öğrenci Paneli
    await tester.ensureVisible(find.text('Öğrenci Paneli'));
    await tester.tap(find.text('Öğrenci Paneli'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hoş geldin'), findsOneWidget);
    expect(find.text('Ana Sayfa'), findsOneWidget);
    expect(find.text('Hizmetler'), findsOneWidget);
    expect(find.text('Meydan'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    // 4. İzole 3 sekmeli Yurt Memuru Paneli (Yönetici sekmesi yok!)
    await tester.tap(find.text('Yurt Memuru'));
    await tester.pumpAndSettle();
    expect(find.text('Gelen Talepler'), findsOneWidget);
    expect(find.text('Talepler'), findsOneWidget);
    expect(find.text('Duyuru & Tesis'), findsOneWidget);
    expect(find.text('Yemek & Kantin'), findsOneWidget);
    expect(find.text('Yetki & Rol'), findsNothing);

    // 5. İzole 4 sekmeli Sistem Yöneticisi Paneli ve 6 güncel yurt adı
    await tester.tap(find.text('Yönetici'));
    await tester.pumpAndSettle();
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
