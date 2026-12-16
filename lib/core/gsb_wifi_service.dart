import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'gsb_portal_dorm_fetcher.dart';

/// Varsayılan GSB / KYK Wi-Fi SSID önek desenleri.
/// Canlı ortamda `app_settings.gsb_allowed_ssids` ile güncellenebilir.
const List<String> defaultGsbSsidPatterns = [
  'GSBWIFI',
  'GSB-WIFI',
  'GSB_WIFI',
  'GSB',
  'KYKWIFI',
  'KYK-WIFI',
  'KYK_WIFI',
];

/// Resmi GSB Wi-Fi yetkilendirme sayfası.
const String gsbPortalUrl = 'https://wifi.gsb.gov.tr/';

/// Malatya ili coğrafi sınır kutusu (Battalgazi, Yeşilyurt, kampüs yurtları ve çevre ilçeler dahil).
const double malatyaMinLat = 37.80;
const double malatyaMaxLat = 39.20;
const double malatyaMinLng = 37.15;
const double malatyaMaxLng = 39.15;

/// Uygulama içi sessiz GSB Wi-Fi bağlantı sonucu.
class GsbSilentConnectResult {
  const GsbSilentConnectResult({
    required this.connected,
    required this.status,
    required this.message,
    this.dormName,
  });

  final bool connected;
  final String status;
  final String message;
  final String? dormName;
}

class GsbWifiStatus {
  const GsbWifiStatus({
    required this.connected,
    required this.message,
    this.ssid,
    this.bssid,
    this.localIp,
    this.gatewayIp,
    this.portalLastActionsDorm,
    this.portalDormName,
    this.portalLocationLabel,
    this.isWifi = false,
    this.isGsbWifi = false,
    this.inMalatya = false,
    this.lat,
    this.lng,
    this.permissionMissing = false,
    this.locationServiceDisabled = false,
    this.isSupportedPlatform = true,
  });

  /// Hem GSB Wi-Fi bağlantısı hem de Malatya konumu doğrulandığında `true`.
  final bool connected;
  final bool isWifi;
  final bool isGsbWifi;
  final bool inMalatya;
  final double? lat;
  final double? lng;
  final bool permissionMissing;
  final bool locationServiceDisabled;
  final bool isSupportedPlatform;
  final String? ssid;
  final String? bssid;
  final String? localIp;
  final String? gatewayIp;
  final String? portalLastActionsDorm;
  final String? portalDormName;
  final String? portalLocationLabel;
  final String message;

  /// Yurt analizinde kullanılacak birleştirilmiş portal metni (kişisel veri içermez).
  String? get portalText {
    final parts = <String>[
      if (portalDormName != null && portalDormName!.trim().isNotEmpty) portalDormName!.trim(),
      if (portalLocationLabel != null && portalLocationLabel!.trim().isNotEmpty) portalLocationLabel!.trim(),
    ];
    return parts.isEmpty ? null : parts.join(' ');
  }
}

/// Öğrenci ilk kaydında cihazın **GSB Wi-Fi** ağına bağlı olduğunu VE **Malatya** sınırları
/// içinde bulunduğunu native Android servisi (`tr.gov.cepteyurt/wifi`) ile kontrol eder.
///
/// Not (güvenlik): İstemci SSID ve konum kontrolü tek başına taklit edilebilir.
/// Canlı ortamda kayıt isteği Supabase Edge Function üzerinden geçirilerek
/// çıkış IP'si `gsb_network_rules.allowed_cidrs` ile sunucuda doğrulanmalıdır.
class GsbWifiService {
  static const _channel = MethodChannel('tr.gov.cepteyurt/wifi');

  static String normalizeSsid(String raw) =>
      raw.trim().replaceAll('"', '').toUpperCase().replaceAll(RegExp(r'[\s\-_]+'), '');

  static bool isAllowedSsid(String? ssid, [List<String> patterns = defaultGsbSsidPatterns]) {
    if (ssid == null || ssid.trim().isEmpty) return false;
    final clean = normalizeSsid(ssid);
    if (clean.isEmpty) return false;
    for (final p in patterns) {
      final normP = normalizeSsid(p);
      if (normP.isNotEmpty && (clean == normP || clean.startsWith(normP))) {
        return true;
      }
    }
    return false;
  }

  static bool isInMalatya(double? lat, double? lng) {
    if (lat == null || lng == null) return false;
    return lat >= malatyaMinLat &&
        lat <= malatyaMaxLat &&
        lng >= malatyaMinLng &&
        lng <= malatyaMaxLng;
  }

