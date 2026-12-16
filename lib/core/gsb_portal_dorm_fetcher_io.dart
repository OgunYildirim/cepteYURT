import 'dart:convert';
import 'dart:io';

import 'gsb_portal_dorm_parser.dart';

const String _portalBase = 'https://wifi.gsb.gov.tr/';
const String _portalIndex = 'https://wifi.gsb.gov.tr/index.html';
const String _ua =
    'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

void _mergeCookies(Map<String, String> jar, HttpClientResponse res) {
  for (final c in res.cookies) {
    if (c.name.isNotEmpty && c.value.isNotEmpty) {
      jar[c.name] = c.value;
    }
  }
}

String _cookieHeader(Map<String, String> jar) =>
    jar.entries.map((e) => '${e.key}=${e.value}').join('; ');

/// Aktif **GSB Wi-Fi** oturumunda resmi `https://wifi.gsb.gov.tr/` portalının
/// **Son Hareketler Listesi** ekranından **yalnızca `Yurt Adı`** bilgisini canlı olarak okur.
///
/// Güvenlik ve gizlilik:
/// - SSL doğrulaması devre dışı bırakılmaz (`badCertificateCallback` tanımlanmaz).
/// - Hiçbir kullanıcı adı, şifre, T.C. Kimlik No veya çerez saklanmaz/günlüklenmez.
/// - Oturum henüz açılmamışsa veya ağ GSB Wi-Fi değilse sessizce `null` döner.
Future<String?> fetchGsbLastActionsDormName({Duration timeout = const Duration(seconds: 6)}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  final jar = <String, String>{};
  try {
    // 1. Portal ana sayfasını oku (GSB Wi-Fi oturumu açıksa buton doğrudan gelir).
    final r1Req = await client.getUrl(Uri.parse(_portalBase)).timeout(timeout);
    r1Req.headers.set(HttpHeaders.userAgentHeader, _ua);
    r1Req.headers.set(HttpHeaders.acceptHeader, 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8');
    r1Req.headers.set(HttpHeaders.acceptLanguageHeader, 'tr-TR,tr;q=0.9,en;q=0.7');
    final r1 = await r1Req.close().timeout(timeout);
    _mergeCookies(jar, r1);
    if (r1.statusCode < 200 || r1.statusCode >= 300) return null;
    final html1 = await r1.transform(utf8.decoder).join().timeout(timeout);

    // Ana sayfa zaten Son Hareketler tablosu içeriyorsa doğrudan döndür.
    final direct = GsbPortalDormParser.parseLastActionsDormName(html1);
    if (direct != null) return direct;

    final viewState = GsbPortalDormParser.extractViewState(html1);
    final btnId = GsbPortalDormParser.findLastActionsButtonId(html1);
    if (viewState == null || btnId == null) return null;

    // 2. Standart PrimeFaces AJAX buton isteğiyle Son Hareketler Listesi tablosunu aç.
    final payload = <String, String>{
      'javax.faces.partial.ajax': 'true',
      'javax.faces.source': btnId,
      'javax.faces.partial.execute': '@all',
      'javax.faces.partial.render': '@all',
      btnId: btnId,
      'servisUpdateForm': 'servisUpdateForm',
      'javax.faces.ViewState': viewState,
    };
    final encodedBody = payload.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');

    final r2Req = await client.postUrl(Uri.parse(_portalIndex)).timeout(timeout);
    r2Req.headers.set(HttpHeaders.userAgentHeader, _ua);
    r2Req.headers.set(HttpHeaders.contentTypeHeader, 'application/x-www-form-urlencoded; charset=UTF-8');
    r2Req.headers.set(HttpHeaders.acceptHeader, 'application/xml, text/xml, text/html, */*; q=0.01');
    r2Req.headers.set('Faces-Request', 'partial/ajax');
    r2Req.headers.set('X-Requested-With', 'XMLHttpRequest');
    r2Req.headers.set(HttpHeaders.refererHeader, _portalBase);
    if (jar.isNotEmpty) r2Req.headers.set(HttpHeaders.cookieHeader, _cookieHeader(jar));
    r2Req.write(encodedBody);

    final r2 = await r2Req.close().timeout(timeout);
    _mergeCookies(jar, r2);
    if (r2.statusCode < 200 || r2.statusCode >= 300) return null;
    final body2 = await r2.transform(utf8.decoder).join().timeout(timeout);

    final fromAjax = GsbPortalDormParser.parseLastActionsDormName(body2);
    if (fromAjax != null) return fromAjax;

    // 3. Olası PrimeFaces yönlendirme yanıtını takip et.
    final redir = GsbPortalDormParser.extractPrimeFacesRedirect(body2);
    if (redir == null || redir.isEmpty) return null;
    final targetUri = Uri.parse(_portalBase).resolve(redir);
    if (targetUri.scheme != 'https' || targetUri.host != 'wifi.gsb.gov.tr') return null;

    final r3Req = await client.getUrl(targetUri).timeout(timeout);
    r3Req.headers.set(HttpHeaders.userAgentHeader, _ua);
    if (jar.isNotEmpty) r3Req.headers.set(HttpHeaders.cookieHeader, _cookieHeader(jar));
    final r3 = await r3Req.close().timeout(timeout);
    if (r3.statusCode < 200 || r3.statusCode >= 300) return null;
    final html3 = await r3.transform(utf8.decoder).join().timeout(timeout);
    return GsbPortalDormParser.parseLastActionsDormName(html3);
  } catch (_) {
    return null;
  } finally {
    client.close(force: false);
  }
}
