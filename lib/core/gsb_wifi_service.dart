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

class GsbWifiStatus {
  const GsbWifiStatus({
    required this.connected,
    required this.message,
    this.ssid,
    this.isWifi = false,
    this.permissionMissing = false,
    this.isSupportedPlatform = true,
    this.isSimulated = false,
  });

  final bool connected;
  final bool isWifi;
  final bool permissionMissing;
  final bool isSupportedPlatform;
  final bool isSimulated;
  final String? ssid;
  final String message;
}

/// İlk öğrenci kaydında cihazın GSB Wi-Fi ağına bağlı olup olmadığını kontrol eder.
///
/// Not (güvenlik): İstemci SSID kontrolü tek başına taklit edilebilir.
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

  static Future<bool> requestLocationPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final res = await _channel.invokeMethod<bool>('requestLocationPermission');
      return res == true;
    } catch (_) {
      return false;
    }
  }

  static Future<GsbWifiStatus> check({
    List<String> patterns = defaultGsbSsidPatterns,
    bool demoMode = false,
    bool demoConnected = false,
  }) async {
    if (demoMode) {
      if (demoConnected) {
        return const GsbWifiStatus(
          connected: true,
          isWifi: true,
          isSimulated: true,
          ssid: 'GSBWIFI',
          message: 'Demo simülasyonu: GSBWIFI ağına bağlı görünüyorsunuz.',
        );
      }
      return const GsbWifiStatus(
        connected: false,
        isWifi: false,
        isSimulated: true,
        message: 'Demo simülasyonu: GSB Wi-Fi ağına bağlı değilsiniz. İlk kayıt kapalıdır.',
      );
    }

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const GsbWifiStatus(
        connected: false,
        isSupportedPlatform: false,
        message: 'Bu platformda Wi-Fi ağ adı (SSID) otomatik okunamıyor. İlk kayıt için Android uygulamasıyla GSB Wi-Fi ağına bağlanın.',
      );
    }

    try {
      final info = await _channel.invokeMapMethod<String, dynamic>('getWifiInfo');
      final isWifi = info?['isWifi'] == true;
      final permGranted = info?['permissionGranted'] == true;
      final ssid = info?['ssid'] as String?;

      if (!isWifi) {
        return const GsbWifiStatus(
          connected: false,
          isWifi: false,
          message: 'Şu anda Wi-Fi ağına bağlı değilsiniz. İlk kayıt için yurt GSB Wi-Fi ağına bağlanın.',
        );
      }
      if (!permGranted) {
        return const GsbWifiStatus(
          connected: false,
          isWifi: true,
          permissionMissing: true,
          message: 'Android Wi-Fi adını okuyabilmek için konum izni gerektirir. Lütfen izin verin.',
        );
      }
      if (ssid == null || ssid.trim().isEmpty) {
        return const GsbWifiStatus(
          connected: false,
          isWifi: true,
          message: 'Wi-Fi ağ adı okunamadı. Telefonun Konum (GPS) servisinin açık olduğundan emin olup tekrar deneyin.',
        );
      }
      if (isAllowedSsid(ssid, patterns)) {
        return GsbWifiStatus(
          connected: true,
          isWifi: true,
          ssid: ssid,
          message: 'GSB Wi-Fi doğrulandı ($ssid). İlk kaydınızı tamamlayabilirsiniz.',
        );
      }
      return GsbWifiStatus(
        connected: false,
        isWifi: true,
        ssid: ssid,
        message: 'Bağlı olduğunuz ağ ($ssid) GSB Wi-Fi değil. İlk kayıt yalnızca GSB Wi-Fi üzerinden yapılabilir.',
      );
    } catch (_) {
      return const GsbWifiStatus(
        connected: false,
        message: 'Wi-Fi durumu kontrol edilemedi. Lütfen tekrar deneyin.',
      );
    }
  }
}
