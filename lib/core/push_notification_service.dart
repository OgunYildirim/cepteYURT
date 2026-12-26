import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

/// Uygulama kapalıyken veya arka plandayken gerçek uzaktan push bildirimlerini
/// (FCM + Supabase Edge Function) yöneten servis.
class PushNotificationService {
  static bool _initialized = false;
  static bool _firebaseReady = false;
  static String? _lastSyncedToken;
  static String? _lastSyncedUid;
  static StreamSubscription<String>? _tokenSub;
  static StreamSubscription<RemoteMessage>? _msgSub;

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> init() async {
    if (_initialized || !isSupportedPlatform) return;
    _initialized = true;

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (e) {
      debugPrint('PushNotificationService: Firebase init skipped ($e)');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await LocalNotificationService.requestPermission();

      _msgSub?.cancel();
      _msgSub = FirebaseMessaging.onMessage.listen((message) {
        final title = message.notification?.title ??
            message.data['title']?.toString() ??
            'cepteYURT';
        final body = message.notification?.body ??
            message.data['body']?.toString() ??
            '';
        if (title.isNotEmpty || body.isNotEmpty) {
          LocalNotificationService.show(
            id: message.messageId.hashCode & 0x7FFFFFFF,
            title: title,
            body: body,
          );
        }
      });

      _tokenSub?.cancel();
      // ignore: deprecated_member_use
      _tokenSub = messaging.onTokenRefresh.listen((newToken) {
        _lastSyncedToken = newToken;
        _upsertToken(newToken);
      });
      // ignore: deprecated_member_use
      final initialToken = await messaging.getToken();
      if (initialToken != null && initialToken.trim().isNotEmpty) {
        _lastSyncedToken = initialToken;
        await _upsertToken(initialToken);
      }
    } catch (e) {
      debugPrint('PushNotificationService setup error: $e');
    }
  }

  static Future<void> syncTokenForCurrentUser() async {
    if (!_firebaseReady || !isSupportedPlatform || !AppConfig.isConfigured) {
      return;
    }
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) return;
      // ignore: deprecated_member_use
      final token = _lastSyncedToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.trim().isEmpty) return;
      if (_lastSyncedToken == token && _lastSyncedUid == uid) return;
      _lastSyncedToken = token;
      await _upsertToken(token);
      _lastSyncedUid = uid;
    } catch (e) {
      debugPrint('PushNotificationService syncToken error: $e');
    }
  }

  static Future<void> removeCurrentToken() async {
    if (!_firebaseReady || !isSupportedPlatform || !AppConfig.isConfigured) {
      return;
    }
    try {
      final token = _lastSyncedToken;
      if (token == null || token.trim().isEmpty) return;
      await Supabase.instance.client.rpc(
        'delete_fcm_token',
        params: {'p_token': token.trim()},
      );
      _lastSyncedToken = null;
      _lastSyncedUid = null;
    } catch (_) {}
  }

  static Future<void> _upsertToken(String token) async {
    if (!AppConfig.isConfigured) return;
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null || token.trim().isEmpty) return;
    final platform =
        defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
    try {
      await Supabase.instance.client.rpc(
        'upsert_fcm_token',
        params: {
          'p_token': token.trim(),
          'p_platform': platform,
        },
      );
    } catch (e) {
      debugPrint('PushNotificationService upsert_fcm_token error: $e');
    }
  }
}
