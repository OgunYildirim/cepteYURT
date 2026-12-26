import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/models.dart';

/// Android bildirim tepsisine ve zamanlanmış alarm/zamanlayıcı kanallarına
/// **cepteYURT** adına gerçek yerel sistem bildirimleri düşürür.
class LocalNotificationService {
  static const _channel = MethodChannel('tr.gov.cepteyurt/notifications');
  static bool _permRequested = false;
  static final Map<int, Timer> _foregroundTimers = {};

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

  /// Belirli bir tarih/saat için Android `AlarmManager` + uygulama içi zamanlayıcı kurar.
  /// Uygulama kapalı olsa bile Android üzerinde bildirim/alarm olarak çalar.
  static Future<void> schedule({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    bool isAlarm = false,
    VoidCallback? onForegroundFire,
  }) async {
    final safeId = id & 0x7FFFFFFF;
    final delay = scheduledAt.difference(DateTime.now());
    if (delay <= Duration.zero) {
      await show(id: safeId, title: title, body: body);
      onForegroundFire?.call();
      return;
    }

    _foregroundTimers[safeId]?.cancel();
    _foregroundTimers[safeId] = Timer(delay, () {
      _foregroundTimers.remove(safeId);
      onForegroundFire?.call();
    });

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<bool>('scheduleNotification', {
        'id': safeId,
        'title': title,
        'body': body,
        'triggerAtMillis': scheduledAt.millisecondsSinceEpoch,
        'isAlarm': isAlarm,
      });
    } catch (_) {}
  }

  static Future<void> cancel(int id) async {
    final safeId = id & 0x7FFFFFFF;
    _foregroundTimers.remove(safeId)?.cancel();
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<bool>('cancelNotification', {'id': safeId});
    } catch (_) {}
  }

  static ({String title, String body}) formatAppNotification(AppNotification n) {
    final prefix = switch (n.type) {
      'announcement' || 'admin_broadcast' => '📣 Yönetim Duyurusu',
      'admin_reply' => '💬 Talep Yanıtı',
      'admin_report' => '🚨 Yeni Şikayet',
      'ticket' || 'staff_ticket' => '🛠️ Talep Güncellemesi',
      'swap' => '🔄 Becayiş',
      'laundry' => '🧺 Çamaşırhane',
      'meal' => '🍽️ Yemek Menüsü',
      'message' => '💬 Yeni Mesaj',
      'post' => '📌 Topluluk İlanı',
      'forum' => '💬 Forum',
      'trust' => '🛡️ Güven Skoru',
      'competition' => '🏆 Yarışma Odası',
      'reminder' => '⏰ Hatırlatıcı',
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
