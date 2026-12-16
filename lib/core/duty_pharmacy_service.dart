import 'http_text_fetcher.dart';

const String officialMalatyaPharmacyUrl = 'https://www.malatyaeczaciodasi.org.tr/nobetci-eczaneler';
const String secondaryMalatyaPharmacyUrl = 'https://malatya.eczaneleri.org/';

class DutyPharmacy {
  const DutyPharmacy({
    required this.name,
    required this.district,
    required this.address,
    required this.phone,
    this.hoursNote,
    this.source = 'Malatya Eczacı Odası',
  });

  final String name;
  final String district;
  final String address;
  final String phone;
  final String? hoursNote;
  final String source;

  String get dialPhone => phone.replaceAll(RegExp(r'[^0-9+]'), '');

  String get displayPhone {
    final d = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (d.length == 11 && d.startsWith('0')) {
      return '${d.substring(0, 4)} ${d.substring(4, 7)} ${d.substring(7, 9)} ${d.substring(9, 11)}';
    }
    return phone.trim();
  }

  Uri get mapsUri {
    final query = Uri.encodeComponent('$name, $address, Malatya');
    return Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
  }

  String get shareText => [
        '$name ($district)',
        if (address.isNotEmpty) 'Adres: $address',
        if (phone.isNotEmpty) 'Tel: $displayPhone',
        if (hoursNote != null && hoursNote!.isNotEmpty) hoursNote!,
        'Konum: $mapsUri',
      ].join('\n');
}

class DutyPharmacyResult {
  const DutyPharmacyResult({
    required this.items,
    required this.sourceName,
    required this.sourceUrl,
    required this.fetchedAt,
  });

  final List<DutyPharmacy> items;
  final String sourceName;
  final String sourceUrl;
  final DateTime fetchedAt;
}

String _stripHtml(String raw) {
  var s = raw.replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), ' ');
  s = s.replaceAll(RegExp(r'<[^>]+>'), ' ');
  s = s
      .replaceAll('&amp;', '&')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');
  s = s.replaceAllMapped(RegExp(r'&#(\d+);'), (m) {
    final code = int.tryParse(m.group(1)!);
    return code == null ? m.group(0)! : String.fromCharCode(code);
  });
  return s.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _inferDistrict(String sectionTitle, String address) {
  final upper = '${sectionTitle.toUpperCase()} ${address.toUpperCase()}';
  if (upper.contains('YEŞİLYURT') || upper.contains('YESILYURT')) return 'Yeşilyurt';
  if (upper.contains('BATTALGAZİ') || upper.contains('BATTALGAZI') || upper.contains('ESKİ MALATYA')) return 'Battalgazi';
  if (upper.contains('AKÇADAĞ')) return 'Akçadağ';
  if (upper.contains('DARENDE')) return 'Darende';
  if (upper.contains('DOĞANŞEHİR')) return 'Doğanşehir';
  if (upper.contains('HEKİMHAN')) return 'Hekimhan';
  if (upper.contains('ARAPGİR')) return 'Arapgir';
  if (upper.contains('PÜTÜRGE')) return 'Pütürge';
  if (sectionTitle.toUpperCase().contains('MERKEZ')) return 'Merkez';
  return 'Malatya';
}

/// Resmi **22. Bölge Malatya Eczacı Odası** (`malatyaeczaciodasi.org.tr/nobetci-eczaneler`) HTML ayrıştırıcısı.
List<DutyPharmacy> parseMalatyaChamberHtml(String html) {
  final out = <DutyPharmacy>[];
  final headerRe = RegExp(r'<h1[^>]*class="pagetitle[^"]*"[^>]*>(.*?)</h1>', caseSensitive: false, dotAll: true);
  final matches = headerRe.allMatches(html).toList();
  if (matches.isEmpty) return out;

  for (var i = 0; i < matches.length; i++) {
    final title = _stripHtml(matches[i].group(1) ?? '');
    final start = matches[i].end;
    final end = (i + 1 < matches.length) ? matches[i + 1].start : html.length;
    final body = html.substring(start, end);

    final chunks = body.split('nobetciecz');
    for (final chunk in chunks.skip(1)) {
      final nameMatch = RegExp(r'<h4[^>]*>(.*?)</h4>', caseSensitive: false, dotAll: true).firstMatch(chunk);
      if (nameMatch == null) continue;
      final name = _stripHtml(nameMatch.group(1) ?? '');
      if (name.isEmpty) continue;

      final addrMatch = RegExp(r'fa-home[^>]*></i>\s*(.*?)<br', caseSensitive: false, dotAll: true).firstMatch(chunk);
      final telMatch = RegExp(r'href="tel:([^"]+)"', caseSensitive: false).firstMatch(chunk);
      final hrsMatch = RegExp(r'fa-clock-o[^>]*></i>\s*([^<]+)', caseSensitive: false).firstMatch(chunk);

      final address = addrMatch == null ? '' : _stripHtml(addrMatch.group(1) ?? '');
      final phone = telMatch == null ? '' : _stripHtml(telMatch.group(1) ?? '');
      final hours = hrsMatch == null ? null : _stripHtml(hrsMatch.group(1) ?? '');

      out.add(DutyPharmacy(
        name: name,
        district: _inferDistrict(title, address),
        address: address,
        phone: phone,
        hoursNote: (hours == null || hours.isEmpty) ? null : hours,
        source: 'Malatya Eczacı Odası',
      ));
    }
  }
  return out;
}

