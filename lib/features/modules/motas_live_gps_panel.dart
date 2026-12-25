import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';

Uri buildMotasLiveUri({String? routeCode, String? stopId}) {
  final params = <String, String>{};
  final code = routeCode?.trim() ?? '';
  if (code.isNotEmpty && code.toUpperCase() != 'RİNG' && code.toUpperCase() != 'RING') {
    params['route'] = code;
  }
  final stop = stopId?.trim() ?? '';
  if (stop.isNotEmpty) {
    params['stop'] = stop;
  }
  return Uri.https('motas.com.tr', '/ulasim/otobusum-nerede', params.isEmpty ? null : params);
}

bool get supportsInlineMotasWebView =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

const String _motasFetchHookJs = '''
(function() {
  if (window.__motasHookInstalled) return;
  window.__motasHookInstalled = true;

  const originalFetch = window.fetch;
  window.fetch = async function(...args) {
    const response = await originalFetch.apply(this, args);
    try {
      const url = typeof args[0] === 'string' ? args[0] : (args[0]?.url || '');
      if (
        url.includes('live?variant_id=') ||
        url.includes('arrivals?') ||
        url.includes('?_l=') ||
        url.includes('&_l=')
      ) {
        response.clone().text().then(body => {
          if (window.MotasApiChannel) {
            window.MotasApiChannel.postMessage(JSON.stringify({ url: url, body: body }));
          }
        });
      }
    } catch (_) {}
    return response;
  };
})();
''';

class MotasVehicle {
  MotasVehicle({
    required this.id,
    required this.plateNumber,
    required this.routeCode,
    required this.variantId,
    required this.speed,
    required this.latitude,
    required this.longitude,
    required this.hasAirConditioning,
    required this.hasDisabledAccess,
    required this.updatedAt,
  });

  final String id;
  final String plateNumber;
  final String routeCode;
  final int variantId;
  final num speed;
  final double latitude;
  final double longitude;
  final bool hasAirConditioning;
  final bool hasDisabledAccess;
  final DateTime? updatedAt;

  factory MotasVehicle.fromJson(Map<String, dynamic> json) {
    return MotasVehicle(
      id: (json['id'] ?? '').toString(),
      plateNumber: (json['plate_number'] ?? '').toString(),
      routeCode: (json['route_code'] ?? '').toString(),
      variantId: (json['route_variant_id'] as num?)?.toInt() ?? 0,
      speed: (json['speed'] as num?) ?? 0,
      // MOTAŞ /live verisinde enlem ve boylam yer değiştirmiş geliyor.
      latitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      hasAirConditioning: json['has_air_conditioning'] == true,
      hasDisabledAccess: json['has_disabled_access'] == true,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())?.toLocal()
          : null,
    );
  }
}

class MotasArrival {
  MotasArrival({
    required this.routeCode,
    required this.destination,
    required this.minutesText,
    required this.plateNumber,
    this.remainingStops,
  });

  final String routeCode;
  final String destination;
  final String minutesText;
  final String plateNumber;
  final String? remainingStops;

  factory MotasArrival.fromJson(Map<String, dynamic> json) {
    final eta = json['remaining_time_minutes'] ??
        json['minutes'] ??
        json['eta'] ??
        json['arrival_minutes'] ??
        json['remaining_time'] ??
        '';
    return MotasArrival(
      routeCode: (json['route_code'] ?? json['route'] ?? json['line'] ?? '').toString(),
      destination: (json['destination'] ?? json['route_name'] ?? json['title'] ?? '').toString(),
      minutesText: eta.toString(),
      plateNumber: (json['plate_number'] ?? '').toString(),
      remainingStops: json['remaining_stops']?.toString(),
    );
  }
}

class MotasLiveGpsCard extends StatefulWidget {
  const MotasLiveGpsCard({
    super.key,
    required this.routeCode,
    required this.stopId,
    required this.stopName,
    required this.onOpenExternal,
    this.onLiveData,
  });

  final String routeCode;
  final String? stopId;
  final String? stopName;
  final ValueChanged<Uri> onOpenExternal;
  final void Function(List<MotasArrival> arrivals, Map<String, List<MotasVehicle>> vehiclesByVariant)? onLiveData;

