import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/providers.dart';
import 'package:malatya_yurt/main.dart';
import 'package:malatya_yurt/models/models.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('Ana sayfada sol üç çizgi menüsü (Drawer), 2x2 Hızlı Araçlar ve koyu tema geçişi çalışır', (WidgetTester tester) async {
    DemoBackend.instance.currentRole = UserRole.student;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => DemoModeNotifier(initialActive: true)),
          demoRoleProvider.overrideWith(() => DemoRoleNotifier(initialRole: UserRole.student)),
        ],
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Ana Sayfa grupları, 2x2 Hızlı Araçlar ve NotchDock alt çubuğu
    expect(find.text('Bugün Yurtta'), findsOneWidget);
    expect(find.text('Hızlı Araçlar'), findsOneWidget);
    expect(find.byType(BottomAppBar), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);

    // Ortadaki NotchDock hızlı işlemler menüsü açılır
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Hızlı İşlemler'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    // Sol üst üç çizgi menüsü açılır
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Profil & Taleplerim'), findsOneWidget);
    final drawerList = find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)).first;
    await tester.scrollUntilVisible(find.text('Otomatik GSB Wi-Fi'), 150, scrollable: drawerList);
    expect(find.text('Otomatik GSB Wi-Fi'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('EN'), 150, scrollable: drawerList);
    expect(find.text('EN'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Koyu Tema'), 150, scrollable: drawerList);
    expect(find.text('Koyu Tema'), findsOneWidget);

    // Koyu tema ve İngilizce dil geçişi hata vermeden çalışır
    await tester.tap(find.text('Koyu Tema'));
    await tester.pumpAndSettle();
    expect(find.text('Açık Tema'), findsOneWidget);

    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Light Mode'), findsOneWidget);

    // Görünüm & Ayarlar ekranı (Tema Rengi, Yazı Boyutu, Arayüz Stili)
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();
    expect(find.text('THEME COLOR'), findsOneWidget);
    expect(find.text('TEXT SIZE'), findsOneWidget);
    expect(find.text('UI STYLE'), findsOneWidget);
  });
}
