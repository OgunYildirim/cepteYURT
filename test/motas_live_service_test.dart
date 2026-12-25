import 'package:flutter_test/flutter_test.dart';
import 'package:malatya_yurt/core/motas_live_service.dart';
import 'package:malatya_yurt/features/modules/motas_live_gps_panel.dart';

void main() {
  test('MotasRouteParser hat adlarını resmi MOTAŞ slug değerlerine eşler', () {
    expect(
      MotasRouteParser.slugForRouteName('Trambüs (100. Yıl – MAŞTİ – Üniversite)'),
      '80-masti-inonu-unv-trambus-hatti',
    );
    expect(
      MotasRouteParser.slugForRouteName('17B Belediye Otobüsü (Fahri Kayahan – Kampüs)'),
      '17b-gungor-fahri-kayahan-hasanbey-inonu-unv',
    );
    expect(
      MotasRouteParser.slugForRouteName('Battalgazi Erkek Öğrenci Yurdu Hattı'),
      '251-maliye-hanimin-ciftligi-hasan-basri-battalgazi',
    );
    expect(MotasRouteParser.slugForRouteName('Kampüs İçi Ücretsiz Ring'), isNull);
  });

  test('MotasRouteParser Next.js SSR HTML içindeki sefer saatlerini ve gidiş-dönüş duraklarını doğru ayrıştırır', () {
    const sampleHtml = r'''
      <script>self.__next_f.push([1,"{\"duration_minutes\":19.43,\"departureStops\":[{\"id\":\"10158\",\"name\":\"10158- MAŞTİ OTOGAR\",\"latitude\":38.340547,\"longitude\":38.2572585}],\"arrivalStops\":[{\"id\":\"12214\",\"name\":\"12214- BESYO\",\"latitude\":38.3315673,\"longitude\":38.4458061},{\"id\":\"12216\",\"name\":\"12216- MAŞTİ OTOGAR SON DURAK\",\"latitude\":38.3407705,\"longitude\":38.256446}],\"schedules\":[{\"day\":\"Pazartesi\",\"departure\":[{\"time\":\"06:30\",\"note\":\"\"},{\"time\":\"07:00\",\"note\":\"\"}],\"arrival\":[{\"time\":\"06:45\",\"note\":\"\"}]},{\"day\":\"Cumartesi\",\"departure\":[{\"time\":\"08:00\",\"note\":\"\"}],\"arrival\":[{\"time\":\"08:30\",\"note\":\"\"}]},{\"day\":\"Pazar\",\"departure\":[{\"time\":\"09:15\",\"note\":\"\"}],\"arrival\":[{\"time\":\"09:45\",\"note\":\"\"}]}]}"])</script>
    ''';

    final parsed = MotasRouteParser.parseSchedulesFromHtml('80-masti-inonu-unv-trambus-hatti', sampleHtml);
    expect(parsed, isNotNull);
    expect(parsed!.weekday, ['06:30', '07:00']);
    expect(parsed.weekend, ['08:00', '09:15']);
    expect(parsed.returnWeekday, ['06:45']);
    expect(parsed.returnWeekend, ['08:30', '09:45']);
    expect(parsed.durationMinutes, 19);
    expect(parsed.stops.length, 1);
    expect(parsed.stops.first.cleanName, 'MAŞTİ OTOGAR');
    expect(parsed.returnStops.length, 2);
    expect(parsed.returnStops.first.cleanName, 'BESYO');
    expect(parsed.totalStopCount, 3);
  });

  test('MotasRouteParser 17B ve Trambüs için yedek sefer saatleri sağlar', () {
    final bus17b = MotasRouteParser.fallbackScheduleForRouteName('17B Belediye Otobüsü');
    expect(bus17b, isNotNull);
    expect(bus17b!.weekday, isNotEmpty);
    expect(bus17b.weekend, isNotEmpty);
  });

  test('buildMotasLiveUri seçili hat ve durak parametrelerini doğru kurar', () {
    expect(
      buildMotasLiveUri(routeCode: '80', stopId: '12214').toString(),
      'https://motas.com.tr/ulasim/otobusum-nerede?route=80&stop=12214',
    );
    expect(
      buildMotasLiveUri(stopId: '12214').toString(),
      'https://motas.com.tr/ulasim/otobusum-nerede?stop=12214',
    );
    expect(
      buildMotasLiveUri(routeCode: 'RİNG').toString(),
      'https://motas.com.tr/ulasim/otobusum-nerede',
    );
  });
}
