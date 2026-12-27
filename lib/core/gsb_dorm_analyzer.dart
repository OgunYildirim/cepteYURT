import 'dart:math' as math;

import '../models/models.dart';

/// Yurt algılama kaynağının öncelik ve köken türü.
enum DormDetectionSource {
  portalLastActions,
  portal,
  ssid,
  bssid,
  subnet,
  gps,
  none,
}

/// Algılama güven düzeyi.
enum DormDetectionConfidence {
  high,
  medium,
  low,
  none,
}

/// Konum tabanlı yakınlık analizinde veya çok bloklu yurt eşleşmesinde aday yurt.
class DormCandidate {
  const DormCandidate({
    required this.dorm,
    this.distanceMeters,
  });

  final Dormitory dorm;
  final double? distanceMeters;
}

/// GSB Wi-Fi + konum sinyallerinden üretilen yurt analiz sonucu.
class DormDetectionResult {
  const DormDetectionResult({
    this.dormitoryId,
    this.dormitoryName,
    this.detectedCampusName,
    required this.source,
    required this.confidence,
    this.distanceMeters,
    required this.reason,
    this.candidates = const [],
  });

  final String? dormitoryId;
  final String? dormitoryName;
  final String? detectedCampusName;
  final DormDetectionSource source;
  final DormDetectionConfidence confidence;
  final double? distanceMeters;
  final String reason;
  final List<DormCandidate> candidates;

  bool get detected => dormitoryId != null;

  bool get needsConfirmation => confidence != DormDetectionConfidence.high;

  String get sourceLabel => switch (source) {
        DormDetectionSource.portalLastActions => 'GSB Portalı • Son Hareketler',
        DormDetectionSource.portal => 'GSB Wi-Fi Portalı',
        DormDetectionSource.ssid => 'Wi-Fi Ağ Adı (SSID)',
        DormDetectionSource.bssid => 'Erişim Noktası (BSSID)',
        DormDetectionSource.subnet => 'Yerel Ağ Alt Ağı (Gateway/IP)',
        DormDetectionSource.gps => 'Konum Yakınlığı (GPS)',
        DormDetectionSource.none => 'Manuel Seçim Gerekli',
      };

  String get confidenceLabel => switch (confidence) {
        DormDetectionConfidence.high => 'Yüksek Güven',
        DormDetectionConfidence.medium => 'Orta Güven',
        DormDetectionConfidence.low => 'Doğrulama Önerilir',
        DormDetectionConfidence.none => 'Eşleşme Yok',
      };
}

/// GSB Wi-Fi sinyallerini (portal metni, SSID, BSSID, gateway/IP alt ağı ve GPS koordinatları)
/// birleştirerek öğrencinin kaldığı Malatya yurdunu otomatik öneren analiz sınıfı.
///
/// Canlı `GSBWIFI` incelemesine (16.12.2026) dayalı teknik ilkeler:
/// - `SSID` tüm yurtlarda genel olarak `GSBWIFI` yayımlandığından tek başına yurt adı taşımaz.
/// - `https://wifi.gsb.gov.tr/` ana sayfasında `Location :` alanı mevcuttur; ancak canlı oturumda
///   boş dönebilir. Dolu geldiğinde yalnızca yurt adı eşleşmesi (kişisel veri olmadan) kullanılır.
/// - `BSSID` ve `/22` özel alt ağı (`gatewayIp` / `localIp`) yalnızca saha doğrulaması yapılmış
///   gerçek eşleme tablolarıyla (`knownBssids`, `knownSubnets`) kullanılmalıdır; uydurma eşleme yapılmaz.
/// - Eşleme tablosu boşken veya portal alanı boşsa 7 gerçek yurt koordinatıyla Haversine
///   yakınlık analizi devreye girer; Beydağı A/B Blok gibi birbirine çok yakın (~100 m) yurtlarda
///   güven düzeyi `low` olarak işaretlenip öğrenciden tek dokunuşla onay istenir.
class GsbDormAnalyzer {
  static const Map<String, List<String>> _dormAliases = {
    'esref bitlis': ['esref bitlis'],
    'malatya kiz': ['malatya kiz'],
    'gozde': ['gozde kiz', 'gozde ogrenci', 'gozde yurdu'],
    'ilhan akinci': ['ilhan akinci'],
    'beydagi a': ['beydagi a blok', 'beydagi a'],
    'beydagi b': ['beydagi b blok', 'beydagi b'],
    'battalgazi': ['battalgazi erkek', 'battalgazi ogrenci yurdu', 'battalgazi yurdu'],
    'tugva': ['tugva erkek', 'tugva 15 temmuz', 'okcular tepesi', 'tugva yurdu'],
    'ayse kurel': ['ayse kurel', 'ayse kurel erkek'],
    'sultanlar sarayi': ['sultanlar sarayi', 'sultanlar sarayi kiz'],
  };

