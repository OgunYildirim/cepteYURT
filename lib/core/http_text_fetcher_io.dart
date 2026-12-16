import 'dart:convert';
import 'dart:io';

Future<String> fetchHttpText(String url, {Duration timeout = const Duration(seconds: 12)}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final req = await client.getUrl(Uri.parse(url)).timeout(timeout);
    req.headers.set(
      HttpHeaders.userAgentHeader,
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    );
    req.headers.set(HttpHeaders.acceptHeader, 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8');
    req.headers.set(HttpHeaders.acceptLanguageHeader, 'tr-TR,tr;q=0.9');
    final res = await req.close().timeout(timeout);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw HttpException('Sunucu yanıtı: HTTP ${res.statusCode}', uri: Uri.parse(url));
    }
    return await res.transform(utf8.decoder).join().timeout(timeout);
  } finally {
    client.close(force: false);
  }
}
