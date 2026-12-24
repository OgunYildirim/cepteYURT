import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';

/// Android bildirim tepsisine **cepteYURT** adına gerçek yerel sistem bildirimleri
/// düşürür (duyuru, mesaj, becayiş, yemek saati, çamaşırhane ve arıza).
class LocalNotificationService {
  static const _channel = MethodChannel('tr.gov.cepteyurt/notifications');
  static bool _permRequested = false;

  static Future<bool> requestPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    if (_permRequested) return true;
    _permRequested = true;
    try {
      final ok = await _channel.invokeMethod<bool>('requestPermission');
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> show({
    required String title,
    required String body,
    int? id,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<bool>('showNotification', {
        'id': id ?? (DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF),
        'title': title,
        'body': body,
      });
    } catch (_) {}
  }

  static ({String title, String body}) formatAppNotification(AppNotification n) {
    final prefix = switch (n.type) {
      'announcement' => '📢 Yurt Duyurusu',
      'ticket' || 'staff_ticket' => '🛠️ Arıza & Talep',
      'swap' => '🔄 Becayiş',
      'laundry' => '🧺 Çamaşırhane',
      'meal' => '🍽️ Yemek Menüsü',
      'message' => '💬 Yeni Mesaj',
      'post' => '📌 Topluluk İlanı',
      _ => '🔔 cepteYURT',
    };
    final title = '$prefix • ${n.title}';
    final body = (n.body ?? '').trim().isNotEmpty ? n.body!.trim() : 'Detayları görmek için cepteYURT’u aç.';
    return (title: title, body: body);
  }

  static Future<void> showForAppNotification(AppNotification n) {
    final formatted = formatAppNotification(n);
    return show(
      id: n.id.hashCode & 0x7FFFFFFF,
      title: formatted.title,
      body: formatted.body,
    );
  }
}
