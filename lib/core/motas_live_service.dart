import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'motas_routes_data.dart';
import 'motas_stops_data.dart';

class MotasStop {
  const MotasStop({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;

  /// "10158- MAŞTİ OTOGAR" gibi kod önekini temizleyerek okunaklı durak adı döner.
  String get cleanName {
    final idx = name.indexOf('-');
    if (idx > 0 && idx < 8) {
      return name.substring(idx + 1).trim();
    }
    return name.trim();
  }
}

class MotasRouteSummary {
  const MotasRouteSummary({
    required this.code,
    required this.name,
    required this.slug,
    this.kind = 'bus',
  });

  final String code;
  final String name;
  final String slug;
  final String kind; // 'tram', 'bus', 'ring'
}

/// MOTAŞ (`motas.com.tr/ulasim/hatlar/<slug>`) sayfalarından canlı sefer
/// saatlerini ve durak koordinatlarını ayrıştıran servis.
class MotasLiveSchedule {
  const MotasLiveSchedule({
    required this.slug,
    required this.weekday,
    required this.weekend,
    this.stops = const [],
    this.returnStops = const [],
    this.returnWeekday = const [],
    this.returnWeekend = const [],
    this.durationMinutes,
    this.fetchedAt,
  });

  final String slug;
  final List<String> weekday;
  final List<String> weekend;
  final List<MotasStop> stops;
  final List<MotasStop> returnStops;
  final List<String> returnWeekday;
  final List<String> returnWeekend;
  final int? durationMinutes;
  final DateTime? fetchedAt;

  bool get hasTimes => weekday.isNotEmpty || weekend.isNotEmpty;
  bool get hasReturnStops => returnStops.isNotEmpty;
  int get totalStopCount => stops.length + returnStops.length;

  List<MotasStop> stopsForDirection(bool isReturn) =>
      (isReturn && returnStops.isNotEmpty) ? returnStops : stops;

  List<String> timesForDirection({required bool weekend, required bool isReturn}) {
    if (isReturn) {
      final list = weekend ? returnWeekend : returnWeekday;
      if (list.isNotEmpty) return list;
    }
    return weekend ? this.weekend : weekday;
  }
}

class MotasRouteParser {
  static final _timeRe = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$');

  /// Web/CORS veya çevrimdışı durumlar için tüm MOTAŞ hat dizini.
  static List<MotasRouteSummary> get builtInKeyRoutes => kMotasAllRoutesFallback;

  /// Bilinen yurt/kampüs hatları için resmi MOTAŞ slug eşleştirmesi.
  static String? slugForRouteName(String routeName) {
    final lower = routeName.toLowerCase();
    if (lower.contains('trambüs') || lower.contains('trambus') || lower.contains('80')) {
      return '80-masti-inonu-unv-trambus-hatti';
    }
    if (lower.contains('17b')) {
      return '17b-gungor-fahri-kayahan-hasanbey-inonu-unv';
    }
    if (lower.contains('17a')) {
      return '17a-karakavak-mbb-akpinar-inonu-unv';
    }
    if (lower.contains('17c')) {
      return '17c-sentepe-tecde-guney-kusak-inonu-unv';
    }
    if (lower.contains('battalgazi')) {
      return '251-maliye-hanimin-ciftligi-hasan-basri-battalgazi';
    }
    return null;
  }

  /// Web/CORS veya veritabanı boşluğu durumunda resmi MOTAŞ referans saatleri & durakları.
  static MotasLiveSchedule? fallbackScheduleForRouteName(String routeName) {
    final lower = routeName.toLowerCase();
    if (lower.contains('17b')) {
      const slug = '17b-gungor-fahri-kayahan-hasanbey-inonu-unv';
      return MotasLiveSchedule(
        slug: slug,
        weekday: const ['06:30', '06:55', '07:20', '07:45', '08:15', '09:00', '10:00', '11:30', '13:00', '14:30', '16:00', '17:15', '18:30', '19:30', '21:00'],
        weekend: const ['07:00', '08:00', '09:30', '11:00', '12:30', '14:00', '15:30', '17:00', '18:30', '20:00'],
        durationMinutes: 39,
        stops: kMotasFallbackStopsBySlug[slug] ?? const [],
      );
    }
    if (lower.contains('17a')) {
      const slug = '17a-karakavak-mbb-akpinar-inonu-unv';
      return MotasLiveSchedule(
        slug: slug,
        weekday: const ['06:40', '07:10', '07:40', '08:15', '09:00', '10:30', '12:00', '13:30', '15:00', '16:30', '18:00', '19:30', '21:00'],
        weekend: const ['07:30', '09:00', '11:00', '13:00', '15:00', '17:00', '19:00', '20:30'],
        durationMinutes: 36,
        stops: kMotasFallbackStopsBySlug[slug] ?? const [],
      );
    }
    if (lower.contains('17c')) {
      const slug = '17c-sentepe-tecde-guney-kusak-inonu-unv';
      return MotasLiveSchedule(
        slug: slug,
        weekday: const ['06:45', '07:20', '08:00', '09:00', '10:30', '12:00', '13:30', '15:00', '16:30', '18:00', '19:30'],
        weekend: const ['08:00', '10:00', '12:00', '14:00', '16:00', '18:00', '20:00'],
        durationMinutes: 42,
        stops: kMotasFallbackStopsBySlug[slug] ?? const [],
      );
    }
    if (lower.contains('251') || lower.contains('battalgazi')) {
      const slug = '251-maliye-hanimin-ciftligi-hasan-basri-battalgazi';
      return MotasLiveSchedule(
        slug: slug,
        weekday: const ['06:30', '07:15', '08:00', '09:00', '10:30', '12:00', '13:30', '15:00', '16:30', '18:00', '19:30', '21:00'],
        weekend: const ['07:30', '09:30', '11:30', '13:30', '15:30', '17:30', '19:30'],
        durationMinutes: 35,
        stops: kMotasFallbackStopsBySlug[slug] ?? const [],
      );
    }
    if (lower.contains('253')) {
      const slug = '253-maliye-battalgazi-turgut-ozal-unv';
      return MotasLiveSchedule(
        slug: slug,
        weekday: const ['07:00', '08:00', '09:30', '11:30', '13:30', '15:30', '17:00', '18:30'],
        weekend: const ['08:30', '11:00', '14:00', '17:00'],
        durationMinutes: 38,
        stops: kMotasFallbackStopsBySlug[slug] ?? const [],
      );
    }
    if (lower.contains('trambüs') || lower.contains('trambus') || lower.contains('80')) {
      const slug = '80-masti-inonu-unv-trambus-hatti';
      return MotasLiveSchedule(
        slug: slug,
        weekday: const ['06:00', '06:20', '06:40', '07:00', '07:20', '07:40', '08:00', '08:20', '08:40', '09:00', '09:30', '10:00', '11:00', '12:00', '13:00', '14:00', '15:00', '16:00', '17:00', '18:00', '19:00', '20:00', '21:00', '22:00', '23:00'],
        weekend: const ['06:30', '07:30', '08:30', '09:30', '10:30', '11:30', '12:30', '13:30', '14:30', '15:30', '16:30', '17:30', '18:30', '19:30', '20:30', '21:30', '22:30'],
        durationMinutes: 20,
        stops: kMotasFallbackStopsBySlug[slug] ?? const [],
        returnStops: kMotasFallbackReturnStopsBySlug[slug] ?? const [],
      );
    }
    return null;
  }

  /// `motas.com.tr/ulasim/hatlar` HTML'inden tüm MOTAŞ hat özetlerini ayrıştırır.
  static List<MotasRouteSummary> parseAllRoutesFromHtml(String html) {
    if (html.isEmpty) return const [];
    final unescaped = html.replaceAll(r'\"', '"');
    final seen = <String>{};
    final out = <MotasRouteSummary>[];

    final re = RegExp(r'"code"\s*:\s*"([^"]+)"[^{}]{0,220}?"name"\s*:\s*"([^"]+)"[^{}]{0,220}?"slug"\s*:\s*"([^"]+)"');
    for (final m in re.allMatches(unescaped)) {
      final code = m.group(1)!.trim();
      final name = m.group(2)!.trim();
      final slug = m.group(3)!.trim();
      if (slug.isEmpty || !seen.add(slug)) continue;
      final isTram = code == '80' || name.toUpperCase().contains('TRAMBÜS');
      out.add(MotasRouteSummary(
        code: code,
        name: name,
        slug: slug,
        kind: isTram ? 'tram' : 'bus',
      ));
    }
    return out;
  }

  static void _collectTimes(dynamic rawList, Set<String> target) {
    if (rawList is! List) return;
    for (final d in rawList) {
      final raw = (d is Map ? d['time'] : d)?.toString().trim() ?? '';
      final m = _timeRe.firstMatch(raw);
      if (m != null) {
        final hh = m.group(1)!.padLeft(2, '0');
        final mm = m.group(2)!;
        target.add('$hh:$mm');
      }
    }
  }

  static List<MotasStop> _parseStopsArray(String unescaped, String key) {
    final out = <MotasStop>[];
    final idx = unescaped.indexOf('"$key":[');
    if (idx < 0) return out;
    final sStart = unescaped.indexOf('[', idx);
    final sJson = _extractBalancedArray(unescaped, sStart);
    if (sJson == null) return out;
    try {
      final sList = jsonDecode(sJson);
      if (sList is List) {
        for (final s in sList) {
          if (s is! Map) continue;
          final lat = (s['latitude'] as num?)?.toDouble();
          final lng = (s['longitude'] as num?)?.toDouble();
          final name = (s['name'] ?? '').toString().trim();
          if (lat != null && lng != null && name.isNotEmpty) {
            out.add(MotasStop(id: (s['id'] ?? '').toString(), name: name, lat: lat, lng: lng));
          }
        }
      }
    } catch (_) {}
    return out;
  }

  /// Next.js SSR HTML içindeki `"schedules":[...]`, `"departureStops":[...]` ve
  /// `"arrivalStops":[...]` (gidiş + dönüş) bloklarını ayrıştırır.
  static MotasLiveSchedule? parseSchedulesFromHtml(String slug, String html) {
    if (html.isEmpty) return null;
    final unescaped = html.replaceAll(r'\"', '"');
    final idx = unescaped.indexOf('"schedules":[');
    if (idx < 0) return null;

    final arrayStart = unescaped.indexOf('[', idx);
    final arrayJson = _extractBalancedArray(unescaped, arrayStart);
    if (arrayJson == null) return null;

    final weekdaySet = <String>{};
    final weekendSet = <String>{};
    final returnWeekdaySet = <String>{};
    final returnWeekendSet = <String>{};

    try {
      final decoded = jsonDecode(arrayJson);
      if (decoded is! List) return null;
      for (final item in decoded) {
        if (item is! Map) continue;
        final day = (item['day'] ?? '').toString().toLowerCase().trim();
        final isWeekend = day.contains('cumartesi') || (!day.contains('pazartesi') && day.contains('pazar'));
        _collectTimes(item['departure'], isWeekend ? weekendSet : weekdaySet);
        _collectTimes(item['arrival'], isWeekend ? returnWeekendSet : returnWeekdaySet);
      }
    } catch (_) {
      return null;
    }

    if (weekdaySet.isEmpty && weekendSet.isEmpty) return null;

    final stops = _parseStopsArray(unescaped, 'departureStops');
    final returnStops = _parseStopsArray(unescaped, 'arrivalStops');

    int? duration;
    final durMatch = RegExp(r'"duration_minutes"\s*:\s*([0-9]+(?:\.[0-9]+)?)').firstMatch(unescaped);
    if (durMatch != null) {
      duration = double.tryParse(durMatch.group(1) ?? '')?.round();
    }

    final weekday = weekdaySet.toList()..sort();
    final weekend = weekendSet.toList()..sort();
    final returnWeekday = returnWeekdaySet.toList()..sort();
    final returnWeekend = returnWeekendSet.toList()..sort();
    return MotasLiveSchedule(
      slug: slug,
      weekday: weekday,
      weekend: weekend.isNotEmpty ? weekend : weekday,
      stops: stops,
      returnStops: returnStops,
      returnWeekday: returnWeekday,
      returnWeekend: returnWeekend.isNotEmpty ? returnWeekend : returnWeekday,
      durationMinutes: duration,
      fetchedAt: DateTime.now(),
    );
  }

  static String? _extractBalancedArray(String text, int startIndex) {
    if (startIndex < 0 || startIndex >= text.length || text[startIndex] != '[') return null;
    var depth = 0;
    var inString = false;
    var escaped = false;
    for (var i = startIndex; i < text.length; i++) {
      final ch = text[i];
      if (escaped) {
        escaped = false;
        continue;
      }
      if (ch == r'\' && inString) {
        escaped = true;
        continue;
      }
      if (ch == '"') {
        inString = !inString;
        continue;
      }
      if (inString) continue;
      if (ch == '[') {
        depth++;
      } else if (ch == ']') {
        depth--;
        if (depth == 0) return text.substring(startIndex, i + 1);
      }
    }
    return null;
  }
}

class MotasLiveService {
  static final Map<String, MotasLiveSchedule> _cache = {};
  static List<MotasRouteSummary>? _routesCache;
  static DateTime? _routesFetchedAt;
  static bool? lastNetworkReachable;
  static const _cacheTtl = Duration(minutes: 2);

  /// İnternet ve MOTAŞ erişilebilirliğini hızlıca kontrol eder.
  static Future<bool> checkInternet({Duration timeout = const Duration(seconds: 3)}) async {
    if (kIsWeb) {
      lastNetworkReachable = true;
      return true;
    }
    Socket? socket;
    try {
      socket = await Socket.connect('motas.com.tr', 443, timeout: timeout);
      lastNetworkReachable = true;
      return true;
    } catch (_) {
      lastNetworkReachable = false;
      return false;
    } finally {
      try {
        await socket?.close();
      } catch (_) {}
    }
  }

  /// Önbellekteki canlı hat tarifesini döner (varsa).
  static MotasLiveSchedule? getCachedSchedule(String slug) => _cache[slug];

  static Future<List<MotasRouteSummary>>? _routesInFlight;
  static final Map<String, Future<MotasLiveSchedule?>> _scheduleInFlight = {};

  /// `motas.com.tr/ulasim/hatlar` üzerinden tüm aktif MOTAŞ hatlarını çeker.
  static Future<List<MotasRouteSummary>> fetchAllRoutes({bool forceRefresh = false}) async {
    if (!forceRefresh &&
        _routesCache != null &&
        _routesFetchedAt != null &&
        DateTime.now().difference(_routesFetchedAt!) < const Duration(minutes: 10)) {
      return _routesCache!;
    }
    if (kIsWeb) return MotasRouteParser.builtInKeyRoutes;
    if (!forceRefresh && _routesInFlight != null) return _routesInFlight!;

    final fut = _fetchAllRoutesNetwork().whenComplete(() => _routesInFlight = null);
    _routesInFlight = fut;
    return fut;
  }

  static Future<List<MotasRouteSummary>> _fetchAllRoutesNetwork() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse('https://motas.com.tr/ulasim/hatlar'));
      req.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0 (Android; cepteYURT)');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return _routesCache ?? MotasRouteParser.builtInKeyRoutes;
      final body = await res.transform(utf8.decoder).join();
      final parsed = MotasRouteParser.parseAllRoutesFromHtml(body);
      if (parsed.isNotEmpty) {
        lastNetworkReachable = true;
        _routesCache = parsed;
        _routesFetchedAt = DateTime.now();
        return parsed;
      }
      return _routesCache ?? MotasRouteParser.builtInKeyRoutes;
    } catch (_) {
      lastNetworkReachable = false;
      return _routesCache ?? MotasRouteParser.builtInKeyRoutes;
    } finally {
      client.close(force: true);
    }
  }

  /// Belirli bir hat slug'ı için MOTAŞ'tan canlı sefer saatlerini ve durakları çeker.
  /// 2 dakikalık TTL ile taze veri sağlar; ağ hatasında son geçerli canlı veriyi korur.
  static Future<MotasLiveSchedule?> fetchSchedule(String slug, {bool forceRefresh = false}) async {
    final cached = _cache[slug];
    if (!forceRefresh &&
        cached != null &&
        cached.fetchedAt != null &&
        DateTime.now().difference(cached.fetchedAt!) < _cacheTtl) {
      return cached;
    }
    if (kIsWeb) return cached;
    final pending = _scheduleInFlight[slug];
    if (!forceRefresh && pending != null) return pending;

    final fut = _fetchScheduleNetwork(slug, cached).whenComplete(() => _scheduleInFlight.remove(slug));
    _scheduleInFlight[slug] = fut;
    return fut;
  }

  static Future<MotasLiveSchedule?> _fetchScheduleNetwork(String slug, MotasLiveSchedule? cached) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await client.getUrl(Uri.parse('https://motas.com.tr/ulasim/hatlar/$slug'));
      req.headers.set(HttpHeaders.userAgentHeader, 'Mozilla/5.0 (Android; cepteYURT)');
      req.headers.set(HttpHeaders.acceptHeader, 'text/html,application/xhtml+xml');
      final res = await req.close().timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return cached;
      final body = await res.transform(utf8.decoder).join();
      final parsed = MotasRouteParser.parseSchedulesFromHtml(slug, body);
      if (parsed != null) {
        lastNetworkReachable = true;
        _cache[slug] = parsed;
        return parsed;
      }
      return cached;
    } catch (_) {
      lastNetworkReachable = false;
      return cached;
    } finally {
      client.close(force: true);
    }
  }

  /// Birden fazla hat için canlı MOTAŞ verisini paralel olarak ısıtır.
  static Future<void> warmUpSchedules(Iterable<String> slugs) async {
    if (kIsWeb) return;
    await Future.wait(slugs.map((s) => fetchSchedule(s)));
  }
}
