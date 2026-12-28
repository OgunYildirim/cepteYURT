import 'package:flutter_test/flutter_test.dart';
import 'package:malatya_yurt/core/motas_live_service.dart';
import 'package:malatya_yurt/features/modules/motas_live_gps_panel.dart';
import 'package:malatya_yurt/features/modules/transport_screen.dart';

void main() {
  test('Ulaşım hatları kalan dakikaya göre (Şimdi -> 2 dk -> 5 dk) sıralanır ve Bitti en alta düşer', () {
    final now = DateTime(2026, 12, 28, 17, 30);

    MotasLiveSchedule makeSchedule(String slug, List<String> times) => MotasLiveSchedule(
          slug: slug,
          durationMinutes: 10,
          stops: const [MotasStop(id: '1', name: 'Durak 1', lat: 38.34, lng: 38.36)],
          weekday: times,
          weekend: times,
        );

    final endedLine = (code: '99', sched: makeSchedule('hat-99', ['10:00']));
    final fiveMinLine = (code: '17B', sched: makeSchedule('hat-17b', ['17:35']));
    final twoMinLine = (code: '80', sched: makeSchedule('hat-80', ['17:32']));
    final nowLine = (code: '2A', sched: makeSchedule('hat-2a', ['18:00']));

    final liveArrivals = [
      MotasArrival(routeCode: '2A', destination: 'Merkez', minutesText: '0', plateNumber: '44***01'),
      MotasArrival(routeCode: '80', destination: 'Üniversite', minutesText: '2 dk', plateNumber: '44***02'),
      MotasArrival(routeCode: '17B', destination: 'Maşti', minutesText: '5', plateNumber: '44***03'),
    ];

    int keyFor(({String code, MotasLiveSchedule sched}) item) => computeApproachingSortMinutes(
          routeCode: item.code,
          times: item.sched.weekday,
          stopIndex: 0,
          totalStops: item.sched.stops.length,
          durationMinutes: item.sched.durationMinutes,
          liveArrivals: liveArrivals,
          isToday: true,
          now: now,
        );

    expect(keyFor(nowLine), 0);
    expect(keyFor(twoMinLine), 2);
    expect(keyFor(fiveMinLine), 5);
    expect(keyFor(endedLine), 999999);

    final list = [endedLine, fiveMinLine, nowLine, twoMinLine]..sort((a, b) => keyFor(a).compareTo(keyFor(b)));
    expect(list.map((e) => e.code).toList(), ['2A', '80', '17B', '99']);
  });
}
