import 'package:flutter_test/flutter_test.dart';
import 'package:malatya_yurt/core/motas_live_service.dart';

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

  test('MotasRouteParser Next.js SSR HTML içindeki sefer saatlerini ve durakları doğru ayrıştırır', () {
    const sampleHtml = r'''
      <script>self.__next_f.push([1,"{\"duration_minutes\":19.43,\"departureStops\":[{\"id\":\"10158\",\"name\":\"10158- MAŞTİ OTOGAR\",\"latitude\":38.340547,\"longitude\":38.2572585}],\"schedules\":[{\"day\":\"Pazartesi\",\"departure\":[{\"time\":\"06:30\",\"note\":\"\"},{\"time\":\"07:00\",\"note\":\"\"}]},{\"day\":\"Cumartesi\",\"departure\":[{\"time\":\"08:00\",\"note\":\"\"}]},{\"day\":\"Pazar\",\"departure\":[{\"time\":\"09:15\",\"note\":\"\"}]}]}"])</script>
    ''';

    final parsed = MotasRouteParser.parseSchedulesFromHtml('80-masti-inonu-unv-trambus-hatti', sampleHtml);
    expect(parsed, isNotNull);
    expect(parsed!.weekday, ['06:30', '07:00']);
    expect(parsed.weekend, ['08:00', '09:15']);
    expect(parsed.durationMinutes, 19);
    expect(parsed.stops.length, 1);
    expect(parsed.stops.first.cleanName, 'MAŞTİ OTOGAR');
  });

  test('MotasRouteParser 17B ve Trambüs için yedek sefer saatleri sağlar', () {
    final bus17b = MotasRouteParser.fallbackScheduleForRouteName('17B Belediye Otobüsü');
    expect(bus17b, isNotNull);
    expect(bus17b!.weekday, isNotEmpty);
    expect(bus17b.weekend, isNotEmpty);
  });
}
