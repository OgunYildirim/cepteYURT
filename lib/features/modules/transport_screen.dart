import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../core/gsb_wifi_service.dart';
import '../../core/motas_live_service.dart';
import '../../core/transport_preload_service.dart';
import '../../data/providers.dart';
import 'motas_live_gps_panel.dart';

const _kFavStopsPrefsKey = 'motas_fav_stops_v1';

class _SavedFavStop {
  const _SavedFavStop({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.routeSlug,
    required this.routeCode,
  });

  final String id;
  final String name;
  final double lat;
  final double lng;
  final String routeSlug;
  final String routeCode;

  String get cleanName {
    final idx = name.indexOf('-');
    if (idx > 0 && idx < 8) return name.substring(idx + 1).trim();
    return name.trim();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'lat': lat,
        'lng': lng,
        'routeSlug': routeSlug,
        'routeCode': routeCode,
      };

  factory _SavedFavStop.fromJson(Map<String, dynamic> j) => _SavedFavStop(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        lat: (j['lat'] as num?)?.toDouble() ?? 38.334,
        lng: (j['lng'] as num?)?.toDouble() ?? 38.432,
        routeSlug: (j['routeSlug'] ?? '').toString(),
        routeCode: (j['routeCode'] ?? '').toString(),
      );
}

class _ApproachingLine {
  const _ApproachingLine({
    required this.route,
    required this.schedule,
    required this.stopIndex,
    required this.totalStops,
    this.isReturn = false,
  });

  final MotasRouteSummary route;
  final MotasLiveSchedule schedule;
  final int stopIndex;
  final int totalStops;
  final bool isReturn;
}

/// Ulaşım & Duraklar — Dalgalı aura başlık, Favori Duraklarım,
/// İnteraktif Durak Haritası ve seçili durağa yaklaşan tüm hatlar.
class TransportScreen extends ConsumerStatefulWidget {
  const TransportScreen({super.key});
  @override
  ConsumerState<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends ConsumerState<TransportScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _timer;
  late bool _weekend = DateTime.now().weekday >= 6;

  List<MotasRouteSummary> _allRoutes = MotasRouteParser.builtInKeyRoutes;
  MotasRouteSummary _selectedRoute = MotasRouteParser.builtInKeyRoutes.firstWhere(
    (r) => r.code == '80',
    orElse: () => MotasRouteParser.builtInKeyRoutes.first,
  );
  MotasLiveSchedule? _activeSchedule;
  bool _loadingRoute = false;
  bool _isReturnDirection = false;

  MotasStop? _selectedStop;
  int _selectedStopIndex = -1;
  List<_SavedFavStop> _favStops = const [];
  LatLng? _myLocation;
  bool _locating = false;
  bool _isOnline = true;
  Timer? _connectivityTimer;
  int _liveReload = 0; // artınca alt canlı kart yeniden yüklenir
  bool _refreshingLive = false;
  Timer? _liveTimeoutTimer;
  DateTime? _liveUpdatedAt;
  List<MotasArrival> _liveArrivals = const [];
  Map<String, List<MotasVehicle>> _liveVehiclesByVariant = const {};

  MotasRouteSummary _preferTrambusRoute(List<MotasRouteSummary> routes) {
    return routes.firstWhere(
      (r) => r.code.trim().toUpperCase() == '80' || r.slug.contains('trambus'),
      orElse: () => routes.first,
    );
  }