  @override
  State<MotasLiveGpsCard> createState() => _MotasLiveGpsCardState();
}

class _MotasLiveGpsCardState extends State<MotasLiveGpsCard> {
  final GlobalKey<_MotasEmbeddedWebViewState> _webKey = GlobalKey();
  final Map<String, List<MotasVehicle>> _vehiclesByVariant = {};
  List<MotasArrival> _arrivals = [];
  String? _detectedRouteName;
  bool _isLoading = true;
  bool _hasError = false;
  Timer? _timeoutTimer;

  List<MotasVehicle> get _allVehicles =>
      _vehiclesByVariant.values.expand((e) => e).toList();

  @override
  void initState() {
    super.initState();
    _startTimeout();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  void _startTimeout() {
    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 12), () {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    });
  }

  void _resetData() {
    _vehiclesByVariant.clear();
    _arrivals = [];
    _detectedRouteName = null;
    _isLoading = true;
    _hasError = false;
  }

  void _reloadData() {
    setState(_resetData);
    _startTimeout();
    _webKey.currentState?.reload();
  }

  void _onApiData(String url, String rawBody) {
    try {
      final decoded = jsonDecode(rawBody);
      final data = decoded['data'];
      if (data == null) return;

      if (url.contains('arrivals?')) {
        List<dynamic> rawList = [];
        if (data is List) {
          rawList = data;
        } else if (data is Map<String, dynamic>) {
          if (data['arrivals'] is List) {
            rawList = data['arrivals'] as List<dynamic>;
          } else if (data['items'] is List) {
            rawList = data['items'] as List<dynamic>;
          }
        }
        final parsedArrivals = rawList
            .whereType<Map<String, dynamic>>()
            .map(MotasArrival.fromJson)
            .toList();
        if (mounted) {
          setState(() {
            _arrivals = parsedArrivals;
            _isLoading = false;
            _hasError = false;
          });
          widget.onLiveData?.call(_arrivals, Map.unmodifiable(_vehiclesByVariant));
        }
        return;
      }

      if (data is! Map<String, dynamic>) return;

      if (data.containsKey('variants') && data.containsKey('full_name')) {
        if (mounted) {
          setState(() {
            _detectedRouteName = data['full_name'].toString();
            _hasError = false;
          });
        }
      } else if (data.containsKey('vehicles') && data.containsKey('variant_id')) {
        final key = '${data['route_code']}_${data['variant_id']}';
        final rawVehicles = data['vehicles'] is List ? data['vehicles'] as List<dynamic> : [];
        final list = rawVehicles
            .whereType<Map<String, dynamic>>()
            .map((v) => MotasVehicle.fromJson(
                {...v, 'route_code': v['route_code'] ?? data['route_code']}))
            .toList();
        if (mounted) {
          setState(() {
            _vehiclesByVariant[key] = list;
            _isLoading = false;
            _hasError = false;
          });
          widget.onLiveData?.call(_arrivals, Map.unmodifiable(_vehiclesByVariant));
        }
      }
    } catch (e) {
      debugPrint('MOTAŞ veri okuma hatası: $e');
    }
  }

  void _onWebError() {
    if (mounted) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
    }
  }

  @override
  void didUpdateWidget(covariant MotasLiveGpsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Durak seçiliyken adres hatta bağlı değil; yalnızca hat değişirse veriyi silme.
    final noStop = (widget.stopId ?? '').trim().isEmpty;
    if (oldWidget.stopId != widget.stopId ||
        (noStop && oldWidget.routeCode != widget.routeCode)) {
      _resetData();
      _startTimeout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final targetUri = widget.stopId != null && widget.stopId!.trim().isNotEmpty
        ? buildMotasLiveUri(stopId: widget.stopId)
        : buildMotasLiveUri(routeCode: widget.routeCode);
    final vehicles = _allVehicles;

    return AuraCard(
      tint: AppColors.info,
      variant: 2,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 18, 10, 10),
          child: Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.gps_fixed_rounded, color: AppColors.success, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(
                      AppI18n.t(context, 'Canlı Araç Takibi', 'Live Vehicle Tracking'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'MOTAŞ',
                      style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: AppColors.success),
                    ),
                  ),
                ]),
                Text(
                  _detectedRouteName ??
                      (widget.stopName != null && widget.stopName!.isNotEmpty
                          ? AppI18n.t(
                              context,
                              '${widget.stopName} • Yaklaşan tüm hatlar',
                              '${widget.stopName} • All approaching lines',
                            )
                          : AppI18n.t(
                              context,
                              '${widget.routeCode} hattı canlı araçlar',
                              'Route ${widget.routeCode} live vehicles',
                            )),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: muted),
                ),
              ]),
            ),
            if (supportsInlineMotasWebView)
              IconButton(
                tooltip: AppI18n.t(context, 'Yenile', 'Refresh'),
                onPressed: _reloadData,
                icon: Icon(Icons.refresh_rounded, size: 19, color: scheme.primary),
              ),
          ]),
        ),
        const Divider(height: 1),
        if (supportsInlineMotasWebView)
          SizedBox(
            height: 360,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: Stack(
                children: [
                  Positioned(
                    width: 1,
                    height: 1,
                    child: Opacity(
                      opacity: 0,
                      child: IgnorePointer(
                        child: _MotasEmbeddedWebView(
                          key: _webKey,
                          uri: targetUri,
                          onApiData: _onApiData,
                          onError: _onWebError,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: _NativeVehicleList(
                      vehicles: vehicles,
                      arrivals: _arrivals,
                      isLoading: _isLoading,
                      hasError: _hasError,
                      onRetry: _reloadData,
                      muted: muted,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          InkWell(
            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
            onTap: () => widget.onOpenExternal(targetUri),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              child: Row(children: [
                Expanded(
                  child: Text(
                    AppI18n.t(
                      context,
                      'Canlı araç takibi mobil uygulamada otomatik yüklenir. Tarayıcıda görüntülemek için dokunun.',
                      'Live vehicle tracking loads automatically in the mobile app. Tap to view in web browser.',
                    ),
                    style: TextStyle(fontSize: 12.2, color: muted, height: 1.4),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.open_in_new_rounded, size: 18, color: scheme.primary),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _NativeVehicleList extends StatelessWidget {
  const _NativeVehicleList({
    required this.vehicles,
    required this.arrivals,
    required this.isLoading,
    required this.hasError,
    required this.onRetry,
    required this.muted,
  });

  final List<MotasVehicle> vehicles;
  final List<MotasArrival> arrivals;
  final bool isLoading;
  final bool hasError;
  final VoidCallback onRetry;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    if (hasError && vehicles.isEmpty && arrivals.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 32, color: AppColors.apricot),
              const SizedBox(height: 10),
              Text(
                AppI18n.t(
                  context,
                  'Canlı veriler yüklenemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.',
                  'Could not load live data. Check your internet connection and try again.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(AppI18n.t(context, 'Tekrar Dene', 'Try Again')),
              ),
            ],
          ),
        ),
      );
    }

    if (isLoading && vehicles.isEmpty && arrivals.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
            const SizedBox(height: 12),
            Text(
              AppI18n.t(
                context,
                'Canlı araç verileri alınıyor...',
                'Fetching live vehicle data...',
              ),
              style: TextStyle(fontSize: 12.5, color: muted),
            ),
          ],
        ),
      );
    }

    if (vehicles.isEmpty && arrivals.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.directions_bus_outlined, size: 32, color: muted),
              const SizedBox(height: 8),
              Text(
                AppI18n.t(
                  context,
                  'Şu an bu hatta/durakta aktif araç verisi bulunamadı.',
                  'No active vehicle data found for this route/stop right now.',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: muted),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(AppI18n.t(context, 'Yenile', 'Refresh')),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 6),
      children: [
        if (arrivals.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
            child: Text(
              AppI18n.t(context, 'Yaklaşan Araçlar', 'Approaching Vehicles'),
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: muted),
            ),
          ),
          ...arrivals.map(
            (a) => ListTile(
              dense: true,
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.success.withValues(alpha: 0.14),
                child: Text(
                  a.routeCode.isNotEmpty ? a.routeCode : '?',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
                ),
              ),
              title: Text(
                a.destination.isNotEmpty
                    ? a.destination
                    : AppI18n.t(context, 'Hat ${a.routeCode}', 'Route ${a.routeCode}'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              subtitle: a.plateNumber.isEmpty && a.remainingStops == null
                  ? null
                  : Text(
                      [
                        if (a.plateNumber.isNotEmpty) a.plateNumber,
                        if (a.remainingStops != null)
                          AppI18n.t(
                            context,
                            '${a.remainingStops} durak kaldı',
                            '${a.remainingStops} stops left',
                          ),
                      ].join(' • '),
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
              trailing: a.minutesText.isNotEmpty
                  ? Text(
                      a.minutesText.contains('dk') ? a.minutesText : '${a.minutesText} dk',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                        color: AppColors.success,
                      ),
                    )
                  : null,
            ),
          ),
          if (vehicles.isNotEmpty) const Divider(height: 12),
        ],
        ...vehicles.map((v) {
          final timeStr = v.updatedAt != null
              ? '${v.updatedAt!.hour.toString().padLeft(2, '0')}:${v.updatedAt!.minute.toString().padLeft(2, '0')}:${v.updatedAt!.second.toString().padLeft(2, '0')}'
              : '--:--';
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.info.withValues(alpha: 0.14),
              child: Text(
                v.routeCode,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
            title: Text(
              v.plateNumber.isNotEmpty
                  ? v.plateNumber
                  : AppI18n.t(context, 'Araç #${v.id}', 'Vehicle #${v.id}'),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            subtitle: Row(
              children: [
                Flexible(
                  child: Text(
                    '${v.latitude.toStringAsFixed(4)}, ${v.longitude.toStringAsFixed(4)} • $timeStr',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: muted),
                  ),
                ),
                if (v.hasAirConditioning) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.ac_unit_rounded, size: 12, color: muted),
                ],
                if (v.hasDisabledAccess) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.accessible_rounded, size: 12, color: muted),
                ],
              ],
            ),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (v.speed > 0 ? AppColors.success : AppColors.apricot)
                    .withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                // Türkçede "km/s" kilometre/saat anlamındadır.
                AppI18n.t(context, '${v.speed} km/s', '${v.speed} km/h'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: v.speed > 0 ? AppColors.success : AppColors.apricot,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _MotasEmbeddedWebView extends StatefulWidget {
  const _MotasEmbeddedWebView({
    super.key,
    required this.uri,
    this.onApiData,
    this.onError,
  });

  final Uri uri;
  final void Function(String url, String body)? onApiData;
  final VoidCallback? onError;

  @override
  State<_MotasEmbeddedWebView> createState() => _MotasEmbeddedWebViewState();
}

class _MotasEmbeddedWebViewState extends State<_MotasEmbeddedWebView> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'MotasApiChannel',
        onMessageReceived: (message) {
          if (widget.onApiData == null) return;
          try {
            final payload = jsonDecode(message.message);
            if (payload is Map<String, dynamic>) {
              widget.onApiData!(
                payload['url']?.toString() ?? '',
                payload['body']?.toString() ?? '',
              );
            }
          } catch (e) {
            debugPrint('MOTAŞ kanal mesajı hatası: $e');
          }
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            _controller.runJavaScript(_motasFetchHookJs);
          },
          onPageFinished: (_) {
            _controller.runJavaScript(_motasFetchHookJs);
          },
          onWebResourceError: (err) {
            if (err.isForMainFrame == true) {
              widget.onError?.call();
            }
          },
        ),
      )
      ..loadRequest(widget.uri);
  }

  @override
  void didUpdateWidget(covariant _MotasEmbeddedWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uri != widget.uri) {
      _controller.loadRequest(widget.uri);
    }
  }

  void reload() {
    _controller.reload();
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(
      controller: _controller,
      gestureRecognizers: {
        Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
      },
    );
  }
}