  static Future<bool> requestLocationPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final res = await _channel.invokeMethod<bool>('requestLocationPermission');
      return res == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openLocationSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('openLocationSettings');
    } catch (_) {}
  }

  static Future<void> openAppSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('openAppSettings');
    } catch (_) {}
  }

  static Future<void> openWifiSettings() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('openWifiSettings');
    } catch (_) {}
  }

  /// T.C. Kimlik Numarası biçim doğrulaması (11 hane, 0 ile başlayamaz).
  static bool isValidTcKimlikNo(String raw) {
    final clean = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return RegExp(r'^[1-9]\d{10}$').hasMatch(clean);
  }

  static Future<bool> hasPortalCreds() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final res = await _channel.invokeMethod<bool>('hasGsbPortalCreds');
      return res == true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> savePortalCreds({required String tc, required String password}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final res = await _channel.invokeMethod<bool>('saveGsbPortalCreds', {
        'tc': tc.replaceAll(RegExp(r'[^0-9]'), ''),
        'password': password,
      });
      return res == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> clearPortalCreds() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>('clearGsbPortalCreds');
    } catch (_) {}
  }

  static Future<bool> openGsbPortal({required bool autoFill}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final res = await _channel.invokeMethod<bool>('openGsbPortal', {'autoFill': autoFill});
      return res == true;
    } catch (_) {
      return false;
    }
  }

  /// Kullanıcıyı tarayıcıya veya ham portal ekranına göndermeden uygulama içinde
  /// sessizce `https://wifi.gsb.gov.tr/` oturumunu açar ve **Son Hareketler Listesi**nden
  /// `Yurt Adı` bilgisini çeker.
  ///
  /// Not: İsteğe bağlı `tc` ve `password` yalnızca yerel Android köprüsüne iletilir;
  /// hiçbir dış sunucuya (Supabase vb.) gönderilmez ve loglanmaz.
  static Future<GsbSilentConnectResult> connectPortalSilent({
    String? tc,
    String? password,
  }) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final args = <String, dynamic>{};
        if (tc != null && tc.trim().isNotEmpty) args['tc'] = tc.replaceAll(RegExp(r'[^0-9]'), '');
        if (password != null && password.isNotEmpty) args['password'] = password;
        final res = await _channel.invokeMapMethod<String, dynamic>('connectGsbPortalSilent', args);
        return GsbSilentConnectResult(
          connected: res?['connected'] == true,
          status: (res?['status'] as String?) ?? 'error',
          message: (res?['message'] as String?) ?? 'GSB Wi-Fi bağlantı durumu alınamadı.',
          dormName: res?['dormName'] as String?,
        );
      } catch (_) {
        return const GsbSilentConnectResult(
          connected: false,
          status: 'error',
          message: 'GSB Wi-Fi bağlantısı başlatılamadı. Tekrar deneyin.',
        );
      }
    }

    // Android dışı platformlarda tarayıcı açmadan yalnızca mevcut canlı oturumu kontrol et.
    final liveDorm = await fetchGsbLastActionsDormName();
    if (liveDorm != null && liveDorm.isNotEmpty) {
      return GsbSilentConnectResult(
        connected: true,
        status: 'already_connected',
        message: 'GSB Wi-Fi bağlantısı sağlandı.',
        dormName: liveDorm,
      );
    }
    return const GsbSilentConnectResult(
      connected: false,
      status: 'unsupported',
      message: 'Otomatik bağlantı Android cihazlarda GSB Wi-Fi ağı üzerinde çalışır.',
    );
  }

  /// Mevcut canlı `Son Hareketler Listesi` oturumunu tarayıcı açmadan kontrol eder.
  static Future<String?> checkLivePortalDorm() async {
    final live = await fetchGsbLastActionsDormName();
    if (live != null && live.trim().isNotEmpty) return live.trim();
    final meta = await readDetectedDormMeta();
    final stored = meta['portalDormName']?.trim();
    return (stored != null && stored.isNotEmpty) ? stored : null;
  }

  static Future<Map<String, String?>> readDetectedDormMeta() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return const {};
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getDetectedDormMeta');
      return {
        'portalDormName': res?['portalDormName'] as String?,
        'portalLocationLabel': res?['portalLocationLabel'] as String?,
      };
    } catch (_) {
      return const {};
    }
  }

  static Future<GsbWifiStatus> check({
    List<String> patterns = defaultGsbSsidPatterns,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const GsbWifiStatus(
        connected: false,
        isSupportedPlatform: false,
        message: 'Bu platformda Wi-Fi ağ adı (SSID) ve konum otomatik okunamıyor. İlk kayıt için Android uygulamasıyla GSB Wi-Fi ağına bağlanın.',
      );
    }

    try {
      final info = await _channel.invokeMapMethod<String, dynamic>('getWifiInfo');
      final isWifi = info?['isWifi'] == true;
      final permGranted = info?['permissionGranted'] == true;
      final locEnabled = info?['locationServiceEnabled'] == true;
      final ssid = info?['ssid'] as String?;
      final bssid = info?['bssid'] as String?;
      final localIp = info?['localIp'] as String?;
      final gatewayIp = info?['gatewayIp'] as String?;
      final portalDormName = info?['portalDormName'] as String?;
      final portalLocationLabel = info?['portalLocationLabel'] as String?;
      final lat = (info?['lat'] as num?)?.toDouble();
      final lng = (info?['lng'] as num?)?.toDouble();

      if (!permGranted) {
        return GsbWifiStatus(
          connected: false,
          isWifi: isWifi,
          bssid: bssid,
          localIp: localIp,
          gatewayIp: gatewayIp,
          portalDormName: portalDormName,
          portalLocationLabel: portalLocationLabel,
          permissionMissing: true,
          locationServiceDisabled: !locEnabled,
          message: 'GSB Wi-Fi ve Malatya konum doğrulaması için konum izni gereklidir.',
        );
      }
      if (!locEnabled) {
        return GsbWifiStatus(
          connected: false,
          isWifi: isWifi,
          bssid: bssid,
          localIp: localIp,
          gatewayIp: gatewayIp,
          portalDormName: portalDormName,
          portalLocationLabel: portalLocationLabel,
          locationServiceDisabled: true,
          message: 'Konum (GPS) servisi kapalı. Wi-Fi adını ve Malatya konumunu doğrulamak için konumu açın.',
        );
      }
      if (!isWifi) {
        return GsbWifiStatus(
          connected: false,
          isWifi: false,
          portalDormName: portalDormName,
          portalLocationLabel: portalLocationLabel,
          inMalatya: isInMalatya(lat, lng),
          lat: lat,
          lng: lng,
          message: 'Şu anda Wi-Fi ağına bağlı değilsiniz. İlk kayıt için yurt GSB Wi-Fi ağına bağlanın.',
        );
      }
      if (ssid == null || ssid.trim().isEmpty) {
        return GsbWifiStatus(
          connected: false,
          isWifi: true,
          bssid: bssid,
          localIp: localIp,
          gatewayIp: gatewayIp,
          portalDormName: portalDormName,
          portalLocationLabel: portalLocationLabel,
          inMalatya: isInMalatya(lat, lng),
          lat: lat,
          lng: lng,
          message: 'Wi-Fi ağ adı okunamadı. Konum izni ve GPS ayarlarını kontrol edip tekrar deneyin.',
        );
      }

      final gsbOk = isAllowedSsid(ssid, patterns);
      String? lastActionsDorm = portalDormName?.trim().isNotEmpty == true ? portalDormName!.trim() : null;
      if (gsbOk && lastActionsDorm == null) {
        lastActionsDorm = await fetchGsbLastActionsDormName();
      }
      if (!gsbOk) {
        return GsbWifiStatus(
          connected: false,
          isWifi: true,
          isGsbWifi: false,
          inMalatya: isInMalatya(lat, lng),
          lat: lat,
          lng: lng,
          ssid: ssid,
          bssid: bssid,
          localIp: localIp,
          gatewayIp: gatewayIp,
          portalLastActionsDorm: lastActionsDorm,
          portalDormName: portalDormName,
          portalLocationLabel: portalLocationLabel,
          message: 'Bağlı olduğunuz ağ ($ssid) GSB Wi-Fi değil. İlk kayıt yalnızca GSB Wi-Fi üzerinden yapılabilir.',
        );
      }

      if (lat == null || lng == null) {
        return GsbWifiStatus(
          connected: false,
          isWifi: true,
          isGsbWifi: true,
          inMalatya: false,
          ssid: ssid,
          bssid: bssid,
          localIp: localIp,
          gatewayIp: gatewayIp,
          portalLastActionsDorm: lastActionsDorm,
          portalDormName: portalDormName,
          portalLocationLabel: portalLocationLabel,
          message: 'GSB Wi-Fi ($ssid) algılandı ancak Malatya konumu alınamadı. Konumun açık olduğundan emin olup tekrar deneyin.',
        );
      }

      final malatyaOk = isInMalatya(lat, lng);
      if (!malatyaOk) {
        return GsbWifiStatus(
          connected: false,
          isWifi: true,
          isGsbWifi: true,
          inMalatya: false,
          lat: lat,
          lng: lng,
          ssid: ssid,
          bssid: bssid,
          localIp: localIp,
          gatewayIp: gatewayIp,
          portalLastActionsDorm: lastActionsDorm,
          portalDormName: portalDormName,
          portalLocationLabel: portalLocationLabel,
          message: 'Konumunuz Malatya sınırları dışında görünüyor. İlk kayıt yalnızca Malatya’daki yurtlarda yapılabilir.',
        );
      }

      return GsbWifiStatus(
        connected: true,
        isWifi: true,
        isGsbWifi: true,
        inMalatya: true,
        lat: lat,
        lng: lng,
        ssid: ssid,
        bssid: bssid,
        localIp: localIp,
        gatewayIp: gatewayIp,
        portalLastActionsDorm: lastActionsDorm,
        portalDormName: portalDormName,
        portalLocationLabel: portalLocationLabel,
        message: 'GSB Wi-Fi ($ssid) ve Malatya konumu doğrulandı.',
      );
    } catch (_) {
      return const GsbWifiStatus(
        connected: false,
        message: 'Wi-Fi ve konum durumu kontrol edilemedi. Lütfen tekrar deneyin.',
      );
    }
  }
}
