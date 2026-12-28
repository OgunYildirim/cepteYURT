import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

import '../features/modules/motas_live_gps_panel.dart';
import 'gsb_wifi_service.dart';
import 'motas_live_service.dart';

/// Uygulama açılışında arka planda konum iznini, kullanıcı konumunu,
/// internet erişimini, MOTAŞ hatlarını ve en yakın durağı önceden hazırlar.
class TransportPreloadService {
  TransportPreloadService._();
  static final TransportPreloadService instance = TransportPreloadService._();

  LatLng? userLocation;
  List<MotasRouteSummary> routes = const [];
  MotasLiveSchedule? defaultSchedule;
  bool isOnline = true;
  MotasStop? nearestStop;
  bool nearestIsReturn = false;
  double? nearestDistanceMeters;
  DateTime? lastWarmedAt;

  /// Arka planda gizli WebView ile ön-yüklenen canlı varış & araç verileri.
  final ValueNotifier<int> prewarmVersion = ValueNotifier<int>(0);
  String? prewarmedStopId;
  List<MotasArrival> liveArrivals = const [];
  Map<String, List<MotasVehicle>> liveVehiclesByVariant = const {};
  DateTime? liveUpdatedAt;

  void saveLiveData({
    required String stopId,
    required List<MotasArrival> arrivals,
    required Map<String, List<MotasVehicle>> vehiclesByVariant,
  }) {
    prewarmedStopId = stopId;
    liveArrivals = arrivals;
    liveVehiclesByVariant = vehiclesByVariant;
    liveUpdatedAt = DateTime.now();
    _ensureLivePoller();
  }

  Timer? _livePoller;

  void _ensureLivePoller() {
    if (_livePoller?.isActive ?? false) return;
    _livePoller = Timer.periodic(const Duration(seconds: 15), (_) => pollNearestLiveNow());
  }

  /// Android WebView arka plan zamanlayıcı kısıtlamasına takılmadan 15 sn'de bir doğrudan HTTP ile taze veri çeker.
  Future<void> pollNearestLiveNow() async {
    final stop = nearestStop;
    if (!isOnline || stop == null || !MotasDirectApi.hasArrivalsTemplate) return;
    final fresh = await MotasDirectApi.fetchArrivals(stop.id);
    if (fresh != null) {
      prewarmedStopId = stop.id;
      liveArrivals = fresh;
      liveUpdatedAt = DateTime.now();
    }
  }

  Future<void>? _inFlight;

  /// Verilen [stops] listesi içinde [loc] konumuna en yakın durağı döner.
  static ({int index, MotasStop stop, double meters})? findNearestStop(
    LatLng loc,
    List<MotasStop> stops,
  ) {
    if (stops.isEmpty) return null;
    const distCalc = Distance();
    var bestIdx = 0;
    var bestMeters = double.infinity;
    for (var i = 0; i < stops.length; i++) {
      final m = distCalc.as(
        LengthUnit.Meter,
        loc,
        LatLng(stops[i].lat, stops[i].lng),
      );
      if (m < bestMeters) {
        bestMeters = m;
        bestIdx = i;
      }
    }
    return (index: bestIdx, stop: stops[bestIdx], meters: bestMeters);
  }

  /// Hem gidiş hem dönüş durakları arasında [loc] konumuna en yakın durağı ve yönü döner.
  static ({bool isReturn, int index, MotasStop stop, double meters})? findNearestAcrossDirections(
    LatLng loc,
    MotasLiveSchedule schedule,
  ) {
    final depNearest = findNearestStop(loc, schedule.stops);
    final retNearest = findNearestStop(loc, schedule.returnStops);
    if (depNearest != null && (retNearest == null || depNearest.meters <= retNearest.meters)) {
      return (isReturn: false, index: depNearest.index, stop: depNearest.stop, meters: depNearest.meters);
    }
    if (retNearest != null) {
      return (isReturn: true, index: retNearest.index, stop: retNearest.stop, meters: retNearest.meters);
    }
    return null;
  }

  /// Oturum açıldıktan hemen sonra arka planda konum + en yakın durak + hatları ısıtır.
  Future<void> warmUp({
    double? fallbackLat,
    double? fallbackLng,
    bool requestPermission = true,
  }) {
    if (WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding')) {
      return Future.value();
    }
    if (_inFlight != null) return _inFlight!;
    final future = _runWarmUp(
      fallbackLat: fallbackLat,
      fallbackLng: fallbackLng,
      requestPermission: requestPermission,
    ).whenComplete(() => _inFlight = null);
    _inFlight = future;
    return future;
  }

  Future<void> _runWarmUp({
    double? fallbackLat,
    double? fallbackLng,
    required bool requestPermission,
  }) async {
    try {
      final locationFuture = _resolveLocation(
        fallbackLat: fallbackLat,
        fallbackLng: fallbackLng,
        requestPermission: requestPermission,
      );
      final netFuture = MotasLiveService.checkInternet();

      final results = await Future.wait<dynamic>([locationFuture, netFuture]);
      userLocation = (results[0] as LatLng?) ?? userLocation;
      isOnline = results[1] as bool;

      if (userLocation != null) {
        final initialSchedule = defaultSchedule ?? MotasRouteParser.fallbackScheduleForRouteName('80');
        if (initialSchedule != null) {
          final nearest = findNearestAcrossDirections(userLocation!, initialSchedule);
          if (nearest != null) {
            nearestStop = nearest.stop;
            nearestIsReturn = nearest.isReturn;
            nearestDistanceMeters = nearest.meters;
            prewarmVersion.value++;
          }
        }
      }

      if (isOnline && !kIsWeb) {
        final fetchedRoutes = await MotasLiveService.fetchAllRoutes();
        if (fetchedRoutes.isNotEmpty) {
          routes = fetchedRoutes;
        }
        final preferred = routes.isNotEmpty
            ? routes.firstWhere(
                (r) => r.code.trim().toUpperCase() == '80' || r.slug.contains('trambus'),
                orElse: () => routes.first,
              )
            : MotasRouteParser.builtInKeyRoutes.first;
        if (preferred.slug != 'kampus-ring') {
          defaultSchedule = await MotasLiveService.fetchSchedule(preferred.slug);
        }
      }

      if (userLocation != null) {
        final schedule = defaultSchedule ?? MotasRouteParser.fallbackScheduleForRouteName('80');
        final nearest = schedule != null ? findNearestAcrossDirections(userLocation!, schedule) : null;
        if (nearest != null && nearest.stop.id != nearestStop?.id) {
          nearestStop = nearest.stop;
          nearestIsReturn = nearest.isReturn;
          nearestDistanceMeters = nearest.meters;
          prewarmVersion.value++;
        }
      }
      lastWarmedAt = DateTime.now();
      if (nearestStop != null && prewarmVersion.value == 0) {
        prewarmVersion.value++;
      }
    } catch (_) {}
  }

  Future<LatLng?> _resolveLocation({
    double? fallbackLat,
    double? fallbackLng,
    required bool requestPermission,
  }) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      var st = await GsbWifiService.check();
      if (requestPermission && st.permissionMissing) {
        final granted = await GsbWifiService.requestLocationPermission();
        if (granted) st = await GsbWifiService.check();
      }
      if (st.lat != null && st.lng != null) {
        return LatLng(st.lat!, st.lng!);
      }
    }
    if (fallbackLat != null && fallbackLng != null) {
      return LatLng(fallbackLat, fallbackLng);
    }
    return null;
  }
}