  @override
  void initState() {
    super.initState();
    final preload = TransportPreloadService.instance;
    _myLocation = preload.userLocation;
    if (preload.routes.isNotEmpty) {
      _allRoutes = preload.routes;
      _selectedRoute = _preferTrambusRoute(preload.routes);
    } else {
      _selectedRoute = _preferTrambusRoute(_allRoutes);
    }
    final schedule = preload.defaultSchedule ?? MotasRouteParser.fallbackScheduleForRouteName('80');
    if (schedule != null) {
      _activeSchedule = schedule;
      if (_myLocation != null) {
        final nearest = TransportPreloadService.findNearestAcrossDirections(_myLocation!, schedule);
        if (nearest != null) {
          _isReturnDirection = nearest.isReturn;
          _selectedStop = nearest.stop;
          _selectedStopIndex = nearest.index;
          if (preload.prewarmedStopId == nearest.stop.id && preload.liveUpdatedAt != null) {
            _liveArrivals = preload.liveArrivals;
            _liveVehiclesByVariant = preload.liveVehiclesByVariant;
            _liveUpdatedAt = preload.liveUpdatedAt;
            _refreshingLive = false;
          } else {
            _armLiveRefresh();
          }
        }
      }
    } else if (preload.nearestStop != null && preload.prewarmedStopId == preload.nearestStop!.id && preload.liveUpdatedAt != null) {
      _isReturnDirection = preload.nearestIsReturn;
      _selectedStop = preload.nearestStop;
      _liveArrivals = preload.liveArrivals;
      _liveVehiclesByVariant = preload.liveVehiclesByVariant;
      _liveUpdatedAt = preload.liveUpdatedAt;
      _refreshingLive = false;
    }
    _isOnline = preload.isOnline;
    if (!_isOnline) _startConnectivityRecovery();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) => mounted ? setState(() {}) : null);
    _loadFavorites();
    _resolveUserLocation();
    _bootstrapMotas();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _connectivityTimer?.cancel();
    _liveTimeoutTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _startConnectivityRecovery() {
    if (_connectivityTimer?.isActive ?? false) return;
    _connectivityTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      final online = await MotasLiveService.checkInternet();
      if (!mounted) return;
      if (online && !_isOnline) {
        _connectivityTimer?.cancel();
        _connectivityTimer = null;
        setState(() => _isOnline = true);
        _refreshCurrentView();
      }
    });
  }

  Future<void> _loadFavorites() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kFavStopsPrefsKey);
      if (raw == null || raw.isEmpty) return;
      final list = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) => _SavedFavStop.fromJson(Map<String, dynamic>.from(e)))
          .where((s) => s.id.isNotEmpty)
          .toList();
      if (mounted) setState(() => _favStops = list);
    } catch (_) {}
  }

  Future<void> _persistFavorites(List<_SavedFavStop> next) async {
    setState(() => _favStops = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kFavStopsPrefsKey, jsonEncode([for (final s in next) s.toJson()]));
    } catch (_) {}
  }

  Future<void> _bootstrapMotas() async {
    final online = await MotasLiveService.checkInternet();
    if (!mounted) return;
    if (!online) {
      setState(() => _isOnline = false);
      _startConnectivityRecovery();
    } else {
      _connectivityTimer?.cancel();
      if (!_isOnline) setState(() => _isOnline = true);
      final routes = await MotasLiveService.fetchAllRoutes();
      if (mounted && routes.isNotEmpty) {
        final shouldSwitchTo80 = _selectedRoute.code.trim().toUpperCase() != '80';
        setState(() {
          _allRoutes = routes;
          if (shouldSwitchTo80) {
            _selectedRoute = _preferTrambusRoute(routes);
          }
        });
      }
    }
    final keepPreloaded = _liveArrivals.isNotEmpty ||
        (_selectedStop != null && _selectedStop!.id == TransportPreloadService.instance.prewarmedStopId);
    await _selectRoute(_selectedRoute, preserveLive: keepPreloaded);
  }

  void _armLiveRefresh() {
    _liveTimeoutTimer?.cancel();
    _refreshingLive = supportsInlineMotasWebView;
    if (!_refreshingLive) return;
    _liveTimeoutTimer = Timer(const Duration(seconds: 3), () async {
      if (!mounted || !_refreshingLive) return;
      final online = await MotasLiveService.checkInternet();
      if (!mounted) return;
      setState(() {
        _refreshingLive = false;
        _isOnline = online;
      });
      if (!online) _startConnectivityRecovery();
    });
  }

  Future<void> _refreshCurrentView() async {
    final online = await MotasLiveService.checkInternet();
    if (!mounted) return;
    if (!online) {
      setState(() {
        _isOnline = false;
        _refreshingLive = false;
        _loadingRoute = false;
        _liveArrivals = const [];
        _liveVehiclesByVariant = const {};
      });
      _startConnectivityRecovery();
      return;
    }
    _connectivityTimer?.cancel();
    setState(() {
      _isOnline = true;
      _liveReload++;
      _armLiveRefresh();
    });
    final stopId = _selectedStop?.id;
    if (stopId != null && MotasDirectApi.hasArrivalsTemplate) {
      final direct = await MotasDirectApi.fetchArrivals(stopId);
      if (mounted && direct != null) {
        _liveTimeoutTimer?.cancel();
        TransportPreloadService.instance.saveLiveData(
          stopId: stopId,
          arrivals: direct,
          vehiclesByVariant: _liveVehiclesByVariant,
        );
        setState(() {
          _refreshingLive = false;
          _liveUpdatedAt = DateTime.now();
          _liveArrivals = direct;
        });
      }
    }
    await _selectRoute(
      _selectedRoute,
      selectStopId: stopId,
      forceRefresh: true,
      preserveLive: true,
    );
  }

  Future<void> _selectRoute(
    MotasRouteSummary route, {
    String? selectStopId,
    bool forceRefresh = false,
    bool preserveLive = false,
  }) async {
    final preferReturn = forceRefresh && route.slug == _selectedRoute.slug && _isReturnDirection;
    setState(() {
      if (!preserveLive) {
        _liveUpdatedAt = null;
        _liveArrivals = const [];
        _liveVehiclesByVariant = const {};
        _refreshingLive = false;
      }
      _selectedRoute = route;
      _loadingRoute = true;
    });

    final online = await MotasLiveService.checkInternet();
    if (!mounted) return;
    MotasLiveSchedule? live;
    if (online && !kIsWeb && route.slug != 'kampus-ring') {
      live = await MotasLiveService.fetchSchedule(route.slug, forceRefresh: forceRefresh);
    }
    if (!online) {
      _startConnectivityRecovery();
    } else {
      _connectivityTimer?.cancel();
    }
    live ??= MotasRouteParser.fallbackScheduleForRouteName('${route.code} ${route.name}');

    if (!mounted) return;
    final depStops = live?.stops ?? const <MotasStop>[];
    final retStops = live?.returnStops ?? const <MotasStop>[];
    var isReturn = false;
    var stopIdx = -1;
    MotasStop? pickedStop;

    if (selectStopId != null) {
      if (preferReturn) {
        final retFound = retStops.indexWhere((s) => s.id == selectStopId);
        if (retFound >= 0) {
          isReturn = true;
          stopIdx = retFound;
          pickedStop = retStops[retFound];
        } else {
          final depFound = depStops.indexWhere((s) => s.id == selectStopId);
          if (depFound >= 0) {
            stopIdx = depFound;
            pickedStop = depStops[depFound];
          }
        }
      } else {
        final depFound = depStops.indexWhere((s) => s.id == selectStopId);
        if (depFound >= 0) {
          stopIdx = depFound;
          pickedStop = depStops[depFound];
        } else {
          final retFound = retStops.indexWhere((s) => s.id == selectStopId);
          if (retFound >= 0) {
            isReturn = true;
            stopIdx = retFound;
            pickedStop = retStops[retFound];
          }
        }
      }
    } else {
      for (final fav in _favStops) {
        final depIdx = depStops.indexWhere((s) => s.id == fav.id);
        if (depIdx >= 0) {
          stopIdx = depIdx;
          pickedStop = depStops[depIdx];
          break;
        }
        final retIdx = retStops.indexWhere((s) => s.id == fav.id);
        if (retIdx >= 0) {
          isReturn = true;
          stopIdx = retIdx;
          pickedStop = retStops[retIdx];
          break;
        }
      }
      if (pickedStop == null && _myLocation != null) {
        final depNearest = TransportPreloadService.findNearestStop(_myLocation!, depStops);
        final retNearest = TransportPreloadService.findNearestStop(_myLocation!, retStops);
        if (depNearest != null && (retNearest == null || depNearest.meters <= retNearest.meters)) {
          isReturn = false;
          stopIdx = depNearest.index;
          pickedStop = depNearest.stop;
        } else if (retNearest != null) {
          isReturn = true;
          stopIdx = retNearest.index;
          pickedStop = retNearest.stop;
        }
      }
    }

    final preload = TransportPreloadService.instance;
    final hasPrewarmedForPick =
        pickedStop != null && preload.prewarmedStopId == pickedStop.id && preload.liveUpdatedAt != null;

    setState(() {
      if (!preserveLive && pickedStop != null) {
        if (hasPrewarmedForPick) {
          _liveArrivals = preload.liveArrivals;
          _liveVehiclesByVariant = preload.liveVehiclesByVariant;
          _liveUpdatedAt = preload.liveUpdatedAt;
          _refreshingLive = false;
        } else {
          _liveReload++;
          _armLiveRefresh();
        }
      }
      _activeSchedule = live;
      _isReturnDirection = isReturn;
      _selectedStop = pickedStop;
      _selectedStopIndex = stopIdx;
      _loadingRoute = false;
    });

    if (pickedStop != null) {
      unawaited(_warmUpApproachingForStop(pickedStop));
    }
  }

  void _switchDirection(bool isReturn) {
    if (_isReturnDirection == isReturn) return;
    final nextStops = _activeSchedule?.stopsForDirection(isReturn) ?? const <MotasStop>[];
    var nextIdx = -1;
    MotasStop? nextStop;
    if (_selectedStop != null && nextStops.isNotEmpty) {
      const distCalc = Distance();
      var bestMeters = double.infinity;
      for (var i = 0; i < nextStops.length; i++) {
        final m = distCalc.as(
          LengthUnit.Meter,
          LatLng(_selectedStop!.lat, _selectedStop!.lng),
          LatLng(nextStops[i].lat, nextStops[i].lng),
        );
        if (m < bestMeters) {
          bestMeters = m;
          nextIdx = i;
        }
      }
      if (bestMeters <= 500 && nextIdx >= 0) {
        nextStop = nextStops[nextIdx];
      } else {
        nextIdx = -1;
      }
    }
    setState(() {
      _liveReload++;
      _liveUpdatedAt = null;
      _liveArrivals = const [];
      _liveVehiclesByVariant = const {};
      if (nextStop != null) {
        _armLiveRefresh();
      } else {
        _refreshingLive = false;
      }
      _isReturnDirection = isReturn;
      _selectedStopIndex = nextIdx;
      _selectedStop = nextStop;
    });
    if (nextStop != null) {
      unawaited(_warmUpApproachingForStop(nextStop));
    }
  }

  void _pickStop(List<MotasStop> stops, int idx) {
    if (idx < 0 || idx >= stops.length) return;
    final stop = stops[idx];
    final changed = _selectedStop?.id != stop.id;
    final preload = TransportPreloadService.instance;
    final hasPrewarmed = preload.prewarmedStopId == stop.id && preload.liveUpdatedAt != null;
    setState(() {
      _liveReload++;
      if (hasPrewarmed) {
        _liveArrivals = preload.liveArrivals;
        _liveVehiclesByVariant = preload.liveVehiclesByVariant;
        _liveUpdatedAt = preload.liveUpdatedAt;
        _refreshingLive = false;
      } else {
        if (changed) {
          _liveUpdatedAt = null;
          _liveArrivals = const [];
          _liveVehiclesByVariant = const {};
        }
        _armLiveRefresh();
      }
      _selectedStopIndex = idx;
      _selectedStop = stop;
    });
    if (!hasPrewarmed && MotasDirectApi.hasArrivalsTemplate) {
      unawaited(() async {
        final direct = await MotasDirectApi.fetchArrivals(stop.id);
        if (!mounted || _selectedStop?.id != stop.id || direct == null) return;
        _liveTimeoutTimer?.cancel();
        setState(() {
          _refreshingLive = false;
          _liveUpdatedAt = DateTime.now();
          _liveArrivals = direct;
        });
      }());
    }
    unawaited(_warmUpApproachingForStop(stop));
  }

  Future<void> _warmUpApproachingForStop(MotasStop stop) async {
    final matching = _approachingLinesForStop(stop)
        .map((l) => l.route.slug)
        .where((s) => s.isNotEmpty && s != 'kampus-ring')
        .toList();
    if (matching.isEmpty) return;
    await MotasLiveService.warmUpSchedules(matching);
    if (mounted) setState(() {});
  }

  Future<void> _resolveUserLocation({bool askPermission = false, bool focusNearest = false}) async {
    if (focusNearest && _myLocation != null) {
      final stops = _activeSchedule?.stopsForDirection(_isReturnDirection) ?? const <MotasStop>[];
      final nearest = TransportPreloadService.findNearestStop(_myLocation!, stops);
      if (nearest != null) {
        _pickStop(stops, nearest.index);
        toast(
          context,
          AppI18n.t(
            context,
            'En yakın durak: ${nearest.stop.cleanName} (~${nearest.meters.round()} m)',
            'Nearest stop: ${nearest.stop.cleanName} (~${nearest.meters.round()} m)',
          ),
        );
      }
      // Arka planda taze GPS konumunu sessizce güncelle
      focusNearest = false;
    }
    if (_locating) return;
    if (mounted && _myLocation == null) setState(() => _locating = true);
    LatLng? found;
    try {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        var st = await GsbWifiService.check();
        if (askPermission && st.permissionMissing) {
          final granted = await GsbWifiService.requestLocationPermission();
          if (granted) st = await GsbWifiService.check();
        }
        if (st.lat != null && st.lng != null) {
          found = LatLng(st.lat!, st.lng!);
        } else if (askPermission && mounted) {
          if (st.locationServiceDisabled) {
            toast(context, AppI18n.t(context, 'Cihaz konumu (GPS) kapalı; ayarlardan açabilirsin.', 'Location (GPS) is disabled.'));
          } else if (st.permissionMissing) {
            toast(context, AppI18n.t(context, 'Konum izni verilmedi.', 'Location permission denied.'));
          }
        }
      }
      if (found == null) {
        final me = ref.read(meProvider);
        if (me.registeredLat != null && me.registeredLng != null) {
          found = LatLng(me.registeredLat!, me.registeredLng!);
        } else if (me.dormitoryId != null) {
          final dorm = ref.read(dormMapProvider)[me.dormitoryId!];
          if (dorm?.lat != null && dorm?.lng != null) {
            found = LatLng(dorm!.lat!, dorm.lng!);
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;
    if (found != null) {
      TransportPreloadService.instance.userLocation = found;
    }
    setState(() {
      if (found != null) _myLocation = found;
      _locating = false;
    });

    if ((focusNearest || _selectedStop == null) && _myLocation != null) {
      final stops = _activeSchedule?.stopsForDirection(_isReturnDirection) ?? const <MotasStop>[];
      final nearest = TransportPreloadService.findNearestStop(_myLocation!, stops);
      if (nearest != null) {
        _pickStop(stops, nearest.index);
        if (focusNearest) {
          toast(
            context,
            AppI18n.t(
              context,
              'En yakın durak: ${nearest.stop.cleanName} (~${nearest.meters.round()} m)',
              'Nearest stop: ${nearest.stop.cleanName} (~${nearest.meters.round()} m)',
            ),
          );
        }
      }
    }
  }

  bool _isFavorite(MotasStop stop) => _favStops.any((f) => f.id == stop.id);

  Future<void> _toggleFavorite(MotasStop stop) async {
    final exists = _isFavorite(stop);
    if (exists) {
      await _persistFavorites(_favStops.where((f) => f.id != stop.id).toList());
      if (mounted) toast(context, AppI18n.t(context, 'Durak favorilerden kaldırıldı.', 'Stop removed from favorites.'));
    } else {
      final added = _SavedFavStop(
        id: stop.id,
        name: stop.name,
        lat: stop.lat,
        lng: stop.lng,
        routeSlug: _selectedRoute.slug,
        routeCode: _selectedRoute.code,
      );
      await _persistFavorites([added, ..._favStops]);
      if (mounted) toast(context, AppI18n.t(context, '${stop.cleanName} favorilere eklendi.', '${stop.cleanName} added to favorites.'));
    }
  }

  ({int index, int total, bool isReturn})? _matchStopInSchedule(MotasLiveSchedule sched, MotasStop stop) {
    final depIdx = sched.stops.indexWhere((s) => s.id == stop.id);
    if (depIdx >= 0) {
      return (index: depIdx, total: sched.stops.length, isReturn: false);
    }
    final retIdx = sched.returnStops.indexWhere((s) => s.id == stop.id);
    if (retIdx >= 0) {
      return (index: retIdx, total: sched.returnStops.length, isReturn: true);
    }

    var bestIdx = -1;
    var bestTotal = 0;
    var bestReturn = false;
    var bestDist = 999.0;

    void scan(List<MotasStop> list, bool isReturn) {
      for (var i = 0; i < list.length; i++) {
        final dLat = list[i].lat - stop.lat;
        final dLng = list[i].lng - stop.lng;
        final dist = math.sqrt(dLat * dLat + dLng * dLng);
        if (dist < 0.0032 && dist < bestDist) {
          bestDist = dist;
          bestIdx = i;
          bestTotal = list.length;
          bestReturn = isReturn;
        }
      }
    }

    scan(sched.stops, false);
    scan(sched.returnStops, true);
    if (bestIdx < 0) return null;
    return (index: bestIdx, total: bestTotal, isReturn: bestReturn);
  }

  /// Seçili duraktan veya ~300 m yakınından (gidiş veya dönüş) geçen tüm bilinen hatları bulur.
  List<_ApproachingLine> _approachingLinesForStop(MotasStop stop) {
    final result = <_ApproachingLine>[];
    final seenSlugs = <String>{};

    // Önce aktif seçili hattı ekle
    if (_activeSchedule != null) {
      seenSlugs.add(_selectedRoute.slug);
      final activeList = _activeSchedule!.stopsForDirection(_isReturnDirection);
      result.add(_ApproachingLine(
        route: _selectedRoute,
        schedule: _activeSchedule!,
        stopIndex: _selectedStopIndex,
        totalStops: activeList.length,
        isReturn: _isReturnDirection,
      ));
    }

    // Ardından durağın yakınından geçen diğer tüm hatları tara (varsa canlı önbellek öncelikli)
    for (final r in _allRoutes) {
      if (seenSlugs.contains(r.slug)) continue;
      final sched = MotasLiveService.getCachedSchedule(r.slug) ??
          MotasRouteParser.fallbackScheduleForRouteName('${r.code} ${r.name}');
      if (sched == null || (sched.stops.isEmpty && sched.returnStops.isEmpty)) continue;

      final match = _matchStopInSchedule(sched, stop);
      if (match != null) {
        seenSlugs.add(r.slug);
        result.add(_ApproachingLine(
          route: r,
          schedule: sched,
          stopIndex: match.index,
          totalStops: match.total,
          isReturn: match.isReturn,
        ));
      }
    }
    return result;
  }

  Future<void> _openAllStopsSheet() async {
    final stops = _activeSchedule?.stopsForDirection(_isReturnDirection) ?? const <MotasStop>[];
    if (stops.isEmpty) return;
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _StopsPickerSheet(
        routeCode: _selectedRoute.code,
        stops: stops,
        selectedIndex: _selectedStopIndex,
      ),
    );
    if (picked != null && picked >= 0 && picked < stops.length) {
      _pickStop(stops, picked);
    }
  }

  Future<void> _openAllRoutesSheet() async {
    final picked = await showModalBottomSheet<MotasRouteSummary>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _RoutesPickerSheet(
        routes: _allRoutes,
        selectedSlug: _selectedRoute.slug,
      ),
    );
    if (picked != null) {
      await _selectRoute(picked);
    }
  }

  void _openLineTimesSheet(_ApproachingLine line) {
    final times = line.schedule.timesForDirection(weekend: _weekend, isReturn: line.isReturn);
    final dirTag = line.schedule.hasReturnStops
        ? (line.isReturn ? ' • ${AppI18n.t(context, 'Dönüş', 'Return')}' : ' • ${AppI18n.t(context, 'Gidiş', 'Outbound')}')
        : '';
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final nowStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final isToday = _weekend == (now.weekday >= 6);
    final next = isToday ? times.where((t) => t.compareTo(nowStr) >= 0).firstOrNull : null;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        maxChildSize: 0.85,
        builder: (_, sc) => ListView(controller: sc, padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(8)),
              child: Text(line.route.code, style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                line.route.name,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
          ]),
          const SizedBox(height: 8),
          Text(
            (_weekend
                    ? AppI18n.t(context, 'Hafta Sonu Kalkış Saatleri', 'Weekend Departures')
                    : AppI18n.t(context, 'Hafta İçi Kalkış Saatleri', 'Weekday Departures')) +
                dirTag,
            style: TextStyle(fontSize: 12.5, color: mutedTextColor(context), fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in times)
              Chip(
                label: Text(t, style: const TextStyle(fontSize: 12)),
                visualDensity: VisualDensity.compact,
                backgroundColor: t == next ? scheme.primary : null,
                labelStyle: TextStyle(
                  color: t == next ? scheme.onPrimary : null,
                  fontWeight: t == next ? FontWeight.w700 : null,
                ),
              ),
          ]),
        ]),
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerBase = Color.lerp(
      ref.watch(appearanceProvider).seedColor,
      Colors.black,
      isDark ? 0.22 : 0.0,
    )!;

    final q = _searchCtrl.text.trim().toLowerCase();
    final matchingRoutes = q.isEmpty
        ? const <MotasRouteSummary>[]
        : _allRoutes
            .where((r) => r.code.toLowerCase().contains(q) || r.name.toLowerCase().contains(q))
            .take(10)
            .toList();

    final stops = _activeSchedule?.stopsForDirection(_isReturnDirection) ?? const <MotasStop>[];
    final hasReturnStops = _activeSchedule?.hasReturnStops ?? false;
    final matchingStops = q.isEmpty
        ? const <(int, MotasStop)>[]
        : [
            for (var i = 0; i < stops.length; i++)
              if (stops[i].name.toLowerCase().contains(q)) (i, stops[i]),
          ].take(8).toList();

    final approaching = _selectedStop == null ? const <_ApproachingLine>[] : _approachingLinesForStop(_selectedStop!);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _refreshCurrentView,
        child: CustomScrollView(
        slivers: [
          // 1. Login ekranıyla uyumlu dalgalı desenli başlık + arama
          SliverToBoxAdapter(
            child: _TransportWaveHeader(
              headerBase: headerBase,
              weekend: _weekend,
              onToggleWeekend: (w) => setState(() => _weekend = w),
              searchController: _searchCtrl,
              onSearchChanged: (_) => setState(() {}),
              onClearSearch: () {
                _searchCtrl.clear();
                setState(() {});
              },
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            sliver: SliverToBoxAdapter(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                // 2. Arama sonuçları (Hat veya Durak)
                if (q.isNotEmpty) ...[
                  _UnifiedSearchResultsCard(
                    query: q,
                    routes: matchingRoutes,
                    stops: matchingStops,
                    onPickRoute: (r) {
                      _searchCtrl.clear();
                      FocusScope.of(context).unfocus();
                      _selectRoute(r);
                    },
                    onPickStop: (idx) {
                      _searchCtrl.clear();
                      FocusScope.of(context).unfocus();
                      _pickStop(stops, idx);
                    },
                  ),
                  const SizedBox(height: 12),
                ],

                // 3. FAVORİ DURAKLARIM (Her zaman üstte; kullanıcı favorilemediyse temiz yönlendirme)
                _FavoriteStopsSection(
                  favorites: _favStops,
                  selectedStopId: _selectedStop?.id,
                  onTapFavorite: (fav) {
                    final route = _allRoutes.firstWhere(
                      (r) => r.slug == fav.routeSlug,
                      orElse: () => _selectedRoute,
                    );
                    _selectRoute(route, selectStopId: fav.id);
                  },
                  onRemoveFavorite: (fav) => _persistFavorites(_favStops.where((f) => f.id != fav.id).toList()),
                ),
                const SizedBox(height: 12),

                // 4. Hat Seç & Durak Seç Üst Çubuğu
                Row(children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _openAllRoutesSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(
                          _selectedRoute.code,
                          style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                        const SizedBox(width: 2),
                        Icon(Icons.arrow_drop_down_rounded, color: scheme.onPrimary, size: 18),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        _selectedRoute.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      Text(
                        hasReturnStops
                            ? '${stops.length} ${AppI18n.t(context, _isReturnDirection ? 'dönüş durağı' : 'gidiş durağı', _isReturnDirection ? 'return stops' : 'outbound stops')} • ${AppI18n.t(context, 'Toplam ${_activeSchedule!.totalStopCount} durak', 'Total ${_activeSchedule!.totalStopCount} stops')}'
                            : '${stops.length} ${AppI18n.t(context, 'durak • Haritadan durağını seç', 'stops • Pick your stop on map')}',
                        style: TextStyle(fontSize: 11.3, color: muted),
                      ),
                    ]),
                  ),
                  if (stops.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: _openAllStopsSheet,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      ),
                      icon: const Icon(Icons.location_searching_rounded, size: 15),
                      label: Text(AppI18n.t(context, 'Durak Seç', 'Stops'), style: const TextStyle(fontSize: 12)),
                    ),
                ]),
                if (hasReturnStops) ...[
                  const SizedBox(height: 8),
                  _DirectionToggleBar(
                    isReturn: _isReturnDirection,
                    outboundCount: _activeSchedule!.stops.length,
                    returnCount: _activeSchedule!.returnStops.length,
                    onChanged: _switchDirection,
                  ),
                ],
                const SizedBox(height: 10),

                // 5. İnteraktif Harita (yakınlaştırılabilir, tüm duraklar nokta olarak)
                _InteractiveRouteMapCard(
                  stops: stops,
                  selectedIndex: _selectedStopIndex,
                  isReturn: _isReturnDirection,
                  loading: _loadingRoute,
                  userLocation: _myLocation,
                  locating: _locating,
                  onLocateMe: () => _resolveUserLocation(askPermission: true, focusNearest: true),
                  onTapStop: (idx) => _pickStop(stops, idx),
                ),
                const SizedBox(height: 12),

                // 6. Seçili Durağa Yaklaşan TÜM Hatlar & Favorile Kartı
                if (_selectedStop != null) ...[
                  _SelectedStopApproachingCard(
                    stop: _selectedStop!,
                    stopIndex: _selectedStopIndex,
                    totalStops: stops.length,
                    approaching: approaching,
                    weekend: _weekend,
                    isFavorite: _isFavorite(_selectedStop!),
                    onToggleFavorite: () => _toggleFavorite(_selectedStop!),
                    onOpenDirections: () => _openUrl(
                      'https://www.google.com/maps/search/?api=1&query=${_selectedStop!.lat},${_selectedStop!.lng}',
                    ),
                    onTapLine: _openLineTimesSheet,
                    onRefresh: _refreshCurrentView,
                    refreshing: _loadingRoute || _refreshingLive,
                    isOnline: _isOnline,
                    allRoutes: _allRoutes,
                    liveArrivals: _liveArrivals,
                    liveVehiclesByVariant: _liveVehiclesByVariant,
                    liveUpdatedAt: _liveUpdatedAt,
                  ),
                  const SizedBox(height: 12),
                ],

                // 7. Otomatik Canlı Araç Takibi (Seçili hat & durakla otomatik yüklenir)
                MotasLiveGpsCard(
                  key: const ValueKey('transport-live-gps'),
                  reloadToken: _liveReload,
                  routeCode: _selectedRoute.code,
                  stopId: _selectedStop?.id,
                  stopName: _selectedStop?.cleanName,
                  onOpenExternal: (uri) => _openUrl(uri.toString()),
                  onLiveData: (arrivals, vehiclesByVariant) {
                    if (!mounted) return;
                    _liveTimeoutTimer?.cancel();
                    _connectivityTimer?.cancel();
                    final stopId = _selectedStop?.id;
                    if (stopId != null && stopId.isNotEmpty) {
                      TransportPreloadService.instance.saveLiveData(
                        stopId: stopId,
                        arrivals: arrivals,
                        vehiclesByVariant: vehiclesByVariant,
                      );
                    }
                    setState(() {
                      _isOnline = true;
                      _refreshingLive = false;
                      _liveUpdatedAt = DateTime.now();
                      _liveArrivals = arrivals;
                      _liveVehiclesByVariant = vehiclesByVariant;
                    });
                  },
                ),
              ]),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _FavoriteStopsSection extends StatelessWidget {
  const _FavoriteStopsSection({
    required this.favorites,
    required this.selectedStopId,
    required this.onTapFavorite,
    required this.onRemoveFavorite,
  });

  final List<_SavedFavStop> favorites;
  final String? selectedStopId;
  final ValueChanged<_SavedFavStop> onTapFavorite;
  final ValueChanged<_SavedFavStop> onRemoveFavorite;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        const Icon(Icons.star_rounded, size: 16, color: Color(0xFFD59D5D)),
        const SizedBox(width: 6),
        Text(
          AppI18n.t(context, 'FAVORİ DURAKLARIM', 'MY FAVORITE STOPS'),
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: muted),
        ),
      ]),
      const SizedBox(height: 6),
      if (favorites.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Row(children: [
            Icon(Icons.touch_app_outlined, size: 18, color: scheme.primary),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                AppI18n.t(
                  context,
                  'Haritadan bulunduğun durağı seçip ★ ile favorile; sonraki girişlerinde tek dokunuşla buradan aç.',
                  'Pick your stop on the map and tap ★ to pin it here for 1-tap access.',
                ),
                style: TextStyle(fontSize: 12, color: muted, height: 1.35),
              ),
            ),
          ]),
        )
      else
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final fav in favorites) ...[
              InputChip(
                avatar: const Icon(Icons.star_rounded, size: 16, color: Color(0xFFD59D5D)),
                label: Text('${fav.routeCode} • ${fav.cleanName}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                selected: fav.id == selectedStopId,
                onPressed: () => onTapFavorite(fav),
                onDeleted: () => onRemoveFavorite(fav),
                deleteIcon: const Icon(Icons.close_rounded, size: 15),
              ),
              const SizedBox(width: 6),
            ],
          ]),
        ),
    ]);
  }
}