  /// Türkçe karakterleri duyarsızlaştırarak küçük harf ASCII biçimine çevirir.
  static String normalizeTr(String raw) {
    final replaced = raw
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c')
        .toLowerCase();
    return replaced.replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();
  }

  /// Geçerli bir Wi-Fi BSSID (MAC) adresini `aa:bb:cc:dd:ee:ff` biçimine çevirir.
  /// Android’in gizlilik yer tutucusu olan `02:00:00:00:00:00` değerini reddeder.
  static String? normalizeBssid(String? raw) {
    if (raw == null) return null;
    final clean = raw.trim().toLowerCase().replaceAll('-', ':');
    if (clean == '02:00:00:00:00:00' || clean == '00:00:00:00:00:00') return null;
    final ok = RegExp(r'^([0-9a-f]{2}:){5}[0-9a-f]{2}$').hasMatch(clean);
    return ok ? clean : null;
  }

  /// Bir IPv4 adresini `a.b.c.d/prefix` CIDR aralığına karşı doğrular.
  static bool isIpInCidr(String? rawIp, String rawCidr) {
    final ip = _parseIpv4(rawIp);
    if (ip == null) return false;
    final parts = rawCidr.trim().split('/');
    if (parts.isEmpty) return false;
    final network = _parseIpv4(parts[0]);
    if (network == null) return false;
    final prefix = parts.length == 2 ? int.tryParse(parts[1]) : 32;
    if (prefix == null || prefix < 0 || prefix > 32) return false;
    if (prefix == 0) return true;
    final mask = (0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF;
    return (ip & mask) == (network & mask);
  }

  static int? _parseIpv4(String? raw) {
    if (raw == null) return null;
    final parts = raw.trim().split('.');
    if (parts.length != 4) return null;
    var acc = 0;
    for (final p in parts) {
      final n = int.tryParse(p);
      if (n == null || n < 0 || n > 255) return null;
      acc = (acc << 8) | n;
    }
    return acc;
  }

  /// İki GPS koordinatı arasındaki kuş uçuşu mesafeyi (metre) hesaplar.
  static double haversineMeters(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    final dLat = _rad(lat2 - lat1);
    final dLng = _rad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.sin(dLng / 2) * math.sin(dLng / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return r * c;
  }

  static double _rad(double deg) => deg * math.pi / 180.0;

  /// Verilen metin (portal `Location :`, portal metni veya SSID) içinde tek bir yurt adını arar.
  /// Yalnızca belirsiz `"beydagi"` gibi birden fazla yurdu kapsayan eşleşmeleri otomatik seçmez.
  static Dormitory? matchDormByText(String? rawText, List<Dormitory> dorms) {
    if (rawText == null || rawText.trim().isEmpty || dorms.isEmpty) return null;
    final norm = normalizeTr(rawText);
    if (norm.isEmpty) return null;

    final matches = <Dormitory>{};

    // 1. Önce tam normalize yurt adı eşleşmesi.
    for (final d in dorms) {
      final full = normalizeTr(d.name);
      if (full.isNotEmpty && _containsPhrase(norm, full)) {
        matches.add(d);
      }
    }
    if (matches.length == 1) return matches.first;
    if (matches.length > 1) return null;

    // 2. Ayırt edici kısa kalıplar (örn. "beydagi a", "ilhan akinci", "esref bitlis").
    for (final d in dorms) {
      final dNorm = normalizeTr(d.name);
      for (final entry in _dormAliases.entries) {
        if (!dNorm.contains(entry.key)) continue;
        final hit = entry.value.any((alias) => _containsPhrase(norm, alias));
        if (hit) matches.add(d);
      }
    }
    return matches.length == 1 ? matches.first : null;
  }

  static bool _containsPhrase(String haystack, String needle) {
    final pattern = RegExp('(^|\\s)${RegExp.escape(needle)}(\\s|\$)');
    return pattern.hasMatch(haystack);
  }

  static Dormitory? _findById(List<Dormitory> dorms, String? id) {
    if (id == null) return null;
    for (final d in dorms) {
      if (d.id == id) return d;
    }
    return null;
  }

  static List<Dormitory> _matchCampusCandidates(String? rawText, List<Dormitory> dorms) {
    if (rawText == null || rawText.trim().isEmpty) return const [];
    final norm = normalizeTr(rawText);
    if (norm.isEmpty) return const [];
    if (_containsPhrase(norm, 'beydagi')) {
      return dorms.where((d) => normalizeTr(d.name).startsWith('beydagi ')).toList();
    }
    return const [];
  }

  /// Çok sinyalli GSB Wi-Fi yurt analizi.
  /// Öncelik sırası: `portalLastActions` -> `portal` -> `ssid` -> `bssid` -> `subnet` -> `gps` -> `none`.
  static DormDetectionResult analyze({
    required List<Dormitory> dorms,
    String? portalLastActionsDorm,
    String? portalText,
    String? ssid,
    String? bssid,
    String? gatewayIp,
    String? localIp,
    double? lat,
    double? lng,
    Map<String, String> knownBssids = const {},
    Map<String, String> knownSubnets = const {},
  }) {
    // 0. GSB Wi-Fi Portalı -> Son Hareketler Listesi -> `Yurt Adı` sütunu (en güvenilir canlı kaynak).
    final rawLastAction = portalLastActionsDorm?.trim();
    if (rawLastAction != null && rawLastAction.isNotEmpty) {
      final exactFromHistory = matchDormByText(rawLastAction, dorms);
      if (exactFromHistory != null) {
        return DormDetectionResult(
          dormitoryId: exactFromHistory.id,
          dormitoryName: exactFromHistory.name,
          detectedCampusName: rawLastAction,
          source: DormDetectionSource.portalLastActions,
          confidence: DormDetectionConfidence.high,
          reason: 'GSB Wi-Fi Son Hareketler Listesi’nden "$rawLastAction" okundu ve "${exactFromHistory.name}" otomatik seçildi.',
        );
      }

      final campusMatches = _matchCampusCandidates(rawLastAction, dorms);
      if (campusMatches.length > 1) {
        final candidates = [
          for (final d in campusMatches)
            DormCandidate(
              dorm: d,
              distanceMeters: (lat != null && lng != null && d.lat != null && d.lng != null)
                  ? haversineMeters(lat, lng, d.lat!, d.lng!)
                  : null,
            ),
        ];
        final hasAllDist = candidates.every((c) => c.distanceMeters != null);
        if (hasAllDist) {
          candidates.sort((a, b) => a.distanceMeters!.compareTo(b.distanceMeters!));
          final gap = candidates[1].distanceMeters! - candidates[0].distanceMeters!;
          final preselect = gap >= 60 ? candidates.first.dorm : null;
          return DormDetectionResult(
            dormitoryId: preselect?.id,
            dormitoryName: preselect?.name,
            detectedCampusName: rawLastAction,
            source: DormDetectionSource.portalLastActions,
            confidence: DormDetectionConfidence.low,
            distanceMeters: preselect != null ? candidates.first.distanceMeters : null,
            reason: preselect != null
                ? 'Son Hareketler Listesi’nde "$rawLastAction" bulundu. Konumunuza göre "${preselect.name}" önerildi; bloğunuzu onaylayın.'
                : 'Son Hareketler Listesi’nde "$rawLastAction" bulundu. Kaldığınız bloğu aşağıdan tek dokunuşla seçin.',
            candidates: candidates,
          );
        }
        return DormDetectionResult(
          detectedCampusName: rawLastAction,
          source: DormDetectionSource.portalLastActions,
          confidence: DormDetectionConfidence.low,
          reason: 'Son Hareketler Listesi’nde "$rawLastAction" bulundu. Kaldığınız bloğu aşağıdan tek dokunuşla seçin.',
          candidates: candidates,
        );
      }
    }

    // 1. GSB Wi-Fi portal metni (`Location :` veya sayfa içi yurt adı)
    final fromPortal = matchDormByText(portalText, dorms);
    if (fromPortal != null) {
      return DormDetectionResult(
        dormitoryId: fromPortal.id,
        dormitoryName: fromPortal.name,
        source: DormDetectionSource.portal,
        confidence: DormDetectionConfidence.high,
        reason: 'GSB Wi-Fi portal bilgisinden "${fromPortal.name}" algılandı.',
      );
    }

    // 2. Wi-Fi ağ adı (SSID) — canlıda genelde `GSBWIFI` olduğu için çoğu zaman eşleşmez.
    final fromSsid = matchDormByText(ssid, dorms);
    if (fromSsid != null) {
      return DormDetectionResult(
        dormitoryId: fromSsid.id,
        dormitoryName: fromSsid.name,
        source: DormDetectionSource.ssid,
        confidence: DormDetectionConfidence.high,
        reason: 'Bağlı Wi-Fi ağ adından ($ssid) "${fromSsid.name}" algılandı.',
      );
    }

    // 3. Saha doğrulamalı BSSID (erişim noktası MAC) eşlemesi
    final normBssid = normalizeBssid(bssid);
    if (normBssid != null && knownBssids.isNotEmpty) {
      for (final entry in knownBssids.entries) {
        final key = entry.key.trim().toLowerCase().replaceAll('-', ':');
        final isMatch = key == normBssid || (key.length < 17 && normBssid.startsWith(key));
        if (!isMatch) continue;
        final dorm = _findById(dorms, entry.value);
        if (dorm != null) {
          return DormDetectionResult(
            dormitoryId: dorm.id,
            dormitoryName: dorm.name,
            source: DormDetectionSource.bssid,
            confidence: DormDetectionConfidence.high,
            reason: 'GSB Wi-Fi erişim noktası ($normBssid) üzerinden "${dorm.name}" eşleşti.',
          );
        }
      }
    }

    // 4. Saha doğrulamalı yerel alt ağ (Gateway / IPv4 CIDR) eşlemesi
    if (knownSubnets.isNotEmpty && ((gatewayIp?.isNotEmpty ?? false) || (localIp?.isNotEmpty ?? false))) {
      for (final entry in knownSubnets.entries) {
        final rule = entry.key.trim();
        final matched = rule.contains('/')
            ? (isIpInCidr(gatewayIp, rule) || isIpInCidr(localIp, rule))
            : (gatewayIp?.trim() == rule || localIp?.trim() == rule);
        if (!matched) continue;
        final dorm = _findById(dorms, entry.value);
        if (dorm != null) {
          final seen = gatewayIp?.isNotEmpty == true ? gatewayIp : localIp;
          return DormDetectionResult(
            dormitoryId: dorm.id,
            dormitoryName: dorm.name,
            source: DormDetectionSource.subnet,
            confidence: DormDetectionConfidence.high,
            reason: 'GSB Wi-Fi alt ağı ($seen) üzerinden "${dorm.name}" eşleşti.',
          );
        }
      }
    }

    // 5. GPS yakınlık analizi (7 gerçek Malatya yurdu koordinatı)
    if (lat != null && lng != null) {
      final ranked = <DormCandidate>[];
      for (final d in dorms) {
        if (d.lat == null || d.lng == null) continue;
        ranked.add(DormCandidate(dorm: d, distanceMeters: haversineMeters(lat, lng, d.lat!, d.lng!)));
      }
      ranked.sort((a, b) => a.distanceMeters!.compareTo(b.distanceMeters!));

      if (ranked.isNotEmpty) {
        final nearest = ranked.first;
        final nearestDist = nearest.distanceMeters!;
        final second = ranked.length > 1 ? ranked[1] : null;
        final gap = second == null ? double.infinity : (second.distanceMeters! - nearestDist);
        final distText = nearestDist.round();

        if (nearestDist <= 250 && gap >= 250) {
          return DormDetectionResult(
            dormitoryId: nearest.dorm.id,
            dormitoryName: nearest.dorm.name,
            source: DormDetectionSource.gps,
            confidence: DormDetectionConfidence.medium,
            distanceMeters: nearestDist,
            reason: 'Konumunuz "${nearest.dorm.name}" yurduna en yakın (~$distText m). Yanlışsa aşağıdan değiştirebilirsiniz.',
            candidates: ranked.take(3).toList(),
          );
        }

        if (nearestDist <= 1500) {
          final closeOnes = ranked
              .where((c) => c.distanceMeters! <= nearestDist + 350)
              .take(3)
              .toList();
          final reason = gap < 250 && second != null
              ? 'Konumunuz birden fazla yakın yurda eşit mesafede ("${nearest.dorm.name}" ~$distText m, "${second.dorm.name}" ~${second.distanceMeters!.round()} m). Lütfen yurdunuzu onaylayın.'
              : 'En yakın yurt "${nearest.dorm.name}" (~$distText m) olarak önerildi. Lütfen yurdunuzu onaylayın.';
          return DormDetectionResult(
            dormitoryId: nearest.dorm.id,
            dormitoryName: nearest.dorm.name,
            source: DormDetectionSource.gps,
            confidence: DormDetectionConfidence.low,
            distanceMeters: nearestDist,
            reason: reason,
            candidates: closeOnes,
          );
        }
      }
    }

    return DormDetectionResult(
      source: DormDetectionSource.none,
      confidence: DormDetectionConfidence.none,
      reason: ssid != null && ssid.trim().isNotEmpty
          ? '"$ssid" ağ adı ve portal sayfası tek başına yurt adı içermedi. Lütfen yurdunuzu listeden seçin.'
          : 'Otomatik yurt algılama için GSB Wi-Fi sinyali veya konum bilgisi alınamadı. Lütfen yurdunuzu listeden seçin.',
    );
  }
}
