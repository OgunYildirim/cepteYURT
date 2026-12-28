import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/http_text_fetcher.dart';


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
      const rawUrl = typeof args[0] === 'string' ? args[0] : (args[0]?.url || '');
      const url = rawUrl ? new URL(rawUrl, window.location.href).href : '';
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
    this.speed,
  });

  final String routeCode;
  final String destination;
  final String minutesText;
  final String plateNumber;
  final String? remainingStops;
  final num? speed;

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
      speed: json['speed'] as num?,
    );
  }
}

/// MOTAŞ canlı `arrivals?` uç noktasını bir kez yakaladıktan sonra WebView beklemeden
/// doğrudan HTTP ile ~300 ms içinde taze varış verisi çeker.
class MotasDirectApi {
  static String? _arrivalsUrlTemplate;

  static bool get hasArrivalsTemplate => _arrivalsUrlTemplate != null;

  static void captureUrl(String url) {
    if (!url.startsWith('http') || !url.contains('arrivals?')) return;
    _arrivalsUrlTemplate = url;
  }

  static Uri? _buildStopArrivalsUri(String stopId) {
    final tpl = _arrivalsUrlTemplate;
    if (tpl == null || stopId.trim().isEmpty) return null;
    final parsed = Uri.tryParse(tpl);
    if (parsed == null) return null;
    final qp = Map<String, String>.from(parsed.queryParameters);
    if (qp.containsKey('stop_id')) {
      qp['stop_id'] = stopId.trim();
    } else if (qp.containsKey('stop')) {
      qp['stop'] = stopId.trim();
    } else {
      qp['stop_id'] = stopId.trim();
    }
    return parsed.replace(queryParameters: qp);
  }

  static Future<List<MotasArrival>?> fetchArrivals(String stopId) async {
    final uri = _buildStopArrivalsUri(stopId);
    if (uri == null) return null;
    try {
      final raw = await fetchHttpText(uri.toString()).timeout(const Duration(seconds: 3));
      final data = jsonDecode(raw)['data'];
      final rawList = data is List ? data : (data is Map ? (data['arrivals'] ?? data['items']) : null);
      if (rawList is! List) return null;
      return rawList.whereType<Map<String, dynamic>>().map(MotasArrival.fromJson).toList();
    } catch (_) {
      return null;
    }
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
    this.reloadToken = 0,
  });

  final String routeCode;
  final String? stopId;
  final String? stopName;
  final ValueChanged<Uri> onOpenExternal;
  final void Function(List<MotasArrival> arrivals, Map<String, List<MotasVehicle>> vehiclesByVariant)? onLiveData;
  final int reloadToken;

  @override
  State<MotasLiveGpsCard> createState() => _MotasLiveGpsCardState();
}

/// Görünür kart çizmez; yalnızca gizli WebView'den gelen veriyi üste iletir.
class _MotasLiveGpsCardState extends State<MotasLiveGpsCard> {
  final Map<String, List<MotasVehicle>> _vehiclesByVariant = {};
  List<MotasArrival> _arrivals = [];

  void _notify() =>
      widget.onLiveData?.call(_arrivals, Map.unmodifiable(_vehiclesByVariant));

  void _onApiData(String url, String rawBody) {
    if (!mounted) return;
    MotasDirectApi.captureUrl(url);
    try {
      final data = jsonDecode(rawBody)['data'];
      if (data == null) return;

      if (url.contains('arrivals?')) {
        final rawList = data is List
            ? data
            : (data is Map ? (data['arrivals'] ?? data['items']) : null);
        if (rawList is! List) return;
        _arrivals = rawList
            .whereType<Map<String, dynamic>>()
            .map(MotasArrival.fromJson)
            .toList();
        _notify();
      } else if (data is Map<String, dynamic> &&
          data['vehicles'] is List &&
          data.containsKey('variant_id')) {
        _vehiclesByVariant['${data['route_code']}_${data['variant_id']}'] =
            (data['vehicles'] as List)
                .whereType<Map<String, dynamic>>()
                .map((v) => MotasVehicle.fromJson(
                    {...v, 'route_code': v['route_code'] ?? data['route_code']}))
                .toList();
        _notify();
      }
    } catch (e) {
      debugPrint('MOTAŞ veri okuma hatası: $e');
    }
  }

  @override
  void didUpdateWidget(covariant MotasLiveGpsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final noStop = (widget.stopId ?? '').trim().isEmpty;
    if (oldWidget.stopId != widget.stopId ||
        (noStop && oldWidget.routeCode != widget.routeCode)) {
      _vehiclesByVariant.clear();
      _arrivals = [];
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!supportsInlineMotasWebView) return const SizedBox.shrink();
    final hasStop = (widget.stopId ?? '').trim().isNotEmpty;
    // WebView'in çalışması için ağaçta kalması gerekir: 1x1 ve görünmez.
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: 1,
        height: 1,
        child: Opacity(
          opacity: 0,
          child: IgnorePointer(
            child: _MotasEmbeddedWebView(
              uri: hasStop
                  ? buildMotasLiveUri(stopId: widget.stopId)
                  : buildMotasLiveUri(routeCode: widget.routeCode),
              reloadToken: widget.reloadToken,
              onApiData: _onApiData,
              onError: () => debugPrint('MOTAŞ sayfası yüklenemedi.'),
            ),
          ),
        ),
      ),
    );
  }
}

class _MotasEmbeddedWebView extends StatefulWidget {
  const _MotasEmbeddedWebView({
    required this.uri,
    this.reloadToken = 0,
    this.onApiData,
    this.onError,
  });

  final Uri uri;
  final int reloadToken;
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
    } else if (oldWidget.reloadToken != widget.reloadToken) {
      _controller.reload();
    }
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