class _TransportWaveHeader extends StatelessWidget {
  const _TransportWaveHeader({
    required this.headerBase,
    required this.weekend,
    required this.onToggleWeekend,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
  });

  final Color headerBase;
  final bool weekend;
  final ValueChanged<bool> onToggleWeekend;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 190 + topPad,
      child: Stack(children: [
        Positioned.fill(
          child: ClipPath(
            clipper: _BackWaveClipper(),
            child: Container(color: headerBase.withValues(alpha: 0.28)),
          ),
        ),
        Positioned.fill(
          bottom: 10,
          child: ClipPath(
            clipper: _WaveHeaderClipper(),
            child: Container(
              padding: EdgeInsets.fromLTRB(12, topPad + 8, 16, 28),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [headerBase, Color.lerp(headerBase, Colors.black, 0.16)!],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Text(
                      AppI18n.t(context, 'Ulaşım & Duraklar', 'Transit & Stops'),
                      style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      _HeaderTogglePill(
                        label: AppI18n.t(context, 'H. İçi', 'Wkday'),
                        active: !weekend,
                        onTap: () => onToggleWeekend(false),
                      ),
                      _HeaderTogglePill(
                        label: AppI18n.t(context, 'H. Sonu', 'Wkend'),
                        active: weekend,
                        onTap: () => onToggleWeekend(true),
                      ),
                    ]),
                  ),
                ]),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: TextField(
                      controller: searchController,
                      onChanged: onSearchChanged,
                      style: const TextStyle(color: AppColors.lightInk, fontSize: 13.5, fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary, size: 20),
                        hintText: AppI18n.t(context, 'Hat (17B, 80) veya durak adı ara...', 'Search route (17B, 80) or stop...'),
                        hintStyle: const TextStyle(color: AppColors.lightMuted, fontSize: 13),
                        suffixIcon: searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.lightMuted),
                                onPressed: onClearSearch,
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _HeaderTogglePill extends StatelessWidget {
  const _HeaderTogglePill({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: active ? AppColors.primary : Colors.white,
            ),
          ),
        ),
      );
}

