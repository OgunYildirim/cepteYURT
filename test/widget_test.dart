import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:malatya_yurt/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  testWidgets('Malatya Yurt uygulaması Demo modunda Öğrenci ve Personel akışlarını açar', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: const MalatyaYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Malatya Yurt Mobil Platformu'), findsOneWidget);
    expect(find.text('Öğrenci Arayüzü ile Başlat'), findsOneWidget);

    await tester.tap(find.text('Öğrenci Arayüzü ile Başlat'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hoş geldin'), findsOneWidget);
    expect(find.text('Ana Sayfa'), findsOneWidget);
    expect(find.text('Hizmetler'), findsOneWidget);
    expect(find.text('Meydan'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    // Yurt Memuru rolüne geçiş
    await tester.tap(find.text('Yurt Memuru'));
    await tester.pumpAndSettle();

    expect(find.text('Gelen Talepler'), findsOneWidget);
  });
}
