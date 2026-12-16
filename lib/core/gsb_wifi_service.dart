import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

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

class GsbWifiStatus {
  const GsbWifiStatus({
    required this.connected,
    required this.message,
    this.ssid,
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
  final String message;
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
      final lat = (info?['lat'] as num?)?.toDouble();
      final lng = (info?['lng'] as num?)?.toDouble();

      if (!permGranted) {
        return GsbWifiStatus(
          connected: false,
          isWifi: isWifi,
          permissionMissing: true,
          locationServiceDisabled: !locEnabled,
          message: 'GSB Wi-Fi ve Malatya konum doğrulaması için konum izni gereklidir.',
        );
      }
      if (!locEnabled) {
        return GsbWifiStatus(
          connected: false,
          isWifi: isWifi,
          locationServiceDisabled: true,
          message: 'Konum (GPS) servisi kapalı. Wi-Fi adını ve Malatya konumunu doğrulamak için konumu açın.',
        );
      }
      if (!isWifi) {
        return GsbWifiStatus(
          connected: false,
          isWifi: false,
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
          inMalatya: isInMalatya(lat, lng),
          lat: lat,
          lng: lng,
          message: 'Wi-Fi ağ adı okunamadı. Konum izni ve GPS ayarlarını kontrol edip tekrar deneyin.',
        );
      }

      final gsbOk = isAllowedSsid(ssid, patterns);
      if (!gsbOk) {
        return GsbWifiStatus(
          connected: false,
          isWifi: true,
          isGsbWifi: false,
          inMalatya: isInMalatya(lat, lng),
          lat: lat,
          lng: lng,
          ssid: ssid,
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