class _UnifiedSearchResultsCard extends StatelessWidget {
  const _UnifiedSearchResultsCard({
    required this.query,
    required this.routes,
    required this.stops,
    required this.onPickRoute,
    required this.onPickStop,
  });

  final String query;
  final List<MotasRouteSummary> routes;
  final List<(int, MotasStop)> stops;
  final ValueChanged<MotasRouteSummary> onPickRoute;
  final ValueChanged<int> onPickStop;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    return AuraCard(
      tint: scheme.primary,
      variant: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 16, 0, 6),
        child: (routes.isEmpty && stops.isEmpty)
            ? Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  AppI18n.t(context, '"$query" için hat veya durak bulunamadı.', 'No route or stop found for "$query".'),
                  style: TextStyle(fontSize: 13, color: muted),
                ),
              )
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if (routes.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
                    child: Text(AppI18n.t(context, 'HATLAR', 'ROUTES'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: muted)),
                  ),
                  for (final r in routes)
                    ListTile(
                      dense: true,
                      leading: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(r.code, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: scheme.primary)),
                      ),
                      title: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                      onTap: () => onPickRoute(r),
                    ),
                ],
                if (stops.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 2),
                    child: Text(AppI18n.t(context, 'DURAKLAR', 'STOPS'), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: muted)),
                  ),
                  for (final (idx, s) in stops)
                    ListTile(
                      dense: true,
                      leading: Icon(Icons.location_on_outlined, size: 19, color: scheme.primary),
                      title: Text(s.cleanName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text('Kod: ${s.id}', style: const TextStyle(fontSize: 11)),
                      onTap: () => onPickStop(idx),
                    ),
                ],
              ]),
      ),
    );
  }
}

