import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:malatya_yurt/core/duty_pharmacy_service.dart';
import 'package:malatya_yurt/core/gsb_wifi_service.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/monthly_menus.dart';
import 'package:malatya_yurt/data/providers.dart';
import 'package:malatya_yurt/features/admin/admin_content_tab.dart';
import 'package:malatya_yurt/features/auth/staff_login_screen.dart';
import 'package:malatya_yurt/features/modules.dart';
import 'package:malatya_yurt/features/modules/dorm_locations_screen.dart';
import 'package:malatya_yurt/features/modules/duty_pharmacies_screen.dart';
import 'package:malatya_yurt/features/modules/forum_screens.dart';
import 'package:malatya_yurt/features/modules/meals_screen.dart';
import 'package:malatya_yurt/features/modules/mezat_screens.dart';
import 'package:malatya_yurt/features/square/square_screen.dart';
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

  test('GsbWifiService SSID ve Malatya konum sınırlarını doğru doğrular', () {
    expect(GsbWifiService.isAllowedSsid('GSBWIFI'), isTrue);
    expect(GsbWifiService.isAllowedSsid('"GSB-WiFi-44"'), isTrue);
    expect(GsbWifiService.isAllowedSsid('kyk_wifi'), isTrue);
    expect(GsbWifiService.isAllowedSsid('Ev-Fiber-5G'), isFalse);
    expect(GsbWifiService.isAllowedSsid('NOTGSB'), isFalse);
    expect(GsbWifiService.isAllowedSsid(null), isFalse);

    // Malatya yurt koordinatları kabul edilmeli
    expect(GsbWifiService.isInMalatya(38.3325, 38.4361), isTrue); // Eşref Bitlis Kız
    expect(GsbWifiService.isInMalatya(38.3340, 38.4320), isTrue); // İlhan Akıncı Erkek
    expect(GsbWifiService.isInMalatya(38.3385, 38.4395), isTrue); // Battalgazi Erkek
    // Malatya dışı şehirler reddedilmeli
    expect(GsbWifiService.isInMalatya(41.0082, 28.9784), isFalse); // İstanbul
    expect(GsbWifiService.isInMalatya(39.9334, 32.8597), isFalse); // Ankara
    expect(GsbWifiService.isInMalatya(38.6748, 39.2225), isFalse); // Elazığ
    expect(GsbWifiService.isInMalatya(null, null), isFalse);
  });

  testWidgets('Ekranda hiçbir Demo etiketi yok; İlk Kayıt GSB Wi-Fi yokken kilitli, Giriş Yap ve personel girişi çalışır', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Ayrı Öğrenci giriş/kayıt ekranı — sıfır Demo etiketi ve Personel butonu gizli
    expect(find.text('cepteYURT'), findsOneWidget);
    expect(find.text('Öğrenci Kaydı ve Girişi'), findsOneWidget);
    expect(find.text('Personel / Yönetici Girişi'), findsNothing);
    _expectNoDemoLabels();

    // 2. İlk Kayıt: GSB Wi-Fi doğrulanmadan buton kilitli olmalı
    await tester.tap(find.text('İlk Kayıt'));
    await tester.pumpAndSettle();
    expect(find.text('GSB Wi-Fi ve Malatya Konumu Gerekli'), findsOneWidget);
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
    final profileScroll = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(find.text('Çıkış Yap'), 200, scrollable: profileScroll);
    await tester.drag(profileScroll, const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Çıkış Yap'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Çıkış Yap'));
    await tester.pumpAndSettle();

    // 4. Personel girişi ekranı (LoginScreen üzerinde buton yok; rota ile açılır)
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute(builder: (_) => const StaffLoginScreen()),
        );
    await tester.pumpAndSettle();
    expect(find.text('cepteYURT Yönetim'), findsOneWidget);
    expect(find.text('GSB Wi-Fi ve Malatya Konumu Gerekli'), findsNothing);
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
    tester.state<NavigatorState>(find.byType(Navigator).first).push(
          MaterialPageRoute(builder: (_) => const StaffLoginScreen()),
        );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'yonetici');
    await tester.enterText(find.byType(TextField).at(1), 'admin123');
    await tester.tap(find.widgetWithText(FilledButton, 'Kurumsal Giriş Yap'));
    await tester.pumpAndSettle();

    expect(find.text('Genel Bakış & İstatistik'), findsOneWidget);
    expect(find.text('Genel Bakış'), findsOneWidget);
    expect(find.text('Yurtlar'), findsOneWidget);
    expect(find.text('İçerik'), findsOneWidget);
    expect(find.text('Kullanıcılar'), findsOneWidget);
    expect(find.text('Talepler'), findsOneWidget);
    _expectNoDemoLabels();

    await tester.tap(find.text('Yurtlar'));
    await tester.pumpAndSettle();
    const expectedDorms = [
      'Eşref Bitlis Kız Öğrenci Yurdu',
      'Malatya Kız Öğrenci Yurdu',
      'Gözde Kız Öğrenci Yurdu',
      'İlhan Akıncı Kız Öğrenci Yurdu',
      'Beydağı A Blok Erkek Öğrenci Yurdu',
      'Beydağı B Blok Erkek Öğrenci Yurdu',
      'Battalgazi Erkek Öğrenci Yurdu',
    ];
    for (final name in expectedDorms) {
      await tester.scrollUntilVisible(find.text(name), 150, scrollable: find.byType(Scrollable).last);
      expect(find.text(name), findsOneWidget);
    }
  });

  testWidgets('GSB Wi-Fi ve Malatya konumu bağlıyken İlk Kayıt .edu.tr olmadan (@gmail.com) + şifre + OTP ile tamamlanır', (WidgetTester tester) async {
    const wifiChannel = MethodChannel('tr.gov.cepteyurt/wifi');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      wifiChannel,
      (call) async => switch (call.method) {
        'saveGsbPortalCreds' => true,
        'connectGsbPortalSilent' => {
            'connected': true,
            'status': 'connected',
            'dormName': 'İLHAN AKINCI ERKEK ÖĞRENCİ YURDU',
            'message': 'GSB Wi-Fi bağlantısı sağlandı.',
          },
        _ => null,
      },
    );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(wifiChannel, null);
    });

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          gsbWifiStatusProvider.overrideWith(
            (ref) async => const GsbWifiStatus(
              connected: true,
              isWifi: true,
              isGsbWifi: true,
              inMalatya: true,
              lat: 38.3340,
              lng: 38.4320,
              ssid: 'GSBWIFI',
              portalLastActionsDorm: 'İLHAN AKINCI ERKEK ÖĞRENCİ YURDU',
              message: 'GSB Wi-Fi (GSBWIFI) ve Malatya konumu doğrulandı.',
            ),
          ),
        ],
        child: const CepteYurtApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('İlk Kayıt'));
    await tester.pumpAndSettle();
    expect(find.text('GSB Wi-Fi ve Malatya Doğrulandı'), findsOneWidget);
    expect(find.text('Kaldığın yurdu seç'), findsOneWidget);
    expect(find.textContaining('T.C. Kimlik Numarası'), findsNothing);
    expect(find.textContaining('T.C. ve GSB şifreniz'), findsNothing);
    _expectNoDemoLabels();

    final dormField = find.text('Kaldığın yurdu seç');
    await tester.ensureVisible(dormField);
    await tester.tap(dormField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beydağı A Blok Erkek Öğrenci Yurdu').last);
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    // Konum + GSB Wi-Fi doğrulandığı için doğrudan hesap alanları doldurulup kayıt olunabilir
    await tester.ensureVisible(fields.at(0));
    await tester.enterText(fields.at(0), 'Yeni Öğrenci');
    await tester.ensureVisible(fields.at(1));
    await tester.enterText(fields.at(1), 'yeni.ogrenci@gmail.com');
    await tester.ensureVisible(fields.at(2));
    await tester.enterText(fields.at(2), '123456');
    await tester.ensureVisible(fields.at(3));
    await tester.enterText(fields.at(3), '123456');
    final registerBtn = find.widgetWithText(FilledButton, 'Kayıt Ol ve Kod Gönder');
    ScaffoldMessenger.of(tester.element(registerBtn)).clearSnackBars();
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(registerBtn);
    await tester.pumpAndSettle();
    await tester.tap(registerBtn);
    await tester.pumpAndSettle();

    expect(find.text('6 haneli doğrulama kodu'), findsOneWidget);
    _expectNoDemoLabels();

    await tester.enterText(find.byType(TextField).last, '654321');
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Kodu Doğrula ve Hesabı Aç'));
    await tester.tap(find.widgetWithText(FilledButton, 'Kodu Doğrula ve Hesabı Aç'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.textContaining('Hoş geldin, Yeni'), findsOneWidget);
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
        .byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down)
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
    await tester.drag(verticalScroll, const Offset(0, 600));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Akşam Yemeği'));
    await tester.pumpAndSettle();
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

  test('ForumTopic süre sınırı en fazla 3 gündür ve süresi dolanları gizler', () {
    final now = DateTime(2026, 12, 16, 12, 0);
    final active = ForumTopic(
      id: 't1',
      userId: 'u1',
      category: 'Genel',
      title: 'Test',
      body: 'Test içerik',
      replyCount: 0,
      createdAt: now,
      expiresAt: now.add(const Duration(days: 2, hours: 5)),
    );
    final expired = ForumTopic(
      id: 't2',
      userId: 'u1',
      category: 'Genel',
      title: 'Eski',
      body: 'Eski içerik',
      replyCount: 0,
      createdAt: now.subtract(const Duration(days: 4)),
      expiresAt: now.subtract(const Duration(days: 1)),
    );
    expect(active.isExpired(now), isFalse);
    expect(active.remainingLabel(now), '2 gün 5 sa kaldı');
    expect(expired.isExpired(now), isTrue);
    expect(expired.remainingLabel(now), 'Süresi doldu');
  });

  testWidgets('Toplu Forum memura kapalıdır; doğrulama kısıtı olmadan form/anonim form ve kalıcı anonim yorum çalışır', (WidgetTester tester) async {
    // 1. Yurt Memuru erişimi engelli
    DemoBackend.instance.currentRole = UserRole.staff;
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('staff-forum'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.staffProfile),
        ],
        child: const MaterialApp(home: ForumScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bu topluluk forumu yalnızca öğrencilere açıktır.'), findsOneWidget);
    expect(find.textContaining('Final haftasında kampüste'), findsNothing);

    // 2. Doğrulanmamış / yurt bilgisi boş öğrenci de erişip form açabilir ve yorum yapabilir
    final unverifiedStudent = Profile(
      id: DemoBackend.instance.studentProfile.id,
      email: 'yeni@gmail.com',
      role: UserRole.student,
      fullName: 'Yeni Öğrenci',
      isVerified: false,
      dormitoryId: null,
    );
    DemoBackend.instance.currentRole = UserRole.student;
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('student-forum'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(unverifiedStudent),
        ],
        child: const MaterialApp(home: ForumScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Final haftasında kampüste'), findsOneWidget);
    expect(find.text('Filtre'), findsOneWidget);
    _expectNoDemoLabels();

    await tester.tap(find.text('Yeni Form Aç'));
    await tester.pumpAndSettle();
    expect(find.textContaining('doğrulanmış öğrencilere'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), 'Deneme Tavsiye Başlığı');
    await tester.enterText(find.byType(TextField).at(1), 'Kampüste uygun fotokopici öneriniz var mı?');
    final anonSwitch = find.text('Anonim Olarak Yayınla');
    await tester.scrollUntilVisible(anonSwitch, 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(anonSwitch);
    await tester.pumpAndSettle();
    final publishBtn = find.text('Formu Yayınla');
    await tester.scrollUntilVisible(publishBtn, 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(publishBtn);
    await tester.pumpAndSettle();
    expect(find.text('Deneme Tavsiye Başlığı'), findsOneWidget);
    expect(find.textContaining('Anonim Öğrenci'), findsOneWidget);

    await tester.tap(find.text('Deneme Tavsiye Başlığı'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Kalıcı anonim yorum butonunu aç: art arda gönderilen yorumlar anonim gider
    await tester.tap(find.text('Anonim gönder'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Çarşıdaki ozalit çok uygun.');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text('Çarşıdaki ozalit çok uygun.'), findsOneWidget);
    expect(find.text('Anonim Öğrenci (Sen)'), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Anonim seçimi kaldırınca cevap açık kimlikle gider
    await tester.tap(find.text('Anonim gönder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cevapla').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Teşekkürler, yarın bakacağım!');
    await tester.tap(find.byIcon(Icons.send));
    await tester.pumpAndSettle();
    expect(find.text('Teşekkürler, yarın bakacağım!'), findsOneWidget);

    // Formu sil
    await tester.tap(find.byTooltip('Formu sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Deneme Tavsiye Başlığı'), findsNothing);
  });

  testWidgets('Toplu Forumda Tüm Yurtlar ile Sadece Benim Yurdum kesin olarak ayrılır', (WidgetTester tester) async {
    DemoBackend.instance.currentRole = UserRole.student;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.studentProfile),
        ],
        child: const MaterialApp(home: ForumScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Yeni Form Aç'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Sadece Yurt İçi Duyuru');
    await tester.enterText(find.byType(TextField).at(1), 'Etüt odası bugün açık mı?');
    final formScroll = find.descendant(of: find.byType(ForumFormScreen), matching: find.byType(Scrollable)).first;
    final myDormOption = find.descendant(
      of: find.byType(SegmentedButton<bool>),
      matching: find.textContaining('Sadece '),
    );
    await tester.scrollUntilVisible(myDormOption, 200, scrollable: formScroll);
    await tester.ensureVisible(myDormOption);
    await tester.pumpAndSettle();
    await tester.tap(myDormOption);
    await tester.pumpAndSettle();

    final publishBtn = find.text('Formu Yayınla');
    await tester.scrollUntilVisible(publishBtn, 200, scrollable: formScroll);
    await tester.ensureVisible(publishBtn);
    await tester.pumpAndSettle();
    await tester.tap(publishBtn);
    await tester.pumpAndSettle();

    // Sadece kendi yurdu sekmesinde görünür, Tüm Yurtlar içinde görünmez
    expect(find.text('Sadece Yurt İçi Duyuru'), findsOneWidget);
    await tester.tap(find.text('Filtre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tüm Yurtlar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uygula'));
    await tester.pumpAndSettle();
    expect(find.text('Sadece Yurt İçi Duyuru'), findsNothing);
  });

  test('isValidTrPhone geçerli Türkiye cep numaralarını kabul eder, geçersizleri reddeder', () {
    expect(isValidTrPhone('0532 123 45 67'), isTrue);
    expect(isValidTrPhone('5321234567'), isTrue);
    expect(isValidTrPhone('+90 555 444 33 22'), isTrue);
    expect(isValidTrPhone('12345'), isFalse);
    expect(isValidTrPhone('0212 123 45 67'), isFalse);
    expect(isValidTrPhone(''), isFalse);
  });

  testWidgets('Mezat memura kapalıdır; telefon olmadan ilan açılır ve mesajlaşma başlatılır', (WidgetTester tester) async {
    // 1. Memur erişemez
    DemoBackend.instance.currentRole = UserRole.staff;
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('staff-mezat'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.staffProfile),
        ],
        child: const MaterialApp(home: MezatScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mezat alanı yalnızca öğrencilere açıktır.'), findsOneWidget);
    expect(find.textContaining('Az Kullanılmış Kettle'), findsNothing);

    // 2. Öğrenci: ilanları görür ama başka öğrencinin telefonunu görmez; mesajlaşma açılır
    DemoBackend.instance.currentRole = UserRole.student;
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('student-mezat'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.studentProfile),
        ],
        child: const MaterialApp(home: MezatScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Az Kullanılmış Kettle'), findsOneWidget);
    expect(find.textContaining('0532 000 00 11'), findsNothing);
    _expectNoDemoLabels();

    await tester.tap(find.textContaining('Az Kullanılmış Kettle'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0532 000 00 11'), findsNothing);
    expect(find.text('Satıcıya Mesaj Gönder'), findsOneWidget);
    await tester.tap(find.text('Satıcıya Mesaj Gönder'));
    await tester.pumpAndSettle();
    expect(find.text('Mezat'), findsOneWidget);
    expect(find.textContaining('Az Kullanılmış Kettle'), findsWidgets);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    // 3. Yeni Kiralık ilan telefon gerekmeden açılır
    await tester.tap(find.text('İlan Ver'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kiralık'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'Kiralık Ütü');
    await tester.enterText(find.byType(TextField).at(1), 'Hafta sonu kullanımına uygun buharlı ütü.');
    await tester.enterText(find.byType(TextField).at(2), '75');
    final formScroll = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;
    await tester.scrollUntilVisible(find.text('Mezat İlanını Yayınla'), 200, scrollable: formScroll);
    await tester.tap(find.text('Mezat İlanını Yayınla'));
    await tester.pumpAndSettle();
    expect(find.text('Kiralık Ütü'), findsOneWidget);

    // Kendi ilan detayında telefon numarası kartı görünmez ve ilan silinebilir
    await tester.tap(find.text('Kiralık Ütü'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('Kayıtlı telefonun'), findsNothing);
    await tester.tap(find.byTooltip('İlanı sil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sil'));
    await tester.pumpAndSettle();
    expect(find.text('Kiralık Ütü'), findsNothing);
  });

  test('Malatya Eczacı Odası ve yedek kaynak HTML ayrıştırıcıları canlı şemayı doğru okur', () {
    const chamberSample = '''
      <h1 id="title" class="pagetitle main-color">MERKEZ NÖBETÇİ ECZANELER</h1>
      <div class="row nobetciecz "><div class="col-md-10">
      <h4 class="red border"><strong>ÖRNEK ECZANESİ</strong></h4>
      <p><i class="fa fa-home main-color"></i> Kışla Cad. No: 12 Battalgazi Malatya<br>
      <a href="tel:04223210000">04223210000</a><br>
      <span class="red"><strong><i class="fa fa-clock-o"></i> 24 SAAT AÇIK!</strong></span></p>
      </div></div>
      <h1 class="pagetitle main-color">ESKİ MALATYA NÖBETÇİ ECZANELER</h1>
      <div class="row nobetciecz "><div class="col-md-10">
      <h4><strong>KALE ECZANESİ</strong></h4>
      <p><i class="fa fa-home main-color"></i> Alacakapı Mah. Battalgazi<br>
      <a href="tel:05060000000">05060000000</a><br>
      <i class="fa fa-clock-o"></i> 24 SAAT AÇIK!</p>
      </div></div>
    ''';
    final parsed = parseMalatyaChamberHtml(chamberSample);
    expect(parsed.length, 2);
    expect(parsed[0].name, 'ÖRNEK ECZANESİ');
    expect(parsed[0].district, 'Battalgazi');
    expect(parsed[0].displayPhone, '0422 321 00 00');
    expect(parsed[0].mapsUri.toString(), contains('google.com/maps/search'));
    expect(parsed[1].name, 'KALE ECZANESİ');
    expect(parsed[1].hoursNote, '24 SAAT AÇIK!');

    const fallbackSample = '''
      <li class="media"><div class="media-body">
        <h3><a href="yesilyurt-test.html">Test Eczanesi <span class="label label-info">Yeşilyurt</span></a></h3>
        <span class="list-pharmacy-address">Fahri Kayahan Blv.</span>
        <a href="tel:+904225550000">0422 555 00 00</a>
        <span class="date">24 SAAT AÇIK!</span>
      </div></li>
    ''';
    final fb = parseEczaneleriOrgHtml(fallbackSample);
    expect(fb.length, 1);
    expect(fb.first.name, 'Test Eczanesi');
    expect(fb.first.district, 'Yeşilyurt');
  });

  testWidgets('DutyPharmaciesScreen canlı sonuçları, arama/filtreyi ve aksiyonları gösterir', (WidgetTester tester) async {
    final mockResult = DutyPharmacyResult(
      items: const [
        DutyPharmacy(
          name: 'MERKEZ ECZANESİ',
          district: 'Battalgazi',
          address: 'Kışla Cad. No: 10 Battalgazi',
          phone: '04223211360',
          hoursNote: '24 SAAT AÇIK!',
        ),
        DutyPharmacy(
          name: 'KAYAHAN ECZANESİ',
          district: 'Yeşilyurt',
          address: 'Fahri Kayahan Blv. Yeşilyurt',
          phone: '04223256282',
          hoursNote: '24 SAAT AÇIK!',
        ),
      ],
      sourceName: 'Malatya Eczacı Odası (Resmi)',
      sourceUrl: officialMalatyaPharmacyUrl,
      fetchedAt: DateTime(2026, 12, 16, 15, 10),
    );

    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [dutyPharmaciesProvider.overrideWith((ref) async => mockResult)],
        child: const MaterialApp(home: DutyPharmaciesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Malatya Nöbetçi Eczane'), findsOneWidget);
    expect(find.text('MERKEZ ECZANESİ'), findsOneWidget);
    expect(find.text('KAYAHAN ECZANESİ'), findsOneWidget);
    expect(find.text('Ara'), findsWidgets);
    expect(find.text('Konum / Yol Tarifi'), findsWidgets);

    await tester.tap(find.text('Yeşilyurt').first);
    await tester.pumpAndSettle();
    expect(find.text('KAYAHAN ECZANESİ'), findsOneWidget);
    expect(find.text('MERKEZ ECZANESİ'), findsNothing);
    _expectNoDemoLabels();
  });

  test('Aralık 2026 yemek menüsü 31 gün × 2 öğün olarak 7 yurda yüklenir', () {
    expect(december2026Menu.length, 31);
    expect(december2026Menu.first.date, DateTime(2026, 12, 1));
    expect(december2026Menu.first.breakfast, contains('Kaşarlı Omlet'));
    expect(december2026Menu.first.dinner, contains('Köri Soslu Makarna'));
    expect(december2026Menu[15].date, DateTime(2026, 12, 16));
    expect(december2026Menu[15].breakfast, contains('Simit'));
    expect(december2026Menu[15].dinner, contains('Sebzeli Tavuk / Tavuk Tantuni / Karışık Kızartma'));
    expect(december2026Menu.last.date, DateTime(2026, 12, 31));
    expect(december2026Menu.last.dinner, contains('Ayran veya Meyve Suyu'));
    expect(DemoBackend.instance.meals.length, DemoBackend.instance.dorms.length * 31 * 2);
  });

  testWidgets('Admin Bildirim & Zamanlayıcı Merkezinde gönderilen bildirimler listelenir ve şablona alınır', (WidgetTester tester) async {
    DemoBackend.instance.currentRole = UserRole.admin;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.adminProfile),
        ],
        child: const MaterialApp(home: Scaffold(body: AdminContentTab())),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bildirim & Zamanlayıcı'));
    await tester.pumpAndSettle();

    expect(find.text('Bildirim & Zamanlayıcı Merkezi'), findsWidgets);
    expect(find.text('Gönderilen Bildirimler'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Bildirim Başlığı'), 'Deneme Anlık Duyuru');
    await tester.enterText(find.widgetWithText(TextField, 'Mesaj İçeriği'), 'Öğrencilere test mesajı gönderiliyor.');
    await tester.ensureVisible(find.text('Bildirimi Gönder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bildirimi Gönder'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Deneme Anlık Duyuru').last);
    await tester.pumpAndSettle();
    expect(find.text('Deneme Anlık Duyuru'), findsOneWidget);
    expect(find.textContaining('Hedef: Tüm Yurtlar'), findsOneWidget);
    expect(find.text('Şablona Al'), findsWidgets);

    await tester.ensureVisible(find.text('Şablona Al').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Şablona Al').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(TextField, 'Bildirim Başlığı'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Deneme Anlık Duyuru'), findsOneWidget);
  });

  testWidgets('Modül adları, Yemek Menüsü düzenlenebilir puanlama, Yurt Konum sıralama ve Meydan sekmeleri doğrudur', (WidgetTester tester) async {
    expect(moduleById('transport')?.title, 'Ulaşım Saatleri');
    expect(moduleById('meals')?.title, 'Yemek Menüsü');
    expect(moduleById('second_hand'), isNull);

    DemoBackend.instance.currentRole = UserRole.student;

    // 1. Yemek Menüsü: Talep-İstek yok ve puanlama sonradan değiştirilebilir
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('meals-editable-rating'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.studentProfile),
          mealClockProvider.overrideWithValue(() => DateTime(2026, 12, 16, 12, 0)),
        ],
        child: const MaterialApp(home: MealsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Talep – İstek'), findsNothing);
    expect(find.text('Yemek Menüsü'), findsOneWidget);

    final star3 = find.byIcon(Icons.star_outline_rounded).at(2);
    await tester.ensureVisible(star3);
    await tester.pumpAndSettle();
    await tester.tap(star3);
    await tester.pumpAndSettle();
    expect(find.textContaining('Bu öğüne 3 yıldız verdin'), findsOneWidget);

    final star5 = find.byIcon(Icons.star_outline_rounded).last;
    await tester.tap(star5);
    await tester.pumpAndSettle();
    expect(find.textContaining('Bu öğüne 5 yıldız verdin'), findsOneWidget);

    // 2. Yurt Konum & Adresler: sürükle-sırala ve En yakın durak kaldırılmış
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('dorm-locations'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.studentProfile),
        ],
        child: const MaterialApp(home: DormLocationsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ReorderableListView), findsOneWidget);
    expect(find.textContaining('basılı tutup sürükleyerek'), findsOneWidget);
    expect(find.text('En yakın otobüs / trambüs durağı'), findsNothing);

    // 3. Öğrenci Meydanı: Yetenek kaldırılmış; Toplu Forum -> Mezat -> Mekan sıralı, koyu mod okunaklı
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('square-no-second-hand'),
        retry: (_, _) => null,
        overrides: [
          demoModeProvider.overrideWith(() => _FixedBoolNotifier(true)),
          meProvider.overrideWithValue(DemoBackend.instance.studentProfile),
        ],
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: const SquareScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Toplu Forum'), findsOneWidget);
    expect(find.text('Mezat'), findsOneWidget);
    expect(find.text('Mekan'), findsOneWidget);
    expect(find.text('İkinci El'), findsNothing);
    expect(find.text('Yetenek & Mekan'), findsNothing);
    expect(find.text('Yurt İçi Yetenek & Destek'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Toplu Forum')).dx < tester.getTopLeft(find.text('Mezat')).dx,
      true,
    );
    expect(
      tester.getTopLeft(find.text('Mezat')).dx < tester.getTopLeft(find.text('Mekan')).dx,
      true,
    );
  });
}

class _FixedBoolNotifier extends DemoModeNotifier {
  _FixedBoolNotifier(this._val);
  final bool _val;
  @override
  bool build() => _val;
}
