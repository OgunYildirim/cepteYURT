/// Resmi `https://wifi.gsb.gov.tr/` portalının **Son Hareketler Listesi**
/// yanıtından **yalnızca `Yurt Adı` bilgisini** çıkaran saf Dart ayrıştırıcı.
///
/// Gizlilik: Kullanıcı adı, T.C. Kimlik No, oturum çerezi, giriş saati,
/// kota veya indirme/yükleme verileri okunmaz, saklanmaz ve döndürülmez.
class GsbPortalDormParser {
  static String _norm(String s) => s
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
      .toLowerCase()
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _stripTags(String html) => html
      .replaceAll(RegExp(r'<(script|style)[^>]*>.*?</\1>', caseSensitive: false, dotAll: true), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static String _decodeEntities(String raw) => raw.replaceAllMapped(
        RegExp(r'&#(\d+);'),
        (m) => String.fromCharCode(int.tryParse(m.group(1)!) ?? 32),
      );

  /// Ana sayfadaki `javax.faces.ViewState` değerini bulur.
  static String? extractViewState(String html) {
    final m = RegExp(
      r'name="javax\.faces\.ViewState"[^>]*value="([^"]+)"',
      caseSensitive: false,
    ).firstMatch(html);
    if (m != null) return m.group(1);
    // PrimeFaces AJAX XML yanıtındaki ViewState güncellemesi.
    final ajax = RegExp(
      r'<update[^>]*id="[^"]*javax\.faces\.ViewState[^"]*"[^>]*><!\[CDATA\[(.*?)\]\]></update>',
      caseSensitive: false,
      dotAll: true,
    ).firstMatch(html);
    return ajax?.group(1)?.trim();
  }

  /// Ana sayfadaki `Son Hareketler Listesi` / `Last Actions List` buton kimliğini döndürür.
  /// Her `<button>...</button>` bloğu ayrı ayrı incelenir ki başka bir butonla karışmasın.
  static String? findLastActionsButtonId(String html) {
    final re = RegExp(
      r'<button\b[^>]*id="(servisUpdateForm:[^"]+)"[^>]*>(.*?)</button>',
      caseSensitive: false,
      dotAll: true,
    );
    for (final m in re.allMatches(html)) {
      final label = _norm(_stripTags(m.group(2) ?? ''));
      if (label.contains('son hareket') || label.contains('last action')) {
        return m.group(1);
      }
    }
    return null;
  }

  /// PrimeFaces kısmi yanıtında `<redirect url="...">` varsa döndürür.
  static String? extractPrimeFacesRedirect(String body) => RegExp(
        r'<redirect\s+url="([^"]+)"',
        caseSensitive: false,
      ).firstMatch(body)?.group(1);

  /// **Son Hareketler Listesi** HTML veya PrimeFaces XML yanıtındaki en güncel
  /// `Yurt Adı` değerini döndürür (örn. `"BEYDAĞI ÖĞRENCİ YURDU"`).
  static String? parseLastActionsDormName(String rawBody) {
    final cleanBody = rawBody.replaceAll('<![CDATA[', '').replaceAll(']]>', '');
    final tableRe = RegExp(r'<table\b[^>]*>(.*?)</table>', caseSensitive: false, dotAll: true);
    final thRe = RegExp(r'<th\b[^>]*>(.*?)</th>', caseSensitive: false, dotAll: true);
    final trRe = RegExp(r'<tr\b[^>]*>(.*?)</tr>', caseSensitive: false, dotAll: true);
    final tdRe = RegExp(r'<td\b[^>]*>(.*?)</td>', caseSensitive: false, dotAll: true);

    for (final tableMatch in tableRe.allMatches(cleanBody)) {
      final tableHtml = tableMatch.group(1) ?? '';
      final headers = thRe
          .allMatches(tableHtml)
          .map((m) => _norm(_stripTags(_decodeEntities(m.group(1) ?? ''))))
          .toList();
      if (headers.isEmpty) continue;

      final dormCol = headers.indexWhere(
        (h) => h.contains('yurt') || h.contains('dorm') || h.contains('location') || h.contains('konum'),
      );
      if (dormCol < 0) continue;

      for (final rowMatch in trRe.allMatches(tableHtml)) {
        final cells = tdRe
            .allMatches(rowMatch.group(1) ?? '')
            .map((m) => _stripTags(_decodeEntities(m.group(1) ?? '')))
            .toList();
        if (cells.length <= dormCol) continue;
        final val = _sanitizeDormValue(cells[dormCol]);
        if (val != null) return val;
      }
    }
    return null;
  }

  static String? _sanitizeDormValue(String raw) {
    var clean = raw.replaceAll(RegExp(r'\d{6,}'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (clean.length < 4) return null;
    final lower = clean.toLowerCase();
    if (lower.contains('primefaces') || lower.contains('function(') || lower.contains('{')) return null;
    if (clean.length > 120) clean = clean.substring(0, 120).trim();
    return clean;
  }
}