class _InteractiveRouteMapCard extends StatefulWidget {
  const _InteractiveRouteMapCard({
    required this.stops,
    required this.selectedIndex,
    required this.isReturn,
    required this.loading,
    required this.userLocation,
    required this.locating,
    required this.onLocateMe,
    required this.onTapStop,
  });

  final List<MotasStop> stops;
  final int selectedIndex;
  final bool isReturn;
  final bool loading;
  final LatLng? userLocation;
  final bool locating;
  final VoidCallback onLocateMe;
  final ValueChanged<int> onTapStop;

  @override
  State<_InteractiveRouteMapCard> createState() => _InteractiveRouteMapCardState();
}

class _InteractiveRouteMapCardState extends State<_InteractiveRouteMapCard> {
  final MapController _mapController = MapController();

  LatLng _initialCenter() {
    if (widget.stops.isNotEmpty) {
      final idx = widget.selectedIndex >= 0
          ? widget.selectedIndex.clamp(0, widget.stops.length - 1)
          : (widget.stops.length ~/ 2);
      return LatLng(widget.stops[idx].lat, widget.stops[idx].lng);
    }
    return const LatLng(38.3450, 38.3350);
  }

  @override
  void didUpdateWidget(covariant _InteractiveRouteMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.stops.isNotEmpty &&
        (oldWidget.stops != widget.stops ||
            (oldWidget.selectedIndex != widget.selectedIndex && widget.selectedIndex >= 0))) {
      final idx = widget.selectedIndex >= 0
          ? widget.selectedIndex.clamp(0, widget.stops.length - 1)
          : (widget.stops.length ~/ 2);
      final target = LatLng(widget.stops[idx].lat, widget.stops[idx].lng);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final nextZoom = widget.selectedIndex >= 0
            ? math.max(_mapController.camera.zoom, 16.5)
            : (oldWidget.stops != widget.stops ? 14.5 : _mapController.camera.zoom);
        _mapController.move(target, nextZoom);
      });
    }
  }

  int? _nearestStopIndex(LatLng tapped) {
    if (widget.stops.isEmpty) return null;
    var bestIdx = 0;
    var bestDist = double.infinity;
    for (var i = 0; i < widget.stops.length; i++) {
      final dLat = widget.stops[i].lat - tapped.latitude;
      final dLng = widget.stops[i].lng - tapped.longitude;
      final d = dLat * dLat + dLng * dLng;
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final routeColor = isDark ? const Color(0xFF39B98A) : const Color(0xFF158E63);
    final polyPoints = [for (final s in widget.stops) LatLng(s.lat, s.lng)];

    final selectedStop = (widget.selectedIndex >= 0 && widget.selectedIndex < widget.stops.length)
        ? widget.stops[widget.selectedIndex]
        : null;
    final selectedLatLng = selectedStop != null ? LatLng(selectedStop.lat, selectedStop.lng) : null;
    final walkMeters = (widget.userLocation != null && selectedLatLng != null)
        ? const Distance().as(LengthUnit.Meter, widget.userLocation!, selectedLatLng).round()
        : null;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 270,
        child: Stack(children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter(),
              initialZoom: selectedStop != null ? 16.5 : (widget.stops.isNotEmpty ? 14.5 : 12.2),
              minZoom: 10.5,
              maxZoom: 19.0,
              onTap: (_, latLng) {
                final idx = _nearestStopIndex(latLng);
                if (idx != null) widget.onTapStop(idx);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'tr.gov.cepteyurt',
                retinaMode: RetinaMode.isHighDensity(context),
              ),
              if (polyPoints.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: polyPoints,
                      color: routeColor,
                      strokeWidth: 4.5,
                    ),
                    if (widget.userLocation != null && selectedLatLng != null)
                      Polyline(
                        points: [widget.userLocation!, selectedLatLng],
                        color: AppColors.info,
                        strokeWidth: 3.0,
                        pattern: StrokePattern.dashed(segments: const [8, 6]),
                      ),
                  ],
                ),
              if (widget.stops.isNotEmpty || widget.userLocation != null)
                MarkerLayer(
                  markers: [
                    for (var i = 0; i < widget.stops.length; i++)
                      Marker(
                        point: LatLng(widget.stops[i].lat, widget.stops[i].lng),
                        width: i == widget.selectedIndex ? 30 : 16,
                        height: i == widget.selectedIndex ? 30 : 16,
                        child: GestureDetector(
                          onTap: () => widget.onTapStop(i),
                          child: Container(
                            decoration: BoxDecoration(
                              color: i == widget.selectedIndex ? scheme.primary : routeColor,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: i == widget.selectedIndex ? 3 : 2),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.28),
                                  blurRadius: i == widget.selectedIndex ? 6 : 3,
                                ),
                              ],
                            ),
                            child: i == widget.selectedIndex
                                ? Icon(Icons.directions_bus_rounded, size: 15, color: scheme.onPrimary)
                                : null,
                          ),
                        ),
                      ),
                    if (widget.userLocation != null)
                      Marker(
                        point: widget.userLocation!,
                        width: 34,
                        height: 34,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.info.withValues(alpha: 0.22),
                          ),
                          alignment: Alignment.center,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.info,
                              border: Border.all(color: Colors.white, width: 2.5),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.info.withValues(alpha: 0.45),
                                  blurRadius: 6,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          if (selectedStop != null)
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: scheme.surface.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: subtleBorderColor(context)),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 6),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      widget.isReturn ? Icons.u_turn_left_rounded : Icons.arrow_forward_rounded,
                      size: 14,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      widget.isReturn
                          ? AppI18n.t(context, 'Dönüş', 'Return')
                          : AppI18n.t(context, 'Gidiş', 'Outbound'),
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: scheme.primary),
                    ),
                    if (walkMeters != null)
                      Text(' • ~$walkMeters m', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: scheme.onSurface)),
                  ],
                ),
              ),
            ),
          Positioned(
            right: 10,
            bottom: 10,
            child: Material(
              color: scheme.surface.withValues(alpha: 0.94),
              elevation: 2,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: widget.locating ? null : widget.onLocateMe,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (widget.locating)
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
                      )
                    else
                      Icon(Icons.my_location_rounded, size: 15, color: AppColors.info),
                    const SizedBox(width: 5),
                    Text(
                      AppI18n.t(context, 'En Yakın', 'Nearest'),
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: scheme.onSurface),
                    ),
                  ]),
                ),
              ),
            ),
          ),
          if (widget.loading)
            const Positioned.fill(
              child: IgnorePointer(child: Center(child: CircularProgressIndicator())),
            ),
          if (widget.stops.isEmpty && !widget.loading)
            Positioned(
              left: 12,
              right: 12,
              top: 52,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: scheme.surface.withValues(alpha: 0.94),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    kIsWeb
                        ? AppI18n.t(context, 'Bu hattın canlı durakları Android uygulamasında MOTAŞ’tan anlık çekilir.', 'Live stops for this route are fetched on Android.')
                        : AppI18n.t(context, 'Bu hat için durak koordinatı bulunamadı.', 'No stop coordinates for this line.'),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: scheme.onSurface),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 10,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                AppI18n.t(context, 'Haritada dokunarak en yakın durağı seç', 'Tap map to snap to nearest stop'),
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: scheme.onSurface),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _SelectedStopApproachingCard extends StatelessWidget {
  const _SelectedStopApproachingCard({
    required this.stop,
    required this.stopIndex,
    required this.totalStops,
    required this.approaching,
    required this.weekend,
    required this.isFavorite,
    required this.onToggleFavorite,
    required this.onOpenDirections,
    required this.onTapLine,
    required this.allRoutes,
    required this.liveArrivals,
    required this.liveVehiclesByVariant,
    this.onRefresh,
    this.refreshing = false,
    this.isOnline = true,
    this.liveUpdatedAt,
  });

  final MotasStop stop;
  final int stopIndex;
  final int totalStops;
  final List<_ApproachingLine> approaching;
  final bool weekend;
  final bool isFavorite;
  final VoidCallback onToggleFavorite;
  final VoidCallback onOpenDirections;
  final ValueChanged<_ApproachingLine> onTapLine;
  final List<MotasRouteSummary> allRoutes;
  final List<MotasArrival> liveArrivals;
  final Map<String, List<MotasVehicle>> liveVehiclesByVariant;
  final VoidCallback? onRefresh;
  final bool refreshing;
  final bool isOnline;
  final DateTime? liveUpdatedAt;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final successColor = isDark ? const Color(0xFF5FC29A) : AppColors.success;
    final now = DateTime.now();
    final isToday = weekend == (now.weekday >= 6);

    final knownCodes = {
      for (final l in approaching) l.route.code.trim().toUpperCase(),
    };
    final allLiveVehicles = liveVehiclesByVariant.values.expand((e) => e).toList();
    final extraByCode = <String, MotasArrival>{};
    for (final a in liveArrivals) {
      final code = a.routeCode.trim().toUpperCase();
      if (code.isEmpty || knownCodes.contains(code)) continue;
      final prev = extraByCode[code];
      if (prev == null || _liveEtaSortKey(a) < _liveEtaSortKey(prev)) {
        extraByCode[code] = a;
      }
    }
    final extraArrivals = extraByCode.values.toList()
      ..sort((a, b) => _liveEtaSortKey(a).compareTo(_liveEtaSortKey(b)));
    final routeByCode = {
      for (final r in allRoutes) r.code.trim().toUpperCase(): r,
    };

    return AuraCard(
      tint: scheme.primary,
      variant: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.hail_rounded, color: scheme.primary, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(stop.cleanName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                Text(
                  '${AppI18n.t(context, 'Durak', 'Stop')} ${stopIndex + 1}/$totalStops • ${AppI18n.t(context, 'Kod', 'ID')}: ${stop.id}',
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ]),
            ),
            IconButton(
              tooltip: AppI18n.t(context, 'Yenile', 'Refresh'),
              visualDensity: VisualDensity.compact,
              onPressed: refreshing ? null : onRefresh,
              icon: refreshing
                  ? SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2, color: scheme.primary),
                    )
                  : Icon(Icons.refresh_rounded, color: scheme.primary, size: 21),
            ),
            IconButton(
              tooltip: isFavorite
                  ? AppI18n.t(context, 'Favorilerden kaldır', 'Remove favorite')
                  : AppI18n.t(context, 'Durağı favorile', 'Favorite stop'),
              visualDensity: VisualDensity.compact,
              onPressed: onToggleFavorite,
              icon: Icon(
                isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
                color: isFavorite ? const Color(0xFFD59D5D) : muted,
                size: 24,
              ),
            ),
            IconButton(
              tooltip: AppI18n.t(context, 'Google Haritalar', 'Google Maps'),
              visualDensity: VisualDensity.compact,
              onPressed: onOpenDirections,
              icon: Icon(Icons.directions_outlined, color: scheme.primary, size: 21),
            ),
          ]),
          const SizedBox(height: 10),
          const Divider(height: 1),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: Text(
                AppI18n.t(context, 'BU DURAĞA YAKLAŞAN HATLAR', 'APPROACHING LINES AT THIS STOP'),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: muted),
              ),
            ),
            if (liveUpdatedAt != null)
              Text(
                '${liveUpdatedAt!.hour.toString().padLeft(2, '0')}:${liveUpdatedAt!.minute.toString().padLeft(2, '0')}',
                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: successColor),
              ),
          ]),
          const SizedBox(height: 8),
          if (!isOnline)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.wifi_off_rounded, color: AppColors.danger, size: 30),
                  const SizedBox(height: 8),
                  Text(
                    AppI18n.t(
                      context,
                      'İnternet bağlantınızı kontrol edin',
                      'Please check your internet connection',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: AppColors.danger,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppI18n.t(
                      context,
                      'İnternet bağlantısı olmadan sefer ve canlı araç verileri gösterilemez. Bağlantı sağlandığında canlı veriden devam edilir.',
                      'Live bus and schedule data cannot be shown offline. Live updates will resume automatically when connected.',
                    ),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                  if (onRefresh != null) ...[
                    const SizedBox(height: 12),
                    FilledButton.tonalIcon(
                      onPressed: onRefresh,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(AppI18n.t(context, 'Tekrar Dene', 'Try Again')),
                    ),
                  ],
                ],
              ),
            )
          else if (supportsInlineMotasWebView &&
              refreshing &&
              liveArrivals.isEmpty &&
              liveVehiclesByVariant.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 22),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: scheme.primary),
                ),
                const SizedBox(width: 10),
                Text(
                  AppI18n.t(context, 'Canlı veriler alınıyor...', 'Fetching live data...'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: muted),
                ),
              ]),
            )
          else ...[
          ...(() {
            final sorted = [...approaching]..sort((a, b) => _approachingSortKey(
                  a,
                  liveArrivals,
                  weekend: weekend,
                  isToday: isToday,
                  now: now,
                ).compareTo(_approachingSortKey(
                  b,
                  liveArrivals,
                  weekend: weekend,
                  isToday: isToday,
                  now: now,
                )));
            final active = <_ApproachingLine>[];
            for (final line in sorted) {
              if (_approachingSortKey(line, liveArrivals, weekend: weekend, isToday: isToday, now: now) < 999999) {
                active.add(line);
              }
            }
            return [
              for (var i = 0; i < active.length; i++) ...[
                _ApproachingLineRow(
                  line: active[i],
                  liveArrivals: liveArrivals,
                  liveVehiclesByVariant: liveVehiclesByVariant,
                  weekend: weekend,
                  isToday: isToday,
                  now: now,
                  accent: successColor,
                  onTap: () => onTapLine(active[i]),
                ),
                if (i != active.length - 1 || extraArrivals.isNotEmpty || approaching.any((l) => _approachingSortKey(l, liveArrivals, weekend: weekend, isToday: isToday, now: now) >= 999999)) const SizedBox(height: 8),
              ],
            ];
          })(),
          // Tarife listesinde olmayan ama canlı veride gelen hatlar (hat koduna göre tekilleştirilmiş)
          for (var i = 0; i < extraArrivals.length; i++) ...[
            Builder(builder: (context) {
              final a = extraArrivals[i];
              final upper = a.routeCode.trim().toUpperCase();
              final routeSummary = routeByCode[upper];
              final title = a.destination.trim().isNotEmpty
                  ? a.destination.trim()
                  : (routeSummary?.name ?? AppI18n.t(context, 'Hat ${a.routeCode}', 'Route ${a.routeCode}'));
              final matchingVehicles = allLiveVehicles
                  .where((v) => v.routeCode.trim().toUpperCase() == upper)
                  .toList();
              final isPlanned = _isPlannedArrival(a) && matchingVehicles.isEmpty;
              final statusColor = isPlanned ? AppColors.apricot : AppColors.success;
              final detail = _liveDetail(context, a, matchingVehicles);
              final badge = _formatLiveEtaBadge(context, a.minutesText);
              final sched = routeSummary == null
                  ? null
                  : (MotasLiveService.getCachedSchedule(routeSummary.slug) ??
                      MotasRouteParser.fallbackScheduleForRouteName('${routeSummary.code} ${routeSummary.name}'));

              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: (routeSummary != null && sched != null)
                    ? () => onTapLine(_ApproachingLine(
                          route: routeSummary,
                          schedule: sched,
                          stopIndex: 0,
                          totalStops: sched.stops.length,
                        ))
                    : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
                  child: Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        a.routeCode,
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: scheme.primary),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.8, fontWeight: FontWeight.w600),
                        ),
                        Row(children: [
                          Icon(Icons.circle, size: 6, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            isPlanned
                                ? AppI18n.t(context, 'Planlı Sefer', 'Scheduled')
                                : AppI18n.t(context, 'Canlı', 'Live'),
                            style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.w600),
                          ),
                          if (matchingVehicles.isNotEmpty)
                            Text(
                              ' • ${matchingVehicles.length} aktif araç',
                              style: const TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w600),
                            ),
                        ]),
                        if (detail.isNotEmpty)
                          Text(detail, style: TextStyle(fontSize: 10.5, color: muted)),
                      ]),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 8),
                      Pill(badge, color: statusColor),
                    ],
                  ]),
                ),
              );
            }),
            if (i != extraArrivals.length - 1) const SizedBox(height: 8),
          ],
          for (final line in approaching.where(
            (l) => _approachingSortKey(l, liveArrivals, weekend: weekend, isToday: isToday, now: now) >= 999999,
          )) ...[
            const SizedBox(height: 8),
            _ApproachingLineRow(
              line: line,
              liveArrivals: liveArrivals,
              liveVehiclesByVariant: liveVehiclesByVariant,
              weekend: weekend,
              isToday: isToday,
              now: now,
              accent: successColor,
              onTap: () => onTapLine(line),
            ),
          ],
          ],
        ]),
      ),
    );
  }
}

