import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malatya_yurt/core/gsb_dorm_analyzer.dart';
import 'package:malatya_yurt/core/gsb_portal_dorm_parser.dart';
import 'package:malatya_yurt/core/gsb_wifi_service.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/providers.dart';
import 'package:malatya_yurt/features/auth/profile_setup_screen.dart';
import 'package:malatya_yurt/models/models.dart';

void main() {
  final dorms = DemoBackend.instance.dorms;

  group('GsbPortalDormParser', () {
    test('yanlışlıkla Şifre Değiştirme yerine Son Hareketler Listesi butonunu seçer', () {
      const html = '''
        <form id="servisUpdateForm">
          <input type="hidden" name="javax.faces.ViewState" value="vs-123:0" />
          <button id="servisUpdateForm:j_idt124"><span>Change Password</span></button>
          <button id="servisUpdateForm:j_idt125"><span>Son Hareketler Listesi</span></button>
          <button id="servisUpdateForm:j_idt127"><span>Oturumu Sonlandır</span></button>
        </form>
      ''';
      expect(GsbPortalDormParser.extractViewState(html), 'vs-123:0');
      expect(GsbPortalDormParser.findLastActionsButtonId(html), 'servisUpdateForm:j_idt125');
    });

    test('PrimeFaces AJAX yanıtındaki Son Hareketler tablosundan Yurt Adı değerini okur', () {
      const xml = '''
        <partial-response><changes><update id="main"><![CDATA[
          <table>
            <thead><tr>
              <th><span class="ui-column-title">Giriş Saati</span></th>
              <th><span class="ui-column-title">Yurt Adı</span></th>
              <th><span class="ui-column-title">İndirme(MB)</span></th>
            </tr></thead>
            <tbody>
              <tr><td>16.12.2026 09:53:00</td><td>BEYDAĞI ÖĞRENCİ YURDU</td><td>0</td></tr>
            </tbody>
          </table>
        ]]></update></changes></partial-response>
      ''';
      expect(GsbPortalDormParser.parseLastActionsDormName(xml), 'BEYDAĞI ÖĞRENCİ YURDU');
    });
  });

  group('GsbDormAnalyzer', () {
    test('Son Hareketler Listesi tekil yurtta yüksek güven, Beydağı genel adında blok çipleri verir', () {
      final exact = GsbDormAnalyzer.analyze(
        dorms: dorms,
        portalLastActionsDorm: 'İLHAN AKINCI ERKEK ÖĞRENCİ YURDU',
      );
      expect(exact.source, DormDetectionSource.portalLastActions);
      expect(exact.confidence, DormDetectionConfidence.high);
      expect(exact.dormitoryId, 'dorm-4');

      final beydagiNoGps = GsbDormAnalyzer.analyze(
        dorms: dorms,
        portalLastActionsDorm: 'BEYDAĞI ÖĞRENCİ YURDU',
      );
      expect(beydagiNoGps.source, DormDetectionSource.portalLastActions);
      expect(beydagiNoGps.detectedCampusName, 'BEYDAĞI ÖĞRENCİ YURDU');
      expect(beydagiNoGps.dormitoryId, isNull);
      expect(beydagiNoGps.candidates.map((c) => c.dorm.id).toSet(), {'dorm-5', 'dorm-6'});

      final beydagiWithGps = GsbDormAnalyzer.analyze(
        dorms: dorms,
        portalLastActionsDorm: 'BEYDAĞI ÖĞRENCİ YURDU',
        lat: 38.3494,
        lng: 38.3665,
      );
      expect(beydagiWithGps.dormitoryId, 'dorm-5');
      expect(beydagiWithGps.confidence, DormDetectionConfidence.low);
      expect(beydagiWithGps.candidates.length, 2);
    });
    test('Türkçe normalizasyonu ve belirsiz ifade koruması doğru çalışır', () {
      expect(GsbDormAnalyzer.normalizeTr('Eşref Bitlis Kız Öğrenci Yurdu'), 'esref bitlis kiz ogrenci yurdu');
      expect(GsbDormAnalyzer.matchDormByText('İlhan Akıncı Yurdu', dorms)?.id, 'dorm-4');
      expect(GsbDormAnalyzer.matchDormByText('Beydağı A Blok', dorms)?.id, 'dorm-5');
      expect(GsbDormAnalyzer.matchDormByText('Beydağı B Blok', dorms)?.id, 'dorm-6');
      // Sadece "Beydağı" veya ilçe adı "Battalgazi" tek bir yurdu zorla seçmemeli.
      expect(GsbDormAnalyzer.matchDormByText('Beydağı Öğrenci Yurdu', dorms), isNull);
      expect(GsbDormAnalyzer.matchDormByText('Battalgazi / Malatya', dorms), isNull);
    });

    test('portal metni varsa en yüksek öncelikle eşleşir', () {
      final res = GsbDormAnalyzer.analyze(
        dorms: dorms,
        portalText: 'Location : Malatya Gözde Kız Öğrenci Yurdu',
        ssid: 'GSBWIFI',
        lat: 38.3340,
        lng: 38.4320,
      );
      expect(res.detected, isTrue);
      expect(res.source, DormDetectionSource.portal);
      expect(res.confidence, DormDetectionConfidence.high);
      expect(res.dormitoryId, 'dorm-3');
    });

    test('BSSID yer tutucusunu reddeder, eşlenmiş BSSID ve CIDR alt ağını yakalar', () {
      expect(GsbDormAnalyzer.normalizeBssid('02:00:00:00:00:00'), isNull);
      expect(GsbDormAnalyzer.normalizeBssid('4C-FA-CA-E0-EB-B0'), '4c:fa:ca:e0:eb:b0');
      expect(GsbDormAnalyzer.isIpInCidr('10.52.212.1', '10.52.212.0/22'), isTrue);
      expect(GsbDormAnalyzer.isIpInCidr('10.52.216.1', '10.52.212.0/22'), isFalse);

      final fromBssid = GsbDormAnalyzer.analyze(
        dorms: dorms,
        ssid: 'GSBWIFI',
        bssid: '4C-FA-CA-E0-EB-B0',
        knownBssids: const {'4c:fa:ca:e0:eb:b0': 'dorm-4'},
      );
      expect(fromBssid.source, DormDetectionSource.bssid);
      expect(fromBssid.dormitoryId, 'dorm-4');

      final fromSubnet = GsbDormAnalyzer.analyze(
        dorms: dorms,
        ssid: 'GSBWIFI',
        gatewayIp: '10.52.212.1',
        localIp: '10.52.212.21',
        knownSubnets: const {'10.52.212.0/22': 'dorm-7'},
      );
      expect(fromSubnet.source, DormDetectionSource.subnet);
      expect(fromSubnet.dormitoryId, 'dorm-7');
    });

    test('canlı GSBWIFI verisinde (portal Location boş, eşleme tablosu boş) uydurma yurt seçmez', () {
      final res = GsbDormAnalyzer.analyze(
        dorms: dorms,
        portalText: '',
        ssid: 'GSBWIFI',
        bssid: '4c:fa:ca:e0:eb:b0',
        gatewayIp: '10.52.212.1',
        localIp: '10.52.212.21',
      );
      expect(res.detected, isFalse);
      expect(res.source, DormDetectionSource.none);
      expect(res.confidence, DormDetectionConfidence.none);
    });

    test('GPS yakınlığı ayrık yurtta orta güven, Beydağı A/B Blokta onaylı aday listesi verir', () {
      final clear = GsbDormAnalyzer.analyze(
        dorms: dorms,
        ssid: 'GSBWIFI',
        lat: 38.3295,
        lng: 38.4502,
      );
      expect(clear.source, DormDetectionSource.gps);
      expect(clear.confidence, DormDetectionConfidence.medium);
      expect(clear.dormitoryId, 'dorm-4');

      final ambiguous = GsbDormAnalyzer.analyze(
        dorms: dorms,
        ssid: 'GSBWIFI',
        lat: 38.34945,
        lng: 38.3670,
      );
      expect(ambiguous.source, DormDetectionSource.gps);
      expect(ambiguous.confidence, DormDetectionConfidence.low);
      expect(ambiguous.candidates.length, greaterThanOrEqualTo(2));
      final ids = ambiguous.candidates.map((c) => c.dorm.id).toSet();
      expect(ids, containsAll(['dorm-5', 'dorm-6']));
    });
  });

  Profile blankStudent() => Profile(
        id: 'stu-new',
        email: 'yeni@example.com',
        role: UserRole.student,
      );

  testWidgets('ProfileSetupScreen GSB portalından gelen yurdu otomatik seçer', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dormsProvider.overrideWith((ref) async => dorms),
          profileProvider.overrideWith((ref) async => blankStudent()),
          blocksProvider.overrideWith((ref, dormId) async => DemoBackend.instance.blocksByDorm[dormId] ?? []),
          gsbWifiStatusProvider.overrideWith(
            (ref) async => const GsbWifiStatus(
              connected: true,
              isWifi: true,
              isGsbWifi: true,
              inMalatya: true,
              ssid: 'GSBWIFI',
              portalDormName: 'esref bitlis',
              message: 'ok',
            ),
          ),
        ],
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GSB Wi-Fi Yurt Analizi'), findsOneWidget);
    expect(find.text('GSB Wi-Fi Portalı'), findsOneWidget);
    expect(find.text('Yüksek Güven'), findsOneWidget);
    expect(find.text('Kaldığın yurt (değiştirilemez)'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(find.textContaining('Eşref Bitlis Kız Öğrenci Yurdu'), findsWidgets);
  });

  testWidgets('ProfileSetupScreen Son Hareketler BEYDAĞI ÖĞRENCİ YURDU bilgisinde blok çiplerini gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dormsProvider.overrideWith((ref) async => dorms),
          profileProvider.overrideWith((ref) async => blankStudent()),
          blocksProvider.overrideWith((ref, dormId) async => DemoBackend.instance.blocksByDorm[dormId] ?? []),
          gsbWifiStatusProvider.overrideWith(
            (ref) async => const GsbWifiStatus(
              connected: true,
              isWifi: true,
              isGsbWifi: true,
              inMalatya: true,
              ssid: 'GSBWIFI',
              portalLastActionsDorm: 'BEYDAĞI ÖĞRENCİ YURDU',
              message: 'ok',
            ),
          ),
        ],
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GSB Portalı • Son Hareketler'), findsOneWidget);
    expect(find.text('BEYDAĞI ÖĞRENCİ YURDU'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Beydağı A Blok Erkek Öğrenci Yurdu'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Beydağı B Blok Erkek Öğrenci Yurdu'), findsOneWidget);
  });

  testWidgets('ProfileSetupScreen Beydağı A/B Blok yakınlığında seçim çipleri gösterir', (WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dormsProvider.overrideWith((ref) async => dorms),
          profileProvider.overrideWith((ref) async => blankStudent()),
          blocksProvider.overrideWith((ref, dormId) async => DemoBackend.instance.blocksByDorm[dormId] ?? []),
          gsbWifiStatusProvider.overrideWith(
            (ref) async => const GsbWifiStatus(
              connected: true,
              isWifi: true,
              isGsbWifi: true,
              inMalatya: true,
              ssid: 'GSBWIFI',
              lat: 38.34945,
              lng: 38.3670,
              message: 'ok',
            ),
          ),
        ],
        child: const MaterialApp(home: ProfileSetupScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Konum Yakınlığı (GPS)'), findsOneWidget);
    expect(find.text('Doğrulama Önerilir'), findsOneWidget);
    expect(find.byType(ChoiceChip), findsAtLeastNWidgets(2));
  });
}