/// İkincil canlı yedek kaynak (`malatya.eczaneleri.org`) HTML ayrıştırıcısı.
List<DutyPharmacy> parseEczaneleriOrgHtml(String html) {
  final out = <DutyPharmacy>[];
  final itemRe = RegExp(r'<li class="media">(.*?)</li>', caseSensitive: false, dotAll: true);
  for (final m in itemRe.allMatches(html)) {
    final chunk = m.group(1) ?? '';
    final linkMatch = RegExp(r'<h3[^>]*>.*?<a[^>]*>(.*?)</a>', caseSensitive: false, dotAll: true).firstMatch(chunk);
    if (linkMatch == null) continue;
    final rawTitle = linkMatch.group(1) ?? '';
    final distMatch = RegExp(r'<span[^>]*class="[^"]*label[^"]*"[^>]*>(.*?)</span>', caseSensitive: false, dotAll: true).firstMatch(rawTitle);
    final district = distMatch == null ? 'Malatya' : _stripHtml(distMatch.group(1) ?? '');
    final name = _stripHtml(rawTitle.replaceFirst(distMatch?.group(0) ?? '', ''));
    if (name.isEmpty) continue;

    final addrMatch = RegExp(r'list-pharmacy-address[^>]*>(.*?)</span>', caseSensitive: false, dotAll: true).firstMatch(chunk);
    final telMatch = RegExp(r'href="tel:([^"]+)"', caseSensitive: false).firstMatch(chunk);
    final hrsMatch = RegExp(r'<span class="date"[^>]*>(.*?)</span>', caseSensitive: false, dotAll: true).firstMatch(chunk);

    final address = addrMatch == null ? '' : _stripHtml(addrMatch.group(1) ?? '');
    final phone = telMatch == null ? '' : _stripHtml(telMatch.group(1) ?? '');
    final hours = hrsMatch == null ? null : _stripHtml(hrsMatch.group(1) ?? '');

    out.add(DutyPharmacy(
      name: name,
      district: district.isEmpty ? 'Malatya' : district,
      address: address,
      phone: phone,
      hoursNote: (hours == null || hours.isEmpty) ? null : hours,
      source: 'malatya.eczaneleri.org',
    ));
  }
  return out;
}

/// İnternetten **canlı** Malatya nöbetçi eczane listesini çeker (sahte/demo veri içermez).
class DutyPharmacyService {
  static Future<DutyPharmacyResult> fetchLive() async {
    Object? lastErr;
    try {
      final html = await fetchHttpText(officialMalatyaPharmacyUrl);
      final parsed = parseMalatyaChamberHtml(html);
      if (parsed.isNotEmpty) {
        return DutyPharmacyResult(
          items: parsed,
          sourceName: 'Malatya Eczacı Odası (Resmi)',
          sourceUrl: officialMalatyaPharmacyUrl,
          fetchedAt: DateTime.now(),
        );
      }
      lastErr = StateError('Resmi sayfa formatından aktif nöbetçi eczane okunamadı.');
    } catch (e) {
      lastErr = e;
      if (e is UnsupportedError) rethrow;
    }

    try {
      final html = await fetchHttpText(secondaryMalatyaPharmacyUrl);
      final parsed = parseEczaneleriOrgHtml(html);
      if (parsed.isNotEmpty) {
        return DutyPharmacyResult(
          items: parsed,
          sourceName: 'malatya.eczaneleri.org',
          sourceUrl: secondaryMalatyaPharmacyUrl,
          fetchedAt: DateTime.now(),
        );
      }
    } catch (e) {
      lastErr = e;
    }

    throw Exception('Canlı nöbetçi eczane listesi alınamadı. İnternet bağlantınızı kontrol edip tekrar deneyin. ($lastErr)');
  }
}