bool _isPlannedArrival(MotasArrival a) =>
    a.plateNumber.trim().toUpperCase() == 'PLAN';

int _liveEtaSortKey(MotasArrival a) {
  final digits = a.minutesText.replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(digits) ?? 9999;
}

String? _formatLiveEtaBadge(BuildContext context, String rawMinutes) {
  final trimmed = rawMinutes.trim();
  if (trimmed.isEmpty) return null;
  final numeric = int.tryParse(trimmed.replaceAll('dk', '').trim());
  if (numeric == 0) return AppI18n.t(context, 'Şimdi', 'Now');
  return trimmed.contains('dk') ? trimmed : '$trimmed dk';
}

@visibleForTesting
int computeApproachingSortMinutes({
  required String routeCode,
  required List<String> times,
  required int stopIndex,
  required int totalStops,
  int? durationMinutes,
  required List<MotasArrival> liveArrivals,
  required bool isToday,
  required DateTime now,
}) {
  final code = routeCode.trim().toUpperCase();
  final matches = liveArrivals
      .where((a) => a.routeCode.trim().toUpperCase() == code)
      .toList()
    ..sort((a, b) => _liveEtaSortKey(a).compareTo(_liveEtaSortKey(b)));
  if (matches.isNotEmpty) {
    return _liveEtaSortKey(matches.first);
  }
  final dur = durationMinutes ?? 25;
  final safeIdx = math.max(0, stopIndex);
  final offsetMin = totalStops > 1 ? ((safeIdx / (totalStops - 1)) * dur).round() : 0;
  for (final t in times) {
    final p = t.split(':');
    if (p.length != 2) continue;
    final dep = DateTime(now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
    final arr = dep.add(Duration(minutes: offsetMin));
    if (!isToday || !arr.isBefore(now)) {
      return math.max(0, arr.difference(now).inMinutes);
    }
  }
  return 999999;
}

int _approachingSortKey(
  _ApproachingLine line,
  List<MotasArrival> liveArrivals, {
  required bool weekend,
  required bool isToday,
  required DateTime now,
}) =>
    computeApproachingSortMinutes(
      routeCode: line.route.code,
      times: line.schedule.timesForDirection(weekend: weekend, isReturn: line.isReturn),
      stopIndex: line.stopIndex,
      totalStops: line.totalStops,
      durationMinutes: line.schedule.durationMinutes,
      liveArrivals: liveArrivals,
      isToday: isToday,
      now: now,
    );

/// Plaka • hız • kalan durak. Hız yalnızca aynı plakalı araçtan alınır.
String _liveDetail(BuildContext context, MotasArrival? arrival, List<MotasVehicle> vehicles) {
  String norm(String p) => p.replaceAll(' ', '').toUpperCase();
  String speed(MotasVehicle v) => AppI18n.t(context, '${v.speed} km/s', '${v.speed} km/h');

  if (arrival == null) {
    if (vehicles.isEmpty) return '';
    final firstPlate = vehicles.first.plateNumber.trim();
    return [
      AppI18n.t(context, '${vehicles.length} aktif araç', '${vehicles.length} active vehicles'),
      if (firstPlate.isNotEmpty) firstPlate,
      speed(vehicles.first),
    ].join(' • ');
  }
  final isPlanned = _isPlannedArrival(arrival);
  final same = isPlanned
      ? null
      : vehicles
          .where((v) => arrival.plateNumber.isNotEmpty && norm(v.plateNumber) == norm(arrival.plateNumber))
          .firstOrNull;
  final stopsText = arrival.remainingStops == null
      ? null
      : (arrival.remainingStops!.trim() == '0'
          ? AppI18n.t(context, 'Durağa yaklaştı', 'Approaching stop')
          : AppI18n.t(context, '${arrival.remainingStops} durak kaldı', '${arrival.remainingStops} stops left'));
  final speedValue = same?.speed ?? (!isPlanned ? arrival.speed : null);
  return [
    if (!isPlanned && arrival.plateNumber.isNotEmpty) arrival.plateNumber,
    if (speedValue != null) AppI18n.t(context, '$speedValue km/s', '$speedValue km/h'),
    ?stopsText,
  ].join(' • ');
}

class _ApproachingLineRow extends StatelessWidget {
  const _ApproachingLineRow({
    required this.line,
    required this.liveArrivals,
    required this.liveVehiclesByVariant,
    required this.weekend,
    required this.isToday,
    required this.now,
    required this.accent,
    required this.onTap,
  });

  final _ApproachingLine line;
  final List<MotasArrival> liveArrivals;
  final Map<String, List<MotasVehicle>> liveVehiclesByVariant;
  final bool weekend;
  final bool isToday;
  final DateTime now;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final times = line.schedule.timesForDirection(weekend: weekend, isReturn: line.isReturn);
    final dur = line.schedule.durationMinutes ?? 25;
    final safeIdx = math.max(0, line.stopIndex);
    final offsetMin = line.totalStops > 1 ? ((safeIdx / (line.totalStops - 1)) * dur).round() : 0;

    DateTime? nextArrival;
    DateTime? secondArrival;
    for (final t in times) {
      final p = t.split(':');
      if (p.length != 2) continue;
      final dep = DateTime(now.year, now.month, now.day, int.parse(p[0]), int.parse(p[1]));
      final arr = dep.add(Duration(minutes: offsetMin));
      if (!isToday || !arr.isBefore(now)) {
        if (nextArrival == null) {
          nextArrival = arr;
        } else {
          secondArrival = arr;
          break;
        }
      }
    }

    String fmtHm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final arrLabel = nextArrival == null ? AppI18n.t(context, 'Bitti', 'Ended') : fmtHm(nextArrival);
    String? etaLabel;
    if (isToday && nextArrival != null) {
      final diff = nextArrival.difference(now);
      etaLabel = diff.inSeconds < 60 ? 'Şimdi' : fmtDuration(diff);
    }
    final isLive = line.schedule.fetchedAt != null;

    final code = line.route.code.trim().toUpperCase();
    final matches = liveArrivals
        .where((a) => a.routeCode.trim().toUpperCase() == code)
        .toList()
      ..sort((a, b) => _liveEtaSortKey(a).compareTo(_liveEtaSortKey(b)));
    final liveArrival = matches.firstOrNull; // bu hattın en yakın aracı
    final routeVehicles = liveVehiclesByVariant.values
        .expand((e) => e)
        .where((v) => v.routeCode.trim().toUpperCase() == code)
        .toList();
    final isPlannedOnly = liveArrival != null && _isPlannedArrival(liveArrival) && routeVehicles.isEmpty;
    final hasLiveGps = (liveArrival != null && !isPlannedOnly) || routeVehicles.isNotEmpty;
    final statusText = isPlannedOnly
        ? AppI18n.t(context, 'Planlı Sefer', 'Scheduled')
        : (hasLiveGps
            ? AppI18n.t(context, 'Canlı', 'Live')
            : (isLive ? 'Canlı MOTAŞ' : 'Tarife'));
    final statusColor = isPlannedOnly
        ? AppColors.apricot
        : (hasLiveGps || isLive ? AppColors.success : muted);
    final liveBadge = _formatLiveEtaBadge(context, liveArrival?.minutesText ?? '');
    final liveBadgeColor = isPlannedOnly ? AppColors.apricot : AppColors.success;
    final detail = _liveDetail(context, liveArrival, routeVehicles);

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              line.route.code,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: scheme.primary),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                line.route.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.8, fontWeight: FontWeight.w600),
              ),
              Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                Icon(
                  Icons.circle,
                  size: 6,
                  color: statusColor,
                ),
                const SizedBox(width: 4),
                Text(
                  statusText,
                  style: TextStyle(fontSize: 10, color: statusColor, fontWeight: FontWeight.w600),
                ),
                if (line.schedule.hasReturnStops)
                  Text(
                    ' • ${line.isReturn ? AppI18n.t(context, 'Dönüş', 'Return') : AppI18n.t(context, 'Gidiş', 'Outbound')}',
                    style: TextStyle(fontSize: 10, color: scheme.primary, fontWeight: FontWeight.w600),
                  ),
                if (liveBadge == null && secondArrival != null) ...[
                  Text(' • Sonraki ${fmtHm(secondArrival)}', style: TextStyle(fontSize: 10, color: muted)),
                ],
                if (routeVehicles.isNotEmpty)
                  Text(
                    ' • ${routeVehicles.length} aktif araç',
                    style: const TextStyle(fontSize: 10, color: AppColors.success, fontWeight: FontWeight.w600),
                  ),
              ]),
              if (detail.isNotEmpty)
                Text(detail, style: TextStyle(fontSize: 10.5, color: muted)),
            ]),
          ),
          const SizedBox(width: 8),
          if (liveBadge != null)
            Pill(liveBadge, color: liveBadgeColor)
          else if (etaLabel != null)
            Pill('$arrLabel • $etaLabel', color: etaLabel == 'Şimdi' ? AppColors.success : accent)
          else
            Text(arrLabel, style: TextStyle(fontSize: 12, color: muted, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _RoutesPickerSheet extends StatefulWidget {
  const _RoutesPickerSheet({required this.routes, required this.selectedSlug});
  final List<MotasRouteSummary> routes;
  final String selectedSlug;

  @override
  State<_RoutesPickerSheet> createState() => _RoutesPickerSheetState();
}

class _RoutesPickerSheetState extends State<_RoutesPickerSheet> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = widget.routes.where((r) {
      if (_filter.isEmpty) return true;
      final q = _filter.toLowerCase();
      return r.code.toLowerCase().contains(q) || r.name.toLowerCase().contains(q);
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.92,
      builder: (_, scrollCtrl) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              '${AppI18n.t(context, 'Hat Seçin', 'Select Route')} (${widget.routes.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 10),
            TextField(
              onChanged: (v) => setState(() => _filter = v.trim()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                hintText: AppI18n.t(context, 'Hat kodu veya güzergâh ara (ör. 2A, 17B)...', 'Search route code or name...'),
              ),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            controller: scrollCtrl,
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final r = filtered[i];
              final selected = r.slug == widget.selectedSlug;
              return ListTile(
                leading: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: selected ? scheme.primary : scheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    r.code,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: selected ? scheme.onPrimary : scheme.primary),
                  ),
                ),
                title: Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500, fontSize: 13)),
                trailing: selected ? Icon(Icons.check_circle_rounded, color: scheme.primary, size: 20) : null,
                onTap: () => Navigator.pop(context, r),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _StopsPickerSheet extends StatefulWidget {
  const _StopsPickerSheet({
    required this.routeCode,
    required this.stops,
    required this.selectedIndex,
  });

  final String routeCode;
  final List<MotasStop> stops;
  final int selectedIndex;

  @override
  State<_StopsPickerSheet> createState() => _StopsPickerSheetState();
}

class _StopsPickerSheetState extends State<_StopsPickerSheet> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = <(int, MotasStop)>[
      for (var i = 0; i < widget.stops.length; i++)
        if (_filter.isEmpty || widget.stops[i].name.toLowerCase().contains(_filter.toLowerCase()))
          (i, widget.stops[i]),
    ];

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      maxChildSize: 0.92,
      builder: (_, scrollCtrl) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(
              '${widget.routeCode} • ${AppI18n.t(context, 'Tüm Duraklar', 'All Stops')} (${widget.stops.length})',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 10),
            TextField(
              onChanged: (v) => setState(() => _filter = v.trim()),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                hintText: AppI18n.t(context, 'Durak adı veya kodu ara...', 'Search stop name or ID...'),
              ),
            ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            controller: scrollCtrl,
            itemCount: filtered.length,
            itemBuilder: (_, i) {
              final (idx, stop) = filtered[i];
              final selected = idx == widget.selectedIndex;
              return ListTile(
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: selected ? scheme.primary : scheme.primary.withValues(alpha: 0.12),
                  child: Text(
                    '${idx + 1}',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: selected ? scheme.onPrimary : scheme.primary),
                  ),
                ),
                title: Text(stop.cleanName, style: TextStyle(fontWeight: selected ? FontWeight.w700 : FontWeight.w500, fontSize: 13.5)),
                subtitle: Text('${AppI18n.t(context, 'Kod', 'ID')}: ${stop.id}', style: const TextStyle(fontSize: 11.5)),
                trailing: selected ? Icon(Icons.check_circle_rounded, color: scheme.primary, size: 20) : null,
                onTap: () => Navigator.pop(context, idx),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _BackWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final p = Path()..lineTo(0, size.height - 14);
    p.quadraticBezierTo(size.width * 0.34, size.height - 32, size.width * 0.68, size.height - 8);
    p.quadraticBezierTo(size.width * 0.88, size.height + 2, size.width, size.height - 16);
    p.lineTo(size.width, 0);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _WaveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final p = Path()..lineTo(0, size.height - 22);
    p.quadraticBezierTo(size.width * 0.28, size.height, size.width * 0.58, size.height - 14);
    p.quadraticBezierTo(size.width * 0.84, size.height - 28, size.width, size.height - 8);
    p.lineTo(size.width, 0);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _DirectionToggleBar extends StatelessWidget {
  const _DirectionToggleBar({
    required this.isReturn,
    required this.outboundCount,
    required this.returnCount,
    required this.onChanged,
  });

  final bool isReturn;
  final int outboundCount;
  final int returnCount;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.45)),
      ),
      child: Row(children: [
        Expanded(
          child: _dirBtn(
            context,
            selected: !isReturn,
            icon: Icons.arrow_forward_rounded,
            label: '${AppI18n.t(context, 'Gidiş', 'Outbound')} ($outboundCount)',
            onTap: () => onChanged(false),
            scheme: scheme,
            muted: muted,
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: _dirBtn(
            context,
            selected: isReturn,
            icon: Icons.arrow_back_rounded,
            label: '${AppI18n.t(context, 'Dönüş', 'Return')} ($returnCount)',
            onTap: () => onChanged(true),
            scheme: scheme,
            muted: muted,
          ),
        ),
      ]),
    );
  }

  Widget _dirBtn(
    BuildContext context, {
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required ColorScheme scheme,
    required Color muted,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 10),
        decoration: BoxDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 15, color: selected ? scheme.onPrimary : muted),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? scheme.onPrimary : muted,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
