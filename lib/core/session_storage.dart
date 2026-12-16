import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/demo_backend.dart';
import '../models/models.dart';

class SavedLocalSession {
  const SavedLocalSession({
    required this.role,
    required this.profile,
  });

  final UserRole role;
  final Profile profile;
}

/// Yerel modda (Supabase bağlı değilken) kullanıcının giriş/kayıt sonrası
/// uygulama kapatılıp yeniden açıldığında tekrar Login ekranına düşmeden
/// doğrudan kendi ana paneline dönmesini sağlayan kalıcı oturum deposu.
///
/// Not: Canlı Supabase modunda oturum JWT'si `supabase_flutter` tarafından
/// ayrıca cihaz depolamasında otomatik saklanır.
class SessionStorage {
  static const _kActive = 'cepteyurt_session_active';
  static const _kRole = 'cepteyurt_session_role';
  static const _kProfile = 'cepteyurt_session_profile';

  static Future<void> save(Profile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, dynamic>{
        'id': profile.id,
        'email': profile.email,
        'role': profile.role.name,
        'username': profile.username,
        'edu_email': profile.eduEmail,
        'is_edu_verified': profile.isEduVerified,
        'full_name': profile.fullName,
        'department': profile.department,
        'class_year': profile.classYear,
        'dormitory_id': profile.dormitoryId,
        'block_id': profile.blockId,
        'room_type': profile.roomType,
        'room_no': profile.roomNo,
        'pinned_modules': profile.pinned,
        'leave_quota_days': profile.leaveQuota,
        'curfew_reminder': profile.curfewReminder,
        'notification_prefs': profile.prefs,
        'is_verified': profile.isVerified,
        'is_blocked': profile.isBlocked,
        'registered_via_gsb': profile.registeredViaGsb,
        'registered_in_malatya': profile.registeredInMalatya,
        'registered_wifi_ssid': profile.registeredWifiSsid,
        'registered_lat': profile.registeredLat,
        'registered_lng': profile.registeredLng,
      };
      await prefs.setBool(_kActive, true);
      await prefs.setString(_kRole, profile.role.name);
      await prefs.setString(_kProfile, jsonEncode(payload));
    } catch (_) {
      // Test ortamı veya desteklenmeyen kanalda sessizce geç.
    }
  }

  static Future<SavedLocalSession?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_kActive) != true) return null;
      final roleRaw = prefs.getString(_kRole);
      final profileRaw = prefs.getString(_kProfile);
      if (roleRaw == null || profileRaw == null) return null;
      final map = jsonDecode(profileRaw) as Map<String, dynamic>;
      final role = roleFrom(roleRaw);
      final profile = Profile.fromJson(map);
      if (profile.isBlocked) {
        await clear();
        return null;
      }
      return SavedLocalSession(role: role, profile: profile);
    } catch (_) {
      return null;
    }
  }

  static void applyToDemoBackend(SavedLocalSession session) {
    final b = DemoBackend.instance;
    b.currentRole = session.role;
    switch (session.role) {
      case UserRole.student:
        b.studentProfile = session.profile;
      case UserRole.staff:
        b.staffProfile = session.profile;
      case UserRole.admin:
        b.adminProfile = session.profile;
    }
    final idx = b.managedUsers.indexWhere((u) => u.id == session.profile.id);
    if (idx != -1) {
      b.managedUsers[idx] = session.profile;
    } else {
      b.managedUsers.insert(0, session.profile);
    }
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kActive);
      await prefs.remove(_kRole);
      await prefs.remove(_kProfile);
    } catch (_) {}
  }
}
