import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../core/gsb_wifi_service.dart';
import '../core/session_storage.dart';
import '../models/models.dart';
import 'demo_backend.dart';

const _uuid = Uuid();

class _MemoryAuthStorage extends GotrueAsyncStorage {
  final Map<String, String> _mem = {};
  @override
  Future<String?> getItem({required String key}) async => _mem[key];
  @override
  Future<void> setItem({required String key, required String value}) async => _mem[key] = value;
  @override
  Future<void> removeItem({required String key}) async => _mem.remove(key);
}

typedef Json = Map<String, dynamic>;
List<Json> _rows(dynamic r) => (r as List).cast<Json>();

/// Seçilen görsel: bayt dizisi + uzantı
class PickedImage {
  PickedImage(this.bytes, this.ext);
  final Uint8List bytes;
  final String ext;
}

Future<List<PickedImage>> pickImages({int max = 3}) async {
  final files = await ImagePicker().pickMultiImage(limit: max, maxWidth: 1600, imageQuality: 80);
  final out = <PickedImage>[];
  for (final f in files.take(max)) {
    final name = f.name.toLowerCase();
    final ext = name.contains('.') ? name.split('.').last : 'jpg';
    out.add(PickedImage(await f.readAsBytes(), ext));
  }
  return out;
}

// =====================================================================
// Kimlik, profil, yurtlar, duyurular, yemek, bilet, çamaşırhane, kantin, ulaşım
// =====================================================================
class CoreRepo {
  CoreRepo(this._c, [this.demo]);
  final SupabaseClient? _c;
  final DemoBackend? demo;

  SupabaseClient get c => _c!;
  bool get isDemo => demo != null;
  String get uid => isDemo ? demo!.currentProfile.id : c.auth.currentUser!.id;

  // ---- Kimlik
  Future<List<String>> gsbAllowedSsids() async {
    if (isDemo || _c == null) return defaultGsbSsidPatterns;
    try {
      final r = await c.from('app_settings').select('value').eq('key', 'gsb_allowed_ssids').maybeSingle();
      final val = r?['value'];
      if (val is List) {
        final list = val.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return defaultGsbSsidPatterns;
  }

  /// İlk öğrenci kaydı (v3: GSB Wi-Fi + Malatya konumu doğrulaması sonrasında çağrılır).
  /// `.edu.tr` zorunlu değildir; T.C. Kimlik No ve GSB Wi-Fi şifresi buraya ASLA gönderilmez.
  Future<void> studentRegister({
    required String email,
    required String password,
    required String wifiSsid,
    required bool inMalatya,
    String? fullName,
    String? detectedDormName,
    double? lat,
    double? lng,
  }) async {
    final e = email.trim().toLowerCase();
    if (isDemo) {
      demo!.registerStudentDemo(
        email: e,
        password: password,
        wifiSsid: wifiSsid,
        inMalatya: inMalatya,
        fullName: fullName,
        detectedDormName: detectedDormName,
        lat: lat,
        lng: lng,
      );
      return;
    }
    await c.auth.signUp(
      email: e,
      password: password,
      data: {
        'registered_via_gsb': true,
        'registered_in_malatya': inMalatya,
        'registered_wifi_ssid': wifiSsid,
        if (fullName != null && fullName.trim().isNotEmpty) 'full_name': fullName.trim(),
        if (detectedDormName != null && detectedDormName.trim().isNotEmpty)
          'detected_dorm_name': detectedDormName.trim(),
        'registered_lat': ?lat,
        'registered_lng': ?lng,
      },
    );
  }

  /// İsteğe bağlı `.edu.tr` doğrulama kodu gönderimi:
  /// Kullanıcının şahsi giriş e-postasını değiştirmeden `.edu.tr` adresine 6 haneli OTP gönderir.
  GoTrueClient _isolatedAuthClient() {
    final baseUrl = c.rest.url.replaceFirst(RegExp(r'/rest/v1/?$'), '');
    final apiKey = c.rest.headers['apikey'] ?? const String.fromEnvironment('SUPABASE_ANON_KEY');
    return GoTrueClient(
      url: '$baseUrl/auth/v1',
      headers: {'apikey': apiKey},
      asyncStorage: _MemoryAuthStorage(),
    );
  }

  Future<void> sendEduVerificationOtp(String eduEmail) async {
    final e = eduEmail.trim().toLowerCase();
    if (!e.endsWith('.edu.tr')) {
      throw Exception('Lütfen .edu.tr uzantılı bir üniversite e-postası girin.');
    }
    if (isDemo) return;
    await _isolatedAuthClient().signInWithOtp(email: e, shouldCreateUser: true);
  }

  Future<void> confirmEduVerificationOtp(String eduEmail, String code) async {
    final e = eduEmail.trim().toLowerCase();
    if (isDemo) {
      demo!.verifyOptionalEduDemo(eduEmail: e, code: code);
      return;
    }
    final token = code.trim();
    if (token.length != 6) {
      throw Exception('Lütfen 6 haneli doğrulama kodunu eksiksiz girin.');
    }
    final auth = _isolatedAuthClient();
    try {
      await auth.verifyOTP(email: e, token: token, type: OtpType.email);
    } on AuthException {
      await auth.verifyOTP(email: e, token: token, type: OtpType.signup);
    }
    await c.rpc('verify_student_edu_email', params: {'p_edu_email': e});
  }

  Future<void> verifySignupOtp(String email, String code) async {
    final e = email.trim().toLowerCase();
    if (isDemo) {
      demo!.verifySignupOtpDemo(email: e, code: code);
      return;
    }
    await c.auth.verifyOTP(email: e, token: code.trim(), type: OtpType.signup);
  }

  /// Kayıtlı öğrenci girişi (herhangi bir ağdan çalışır, GSB Wi-Fi zorunlu değildir).
  Future<void> studentSignIn(String email, String password) async {
    final e = email.trim().toLowerCase();
    if (isDemo) {
      demo!.signInStudentDemo(email: e, password: password);
      return;
    }
    await c.auth.signInWithPassword(email: e, password: password);
  }

  Future<void> sendOtp(String email) async {
    if (isDemo) return;
    await c.auth.signInWithOtp(email: email.trim().toLowerCase(), shouldCreateUser: false);
  }

  Future<void> verifyOtp(String email, String code) async {
    if (isDemo) return;
    await c.auth.verifyOTP(email: email.trim().toLowerCase(), token: code.trim(), type: OtpType.email);
  }

  /// Admin ve yurt memuru girişi: kullanıcı adı veya kurumsal e-posta + şifre.
  /// GSB Wi-Fi veya `.edu.tr` kontrolü yapılmaz.
  Future<UserRole?> staffSignIn(String identifier, String password) async {
    final id = identifier.trim().toLowerCase();
    if (isDemo) {
      return demo!.signInStaffDemo(identifier: id, password: password);
    }
    String email = id;
    if (!id.contains('@')) {
      final resolved = await c.rpc('resolve_staff_email', params: {'p_identifier': id});
      if (resolved == null || resolved.toString().trim().isEmpty) {
        throw Exception('Bu kullanıcı adı ile tanımlı personel veya yönetici bulunamadı.');
      }
      email = resolved.toString().trim().toLowerCase();
    }
    await c.auth.signInWithPassword(email: email, password: password);
    final p = await fetchProfile();
    return p?.role;
  }

  Future<void> signOut() async {
    await SessionStorage.clear();
    if (isDemo) return;
    await c.auth.signOut();
  }

  /// App Store & Google Play uyumlu uygulama içi kalıcı hesap silme.
  Future<void> deleteAccount() async {
    await SessionStorage.clear();
    if (isDemo) {
      demo!.deleteAccount(uid);
      return;
    }
    await c.rpc('delete_my_account');
    await c.auth.signOut();
  }

  // ---- Profil
  Future<Profile?> fetchProfile() async {
    if (isDemo) return demo!.currentProfile;
    final u = c.auth.currentUser;
    if (u == null) return null;
    final r = await c.from('profiles').select().eq('id', u.id).maybeSingle();
    return r == null ? null : Profile.fromJson(r);
  }

  Future<void> updateProfile(Json values) async {
    if (isDemo) {
      final p = demo!.currentProfile;
      demo!.currentProfile = Profile(
        id: p.id,
        email: p.email,
        username: p.username,
        eduEmail: p.eduEmail,
        isEduVerified: p.isEduVerified,
        role: p.role,
        fullName: (values['full_name'] as String?) ?? p.fullName,
        department: (values['department'] as String?) ?? p.department,
        classYear: (values['class_year'] as int?) ?? p.classYear,
        dormitoryId: (values['dormitory_id'] as String?) ?? p.dormitoryId,
        blockId: values.containsKey('block_id') ? values['block_id'] as String? : p.blockId,
        roomType: values.containsKey('room_type') ? values['room_type'] as String? : p.roomType,
        roomNo: values.containsKey('room_no') ? values['room_no'] as String? : p.roomNo,
        pinned: (values['pinned_modules'] as List?)?.cast<String>() ?? p.pinned,
        leaveQuota: (values['leave_quota_days'] as int?) ?? p.leaveQuota,
        curfewReminder: values.containsKey('curfew_reminder') ? values['curfew_reminder'] as String? : p.curfewReminder,
        prefs: (values['notification_prefs'] as Map?)?.cast<String, dynamic>() ?? p.prefs,
        isVerified: p.isVerified,
        isBlocked: p.isBlocked,
        registeredViaGsb: p.registeredViaGsb,
        registeredInMalatya: p.registeredInMalatya,
        registeredWifiSsid: p.registeredWifiSsid,
        registeredLat: p.registeredLat,
        registeredLng: p.registeredLng,
      );
      demo!.publicProfiles[p.id] = PublicProfile(
        id: p.id,
        fullName: demo!.currentProfile.fullName,
        department: demo!.currentProfile.department,
        classYear: demo!.currentProfile.classYear,
        isVerified: true,
      );
      return;
    }
    await c.from('profiles').update(values).eq('id', uid);
  }

  Future<void> setPinned(List<String> ids) => updateProfile({'pinned_modules': ids});

  Future<void> setPrefs(Json prefs) => updateProfile({'notification_prefs': prefs});

  Future<Map<String, PublicProfile>> profilesByIds(Iterable<String> ids) async {
    final list = ids.toSet().toList();
    if (list.isEmpty) return {};
    if (isDemo) {
      return {for (final id in list) if (demo!.publicProfiles[id] != null) id: demo!.publicProfiles[id]!};
    }
    final r = await c.from('public_profiles').select().inFilter('id', list);
    return {for (final j in _rows(r)) j['id'] as String: PublicProfile.fromJson(j)};
  }

  // ---- Yurtlar
  Future<List<Dormitory>> dorms() async {
    if (isDemo) return List<Dormitory>.from(demo!.dorms);
    try {
      final r = await c.from('dormitories').select().eq('is_active', true).order('name');
      final list = _rows(r).map(Dormitory.fromJson).toList();
      if (list.isNotEmpty) return list;
    } catch (_) {
      // İlk kayıtta (anonim oturum) RLS henüz açılmadıysa yerel yurt listesini kullan.
    }
    return List<Dormitory>.from(DemoBackend.instance.dorms);
  }

  Future<List<DormBlock>> blocks(String dormId) async {
    if (isDemo) return List<DormBlock>.from(demo!.blocksByDorm[dormId] ?? const []);
    final r = await c.from('dorm_blocks').select().eq('dormitory_id', dormId).order('name');
    return _rows(r).map(DormBlock.fromJson).toList();
  }

  Future<void> updateDormContact(String dormId, {String? phone, String? address, String? nearestStop}) async {
    if (isDemo) {
      final idx = demo!.dorms.indexWhere((d) => d.id == dormId);
      if (idx != -1) {
        final d = demo!.dorms[idx];
        demo!.dorms[idx] = Dormitory(
          id: d.id,
          name: d.name,
          type: d.type,
          address: address ?? d.address,
          district: d.district,
          postalCode: d.postalCode,
          lat: d.lat,
          lng: d.lng,
          phone: phone ?? d.phone,
          nearestStop: nearestStop ?? d.nearestStop,
          laundryCount: d.laundryCount,
        );
      }
      return;
    }
    await c.from('dormitories').update({'phone': phone, 'address': address, 'nearest_stop': nearestStop}).eq('id', dormId);
  }

  Future<void> updateDormAdmin(
    String dormId, {
    required String name,
    required String address,
    String? phone,
    String? nearestStop,
    double? lat,
    double? lng,
    required int laundryCount,
    int? dryerCount,
  }) async {
    if (isDemo) {
      final idx = demo!.dorms.indexWhere((d) => d.id == dormId);
      if (idx != -1) {
        final d = demo!.dorms[idx];
        final nextDryer = dryerCount ?? d.dryerCount;
        demo!.dorms[idx] = Dormitory(
          id: d.id,
          name: name,
          type: d.type,
          address: address,
          district: d.district,
          postalCode: d.postalCode,
          lat: lat,
          lng: lng,
          phone: phone,
          nearestStop: nearestStop,
          laundryCount: laundryCount,
          dryerCount: nextDryer,
        );
        final current = demo!.machinesByDorm[dormId] ?? [];
        final byKey = {for (final m in current) '${m.kind}-${m.number}': m};
        demo!.machinesByDorm[dormId] = [
          for (var n = 1; n <= laundryCount; n++)
            byKey['camasir-$n'] ?? LaundryMachine(id: '$dormId-m-$n', number: n, kind: 'camasir', status: 'bos'),
          for (var n = 1; n <= nextDryer; n++)
            byKey['kurutma-$n'] ?? LaundryMachine(id: '$dormId-d-$n', number: n, kind: 'kurutma', status: 'bos'),
        ];
        demo!.notifyMachines();
      }
      return;
    }
    final payload = <String, dynamic>{
      'name': name,
      'address': address,
      'phone': phone,
      'nearest_stop': nearestStop,
      'lat': lat,
      'lng': lng,
      'laundry_machine_count': laundryCount,
      'dryer_machine_count': ?dryerCount,
    };
    try {
      await c.from('dormitories').update(payload).eq('id', dormId);
    } catch (_) {
      payload.remove('dryer_machine_count');
      await c.from('dormitories').update(payload).eq('id', dormId);
    }
  }

  Future<void> createDorm({
    required String name,
    required String type,
    required String address,
    required String district,
    String? postalCode,
    String? phone,
    String? nearestStop,
    double? lat,
    double? lng,
    int laundryCount = 17,
    int dryerCount = 8,
  }) async {
    if (isDemo) {
      final id = 'dorm-${_uuid.v4().substring(0, 8)}';
      demo!.dorms.add(Dormitory(
        id: id,
        name: name,
        type: type,
        address: address,
        district: district,
        postalCode: postalCode,
        lat: lat,
        lng: lng,
        phone: phone,
        nearestStop: nearestStop,
        laundryCount: laundryCount,
        dryerCount: dryerCount,
      ));
      demo!.blocksByDorm[id] = [
        DormBlock(id: '$id-a', dormitoryId: id, name: 'A Blok'),
        DormBlock(id: '$id-b', dormitoryId: id, name: 'B Blok'),
      ];
      demo!.machinesByDorm[id] = [
        for (var n = 1; n <= laundryCount; n++)
          LaundryMachine(id: '$id-m-$n', number: n, kind: 'camasir', status: 'bos'),
        for (var n = 1; n <= dryerCount; n++)
          LaundryMachine(id: '$id-d-$n', number: n, kind: 'kurutma', status: 'bos'),
      ];
      return;
    }
    final payload = <String, dynamic>{
      'name': name,
      'dorm_type': type,
      'address': address,
      'district': district,
      'postal_code': postalCode,
      'phone': phone,
      'nearest_stop': nearestStop,
      'lat': lat,
      'lng': lng,
      'laundry_machine_count': laundryCount,
      'dryer_machine_count': dryerCount,
    };
    try {
      await c.from('dormitories').insert(payload);
    } catch (_) {
      payload.remove('dryer_machine_count');
      await c.from('dormitories').insert(payload);
    }
  }

  Future<List<Profile>> adminProfiles() async {
    if (isDemo) return List<Profile>.from(demo!.managedUsers);
    final r = await c.from('profiles').select().order('created_at', ascending: false);
    return _rows(r).map(Profile.fromJson).toList();
  }

  Future<void> adminUpdateUser({
    required String userId,
    required UserRole role,
    required bool isBlocked,
    String? dormitoryId,
  }) async {
    if (isDemo) {
      final idx = demo!.managedUsers.indexWhere((u) => u.id == userId);
      if (idx != -1) {
        final u = demo!.managedUsers[idx];
        demo!.managedUsers[idx] = Profile(
          id: u.id,
          email: u.email,
          username: u.username,
          eduEmail: u.eduEmail,
          isEduVerified: u.isEduVerified,
          role: role,
          fullName: u.fullName,
          department: u.department,
          classYear: u.classYear,
          dormitoryId: dormitoryId ?? u.dormitoryId,
          blockId: u.blockId,
          roomType: u.roomType,
          roomNo: u.roomNo,
          pinned: u.pinned,
          leaveQuota: u.leaveQuota,
          trustScore: u.trustScore,
          curfewReminder: u.curfewReminder,
          prefs: u.prefs,
          isVerified: u.isVerified,
          isBlocked: isBlocked,
          registeredViaGsb: u.registeredViaGsb,
          registeredInMalatya: u.registeredInMalatya,
          registeredWifiSsid: u.registeredWifiSsid,
          registeredLat: u.registeredLat,
          registeredLng: u.registeredLng,
        );
      }
      return;
    }
    await c.from('profiles').update({
      'role': role.name,
      'is_blocked': isBlocked,
      'dormitory_id': ?dormitoryId,
    }).eq('id', userId);
  }

  Future<List<TrustScoreLog>> trustScoreLogs({String? userId}) async {
    final targetId = userId ?? uid;
    if (isDemo) {
      return demo!.trustScoreLogs.where((l) => l.userId == targetId).toList();
    }
    try {
      final r = await c
          .from('trust_score_logs')
          .select()
          .eq('user_id', targetId)
          .order('created_at', ascending: false)
          .limit(30);
      return _rows(r).map(TrustScoreLog.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<int> adminAdjustTrustScore({
    required String userId,
    required int delta,
    required String reason,
    String sourceType = 'manual',
    String? sourceId,
  }) async {
    if (isDemo) {
      return demo!.adjustTrustScore(
        userId: userId,
        delta: delta,
        reason: reason,
        sourceType: sourceType,
        sourceId: sourceId,
        adminId: uid,
      );
    }
    final res = await c.rpc('admin_adjust_trust_score', params: {
      'p_user_id': userId,
      'p_delta': delta,
      'p_reason': reason.trim(),
      'p_source_type': sourceType,
      'p_source_id': sourceId,
    });
    return (res as num).toInt();
  }

  Future<int> adminRevertTrustScoreLog(String logId) async {
    if (isDemo) {
      return demo!.revertTrustScoreLog(logId, adminId: uid);
    }
    final res = await c.rpc('admin_revert_trust_score_log', params: {'p_log_id': logId});
    return (res as num).toInt();
  }

  // ---- Duyurular
  Future<List<Announcement>> announcements(String dormId, {int limit = 50}) async {
    if (isDemo) {
      return demo!.announcements.where((a) => a.dormitoryId == dormId).take(limit).toList();
    }
    final r = await c.from('announcements').select().eq('dormitory_id', dormId).order('published_at', ascending: false).limit(limit);
    return _rows(r).map(Announcement.fromJson).toList();
  }

  Future<void> saveAnnouncement({
    String? id,
    required String dormId,
    required String title,
    required String body,
    required String category,
    required bool urgent,
    required bool featured,
    required List<String> blockIds,
    PickedImage? image,
    String? existingImage,
  }) async {
    if (isDemo) {
      final a = Announcement(
        id: id ?? 'ann-${_uuid.v4()}',
        dormitoryId: dormId,
        title: title,
        body: body,
        category: category,
        publishedAt: DateTime.now(),
        imageUrl: existingImage,
        isUrgent: urgent,
        isFeatured: featured || urgent,
        targetBlockIds: blockIds,
      );
      if (id == null) {
        demo!.announcements.insert(0, a);
        demo!.pushNotification('announcement', urgent ? '🚨 $title' : title, body);
      } else {
        final idx = demo!.announcements.indexWhere((e) => e.id == id);
        if (idx != -1) demo!.announcements[idx] = a;
      }
      return;
    }
    var imageUrl = existingImage;
    if (image != null) {
      final path = '$dormId/${_uuid.v4()}.${image.ext}';
      await c.storage.from('announcement-images').uploadBinary(path, image.bytes);
      imageUrl = c.storage.from('announcement-images').getPublicUrl(path);
    }
    final values = {
      'dormitory_id': dormId,
      'title': title,
      'body': body,
      'category': category,
      'is_urgent': urgent,
      'is_featured': featured || urgent,
      'target_block_ids': blockIds,
      'image_url': imageUrl,
    };
    if (id == null) {
      await c.from('announcements').insert(values);
    } else {
      await c.from('announcements').update(values).eq('id', id);
    }
  }

  Future<void> deleteAnnouncement(String id) async {
    if (isDemo) {
      demo!.announcements.removeWhere((a) => a.id == id);
      return;
    }
    await c.from('announcements').delete().eq('id', id);
  }

  // ---- Yemek
  Future<List<Meal>> meals(String dormId, DateTime from, DateTime to) async {
    if (isDemo) {
      return demo!.meals
          .where((m) => demo!.mealDorm[m.id] == dormId && !m.date.isBefore(from) && !m.date.isAfter(to))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
    }
    final r = await c
        .from('meals')
        .select()
        .eq('dormitory_id', dormId)
        .gte('meal_date', _d(from))
        .lte('meal_date', _d(to))
        .order('meal_date');
    return _rows(r).map(Meal.fromJson).toList();
  }

  Future<Map<String, MealStats>> mealStats(List<String> ids) async {
    if (ids.isEmpty) return {};
    if (isDemo) {
      return {for (final id in ids) id: demo!.mealStatsMap[id] ?? MealStats()};
    }
    final r = await c.from('meal_stats').select().inFilter('meal_id', ids);
    return {for (final j in _rows(r)) j['meal_id'] as String: MealStats.fromJson(j)};
  }

  Future<Map<String, int>> myRatings(List<String> ids) async {
    if (ids.isEmpty) return {};
    if (isDemo) {
      return {for (final id in ids) if (demo!.myRatingsMap[id] != null) id: demo!.myRatingsMap[id]!};
    }
    final r = await c.from('meal_ratings').select().eq('user_id', uid).inFilter('meal_id', ids);
    return {for (final j in _rows(r)) j['meal_id'] as String: j['rating'] as int};
  }

  Future<Map<String, bool>> myAttendance(List<String> ids) async {
    if (ids.isEmpty) return {};
    if (isDemo) {
      return {for (final id in ids) if (demo!.myAttendanceMap[id] != null) id: demo!.myAttendanceMap[id]!};
    }
    final r = await c.from('meal_attendance').select().eq('user_id', uid).inFilter('meal_id', ids);
    return {for (final j in _rows(r)) j['meal_id'] as String: j['ate_in_cafeteria'] as bool};
  }

  Future<void> rateMeal(String mealId, int rating) async {
    if (isDemo) {
      final prev = demo!.myRatingsMap[mealId];
      demo!.myRatingsMap[mealId] = rating;
      final s = demo!.mealStatsMap[mealId] ?? MealStats();
      if (prev != null && s.count > 0) {
        final total = (s.avg * s.count) - prev + rating;
        demo!.mealStatsMap[mealId] = MealStats(avg: total / s.count, count: s.count, ateIn: s.ateIn, ateOut: s.ateOut);
      } else {
        final total = s.avg * s.count + rating;
        demo!.mealStatsMap[mealId] = MealStats(avg: total / (s.count + 1), count: s.count + 1, ateIn: s.ateIn, ateOut: s.ateOut);
      }
      return;
    }
    await c.from('meal_ratings').upsert(
      {'meal_id': mealId, 'user_id': uid, 'rating': rating},
      onConflict: 'meal_id,user_id',
    );
  }

  Future<void> setAttendance(String mealId, bool inCafeteria) async {
    if (isDemo) {
      final prev = demo!.myAttendanceMap[mealId];
      demo!.myAttendanceMap[mealId] = inCafeteria;
      final s = demo!.mealStatsMap[mealId] ?? MealStats();
      var ateIn = s.ateIn;
      var ateOut = s.ateOut;
      if (prev == true) ateIn--;
      if (prev == false) ateOut--;
      if (inCafeteria) {
        ateIn++;
      } else {
        ateOut++;
      }
      demo!.mealStatsMap[mealId] = MealStats(avg: s.avg, count: s.count, ateIn: ateIn, ateOut: ateOut);
      return;
    }
    await c
        .from('meal_attendance')
        .upsert({'meal_id': mealId, 'user_id': uid, 'ate_in_cafeteria': inCafeteria});
  }

  Future<void> saveMeal({required String dormId, required DateTime date, required String kind, required List<String> items, int? calories, String? note}) async {
    if (isDemo) {
      final d = DateTime(date.year, date.month, date.day);
      demo!.meals.removeWhere((m) => demo!.mealDorm[m.id] == dormId && m.date == d && m.kind == kind);
      final id = 'meal-${_uuid.v4()}';
      demo!.meals.add(Meal(id: id, date: d, kind: kind, items: items, calories: calories, note: note));
      demo!.mealDorm[id] = dormId;
      demo!.mealStatsMap.putIfAbsent(id, MealStats.new);
      return;
    }
    await c.from('meals').upsert({
      'dormitory_id': dormId,
      'meal_date': _d(date),
      'kind': kind,
      'items': items,
      'calories': calories,
      'note': note,
    }, onConflict: 'dormitory_id,meal_date,kind');
  }

  Future<void> deleteMeal(String id) async {
    if (isDemo) {
      demo!.meals.removeWhere((m) => m.id == id);
      return;
    }
    await c.from('meals').delete().eq('id', id);
  }

  Future<List<MealComment>> mealComments({
    required String dormId,
    required DateTime date,
    required String kind,
    required DateTime now,
  }) async {
    final day = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);
    if (day != today || !isMealCommentWindowOpen(kind, now)) {
      return const [];
    }
    if (isDemo) {
      return demo!.mealComments
          .where((m) =>
              m.dormitoryId == dormId &&
              m.kind == kind &&
              DateTime(m.mealDate.year, m.mealDate.month, m.mealDate.day) == today)
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    final r = await c
        .from('meal_comments')
        .select()
        .eq('dormitory_id', dormId)
        .eq('meal_date', _d(today))
        .eq('kind', kind)
        .order('created_at', ascending: false);
    return _rows(r).map(MealComment.fromJson).toList();
  }

  Future<void> addMealComment({
    required String dormId,
    String? mealId,
    required String kind,
    required String body,
    required DateTime now,
  }) async {
    if (!isMealCommentWindowOpen(kind, now)) {
      throw Exception('Bu öğün için yorum saati kapalı (${mealCommentWindowLabel(kind)}).');
    }
    final clean = body.trim();
    if (clean.length < 2) throw Exception('Yorum en az 2 karakter olmalıdır.');
    final today = DateTime(now.year, now.month, now.day);
    if (isDemo) {
      demo!.mealComments.insert(
        0,
        MealComment(
          id: 'mc-${_uuid.v4()}',
          dormitoryId: dormId,
          mealId: mealId,
          mealDate: today,
          kind: kind,
          userId: uid,
          body: clean,
          createdAt: now,
        ),
      );
      return;
    }
    await c.from('meal_comments').insert({
      'dormitory_id': dormId,
      'meal_id': ?mealId,
      'meal_date': _d(today),
      'kind': kind,
      'user_id': uid,
      'body': clean,
    });
  }

  Future<void> deleteMealComment(String id) async {
    if (isDemo) {
      demo!.mealComments.removeWhere((m) => m.id == id);
      return;
    }
    await c.from('meal_comments').delete().eq('id', id);
  }

  Future<List<MealRequest>> mealRequests() async {
    if (isDemo) {
      final list = List<MealRequest>.from(demo!.mealRequests);
      list.sort((a, b) => b.supportCount.compareTo(a.supportCount));
      return list;
    }
    final r = await c.from('meal_request_view').select().order('support_count', ascending: false).order('created_at', ascending: false);
    return _rows(r).map(MealRequest.fromJson).toList();
  }

  Future<void> addMealRequest(String dormId, String body) async {
    if (isDemo) {
      demo!.mealRequests.insert(
        0,
        MealRequest(id: 'mreq-${_uuid.v4()}', body: body, supportCount: 1, supportedByMe: true, isMine: true, createdAt: DateTime.now()),
      );
      return;
    }
    await c.from('meal_requests').insert({'dormitory_id': dormId, 'user_id': uid, 'body': body});
  }

  Future<void> toggleSupport(String requestId, bool supported) async {
    if (isDemo) {
      final idx = demo!.mealRequests.indexWhere((r) => r.id == requestId);
      if (idx != -1) {
        final r = demo!.mealRequests[idx];
        demo!.mealRequests[idx] = MealRequest(
          id: r.id,
          body: r.body,
          supportCount: r.supportCount + (supported ? -1 : 1),
          supportedByMe: !supported,
          isMine: r.isMine,
          createdAt: r.createdAt,
        );
      }
      return;
    }
    if (supported) {
      await c.from('meal_request_supports').delete().eq('request_id', requestId).eq('user_id', uid);
    } else {
      await c.from('meal_request_supports').insert({'request_id': requestId, 'user_id': uid});
    }
  }

  Future<void> deleteMealRequest(String id) async {
    if (isDemo) {
      demo!.mealRequests.removeWhere((r) => r.id == id);
      return;
    }
    await c.from('meal_requests').delete().eq('id', id);
  }

  // ---- Bilet (öğrenci)
  Future<List<Ticket>> myTickets() async {
    if (isDemo) {
      return demo!.tickets.where((t) => t.dormitoryId == demo!.studentProfile.dormitoryId).toList();
    }
    final r = await c.from('tickets').select().eq('user_id', uid).order('created_at', ascending: false);
    return _rows(r).map(Ticket.fromJson).toList();
  }

  Future<List<TicketEvent>> myTicketEvents(String ticketId) async {
    if (isDemo) return List<TicketEvent>.from(demo!.ticketEvents[ticketId] ?? const []);
    final r = await c.from('ticket_events').select().eq('ticket_id', ticketId).order('created_at');
    return _rows(r).map(TicketEvent.fromJson).toList();
  }

  Future<void> createTicket({
    required Profile me,
    required String kind,
    required String category,
    required String description,
    String? blockName,
    String? roomNo,
    bool anonymous = false,
    List<PickedImage> photos = const [],
  }) async {
    if (isDemo) {
      final id = 't-${_uuid.v4()}';
      final now = DateTime.now();
      final t = Ticket(
        id: id,
        dormitoryId: me.dormitoryId,
        kind: kind,
        category: category,
        description: description,
        status: TicketStatus.iletildi,
        createdAt: now,
        updatedAt: now,
        blockName: blockName,
        roomNo: anonymous ? null : roomNo,
        isAnonymous: anonymous,
        requesterName: anonymous ? null : me.fullName,
      );
      demo!.tickets.insert(0, t);
      demo!.ticketEvents[id] = [
        TicketEvent(id: 'te-${_uuid.v4()}', status: TicketStatus.iletildi, isStaff: false, message: 'Talebiniz iletildi.', createdAt: now),
      ];
      return;
    }
    final paths = <String>[];
    for (final p in photos.take(3)) {
      final path = '${me.dormitoryId}/$uid/${_uuid.v4()}.${p.ext}';
      await c.storage.from('ticket-photos').uploadBinary(path, p.bytes);
      paths.add(path);
    }
    await c.from('tickets').insert({
      'dormitory_id': me.dormitoryId,
      'user_id': uid,
      'kind': kind,
      'category': category,
      'block_name': blockName,
      'room_no': roomNo,
      'description': description,
      'photo_urls': paths,
      'is_anonymous': anonymous,
    });
  }

  Future<String> signedPhotoUrl(String path) async {
    if (isDemo) return path;
    return c.storage.from('ticket-photos').createSignedUrl(path, 3600);
  }

  // ---- Bilet (personel)
  Future<List<Ticket>> staffTickets() async {
    if (isDemo) return List<Ticket>.from(demo!.tickets);
    final r = await c.from('staff_tickets').select().order('created_at', ascending: false);
    return _rows(r).map(Ticket.fromJson).toList();
  }

  Future<List<TicketEvent>> staffTicketEvents(String ticketId) async {
    if (isDemo) return List<TicketEvent>.from(demo!.ticketEvents[ticketId] ?? const []);
    final r = await c.from('staff_ticket_events').select().eq('ticket_id', ticketId).order('created_at');
    return _rows(r).map(TicketEvent.fromJson).toList();
  }

  Future<void> respondTicket(String ticketId, TicketStatus status, String? message) async {
    if (isDemo) {
      final idx = demo!.tickets.indexWhere((t) => t.id == ticketId);
      if (idx != -1) {
        final t = demo!.tickets[idx];
        demo!.tickets[idx] = Ticket(
          id: t.id,
          dormitoryId: t.dormitoryId,
          kind: t.kind,
          category: t.category,
          description: t.description,
          status: status,
          createdAt: t.createdAt,
          updatedAt: DateTime.now(),
          blockName: t.blockName,
          roomNo: t.roomNo,
          photoUrls: t.photoUrls,
          isAnonymous: t.isAnonymous,
          requesterName: t.requesterName,
        );
        final msg = (message ?? '').trim().isEmpty ? null : message!.trim();
        demo!.ticketEvents.putIfAbsent(ticketId, () => []).add(
              TicketEvent(id: 'te-${_uuid.v4()}', status: status, isStaff: true, message: msg, createdAt: DateTime.now()),
            );
        demo!.pushNotification('ticket', 'Talebiniz güncellendi (${status.label})', msg ?? t.category);
      }
      return;
    }
    await c.rpc('staff_respond_ticket', params: {'p_ticket': ticketId, 'p_status': status.db, 'p_message': message});
  }

  Future<void> addStudentTicketNote(String ticketId, TicketStatus currentStatus, String message) async {
    final clean = message.trim();
    if (clean.isEmpty) return;
    if (isDemo) {
      demo!.ticketEvents.putIfAbsent(ticketId, () => []).add(
            TicketEvent(id: 'te-${_uuid.v4()}', status: currentStatus, isStaff: false, message: clean, createdAt: DateTime.now()),
          );
      return;
    }
    await c.from('ticket_events').insert({
      'ticket_id': ticketId,
      'author_id': uid,
      'author_is_staff': false,
      'status': currentStatus.db,
      'message': clean,
    });
  }

  // ---- Çamaşırhane
  Stream<List<LaundryMachine>> machinesStream(String dormId) {
    if (isDemo) return demo!.watchMachines(dormId);
    return c
        .from('laundry_machines')
        .stream(primaryKey: ['id'])
        .eq('dormitory_id', dormId)
        .map((rows) => (rows.map(LaundryMachine.fromJson).toList()..sort((a, b) => a.number.compareTo(b.number))));
  }

  Future<Set<String>> myActiveMachineIds() async {
    if (isDemo) return Set<String>.from(demo!.myActiveMachines);
    final r = await c
        .from('laundry_sessions')
        .select('machine_id')
        .eq('user_id', uid)
        .isFilter('released_at', null)
        .gt('ends_at', DateTime.now().toUtc().toIso8601String());
    return _rows(r).map((j) => j['machine_id'] as String).toSet();
  }

  Future<void> startLaundry(String machineId, int minutes) async {
    if (isDemo) {
      if (demo!.myActiveMachines.isNotEmpty) {
        throw Exception('Aynı anda en fazla 1 makineyi kullanabilirsiniz.');
      }
      for (final list in demo!.machinesByDorm.values) {
        final idx = list.indexWhere((m) => m.id == machineId);
        if (idx != -1) {
          final m = list[idx];
          if (m.isBroken) throw Exception('Bu makine arızalı.');
          list[idx] = LaundryMachine(id: m.id, number: m.number, kind: m.kind, status: 'dolu', endsAt: DateTime.now().add(Duration(minutes: minutes)));
          demo!.myActiveMachines.add(machineId);
          demo!.notifyMachines();
          return;
        }
      }
      return;
    }
    await c.rpc('start_laundry', params: {'p_machine': machineId, 'p_minutes': minutes});
  }

  Future<void> finishLaundry(String machineId) async {
    if (isDemo) {
      for (final list in demo!.machinesByDorm.values) {
        final idx = list.indexWhere((m) => m.id == machineId);
        if (idx != -1) {
          final m = list[idx];
          list[idx] = LaundryMachine(id: m.id, number: m.number, kind: m.kind, status: 'bos');
          demo!.myActiveMachines.remove(machineId);
          demo!.notifyMachines();
          return;
        }
      }
      return;
    }
    await c.rpc('finish_laundry', params: {'p_machine': machineId});
  }

  Future<void> staffSetMachine(String machineId, String status) async {
    if (isDemo) {
      for (final list in demo!.machinesByDorm.values) {
        final idx = list.indexWhere((m) => m.id == machineId);
        if (idx != -1) {
          final m = list[idx];
          list[idx] = LaundryMachine(id: m.id, number: m.number, kind: m.kind, status: status);
          demo!.myActiveMachines.remove(machineId);
          demo!.notifyMachines();
          return;
        }
      }
      return;
    }
    await c.rpc('staff_set_machine_status', params: {'p_machine': machineId, 'p_status': status});
  }

  /// Öğrencilerin kısıt olmadan makineyi arızalı işaretlemesi veya arızayı kaldırması.
  Future<void> studentSetMachineFault(String machineId, {required bool broken}) async {
    final status = broken ? 'arizali' : 'bos';
    if (isDemo) {
      for (final list in demo!.machinesByDorm.values) {
        final idx = list.indexWhere((m) => m.id == machineId);
        if (idx != -1) {
          final m = list[idx];
          list[idx] = LaundryMachine(id: m.id, number: m.number, kind: m.kind, status: status);
          demo!.myActiveMachines.remove(machineId);
          demo!.notifyMachines();
          return;
        }
      }
      return;
    }
    try {
      await c.rpc('student_set_machine_status', params: {'p_machine': machineId, 'p_status': status});
    } catch (_) {
      await c.from('laundry_machines').update({'status': status, 'ends_at': null}).eq('id', machineId);
    }
  }

  // ---- Kantin
  Future<List<CanteenItem>> canteen(String dormId) async {
    if (isDemo) {
      return demo!.canteenItems
          .where((e) => e.dormitoryId == null || e.dormitoryId == dormId)
          .toList();
    }
    final r = await c
        .from('canteen_items')
        .select()
        .or('dormitory_id.is.null,dormitory_id.eq.$dormId')
        .order('category')
        .order('sort_order');
    return _rows(r).map(CanteenItem.fromJson).toList();
  }

  Future<void> saveCanteenItem({String? id, String? dormId, required String category, required String name, required double price}) async {
    if (isDemo) {
      final item = CanteenItem(id: id ?? 'c-${_uuid.v4()}', category: category, name: name, price: price, updatedAt: DateTime.now(), dormitoryId: dormId);
      if (id == null) {
        demo!.canteenItems.add(item);
      } else {
        final idx = demo!.canteenItems.indexWhere((e) => e.id == id);
        if (idx != -1) demo!.canteenItems[idx] = item;
      }
      return;
    }
    final v = {'dormitory_id': dormId, 'category': category, 'name': name, 'price': price};
    if (id == null) {
      await c.from('canteen_items').insert(v);
    } else {
      await c.from('canteen_items').update({'dormitory_id': dormId, 'category': category, 'name': name, 'price': price}).eq('id', id);
    }
  }

  Future<void> deleteCanteenItem(String id) async {
    if (isDemo) {
      demo!.canteenItems.removeWhere((e) => e.id == id);
      return;
    }
    await c.from('canteen_items').delete().eq('id', id);
  }

  // ---- Ulaşım
  Future<List<TransportRoute>> routes(String dormId) async {
    if (isDemo) return List<TransportRoute>.from(demo!.transportRoutes);
    final r = await c
        .from('transport_routes')
        .select('*, transport_departures(day_kind, departure_time)')
        .or('dormitory_id.is.null,dormitory_id.eq.$dormId')
        .order('name');
    return _rows(r).map(TransportRoute.fromJson).toList();
  }

  Future<void> saveTransportRoute({
    String? id,
    required String dormId,
    required String name,
    required String kind,
    String? direction,
    String? stopName,
    required List<String> weekday,
    required List<String> weekend,
  }) async {
    if (isDemo) {
      final route = TransportRoute(
        id: id ?? 'r-${_uuid.v4()}',
        name: name,
        kind: kind,
        direction: direction,
        stopName: stopName,
        weekday: weekday,
        weekend: weekend,
      );
      if (id == null) {
        demo!.transportRoutes.add(route);
      } else {
        final idx = demo!.transportRoutes.indexWhere((r) => r.id == id);
        if (idx != -1) demo!.transportRoutes[idx] = route;
      }
      return;
    }
    String routeId = id ?? '';
    if (id == null) {
      final inserted = await c
          .from('transport_routes')
          .insert({'dormitory_id': dormId, 'name': name, 'route_kind': kind, 'direction': direction, 'stop_name': stopName})
          .select('id')
          .single();
      routeId = inserted['id'] as String;
    } else {
      await c
          .from('transport_routes')
          .update({'name': name, 'route_kind': kind, 'direction': direction, 'stop_name': stopName})
          .eq('id', id);
      await c.from('transport_departures').delete().eq('route_id', id);
    }
    final rows = [
      for (final t in weekday) {'route_id': routeId, 'day_kind': 'weekday', 'departure_time': t},
      for (final t in weekend) {'route_id': routeId, 'day_kind': 'weekend', 'departure_time': t},
    ];
    if (rows.isNotEmpty) {
      await c.from('transport_departures').insert(rows);
    }
  }

  Future<void> deleteTransportRoute(String id) async {
    if (isDemo) {
      demo!.transportRoutes.removeWhere((r) => r.id == id);
      return;
    }
    await c.from('transport_routes').delete().eq('id', id);
  }

  // ---- Bildirimler
  Future<List<AppNotification>> notifications() async {
    if (isDemo) return List<AppNotification>.from(demo!.notifications);
    final r = await c
        .from('notifications')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(100);
    return _rows(r).map(AppNotification.fromJson).toList();
  }

  Future<List<AppNotification>> adminSentNotifications() async {
    const adminTypes = ['admin_broadcast', 'reminder', 'admin_reply'];
    if (isDemo) {
      return demo!.notifications
          .where((n) => adminTypes.contains(n.type))
          .toList();
    }
    final r = await c
        .from('notifications')
        .select()
        .inFilter('type', adminTypes)
        .order('created_at', ascending: false)
        .limit(300);
    return _rows(r).map(AppNotification.fromJson).toList();
  }

  Future<void> sendAdminNotification({
    required String userId,
    required String title,
    required String body,
  }) async {
    if (userId.isEmpty) return;
    final data = <String, dynamic>{'scope': 'user', 'batch_id': _uuid.v4()};
    if (isDemo) {
      demo!.notifications.insert(
        0,
        AppNotification(
          id: 'n-${_uuid.v4()}',
          userId: userId,
          type: 'admin_reply',
          title: title,
          body: body,
          data: data,
          isRead: false,
          createdAt: DateTime.now(),
        ),
      );
      return;
    }
    await c.from('notifications').insert({
      'user_id': userId,
      'type': 'admin_reply',
      'title': title,
      'body': body,
      'data': data,
    });
  }

  Future<int> sendBroadcastNotification({
    String? dormId,
    String? userId,
    required String title,
    required String body,
    DateTime? scheduledAt,
    bool isAlarm = false,
  }) async {
    final hasUser = userId != null && userId.isNotEmpty;
    final data = <String, dynamic>{
      'batch_id': _uuid.v4(),
      'scope': hasUser ? 'user' : (dormId != null ? 'dorm' : 'all'),
      'dorm_id': ?dormId,
      if (scheduledAt != null) 'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      if (isAlarm) 'is_alarm': true,
    };
    final type = scheduledAt != null ? 'reminder' : 'admin_broadcast';
    if (isDemo) {
      final targets = hasUser
          ? demo!.managedUsers.where((u) => u.id == userId).toList()
          : demo!.managedUsers
              .where((u) => u.role == UserRole.student && !u.isBlocked && (dormId == null || u.dormitoryId == dormId))
              .toList();
      if (targets.isEmpty && hasUser) {
        demo!.notifications.insert(
          0,
          AppNotification(
            id: 'n-${_uuid.v4()}',
            userId: userId,
            type: type,
            title: title,
            body: body,
            data: data,
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
        return 1;
      }
      for (final u in targets) {
        demo!.notifications.insert(
          0,
          AppNotification(
            id: 'n-${_uuid.v4()}',
            userId: u.id,
            type: type,
            title: title,
            body: body,
            data: data,
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      }
      return targets.length;
    }
    if (hasUser) {
      await c.from('notifications').insert({
        'user_id': userId,
        'type': type,
        'title': title,
        'body': body,
        'data': data,
      });
      return 1;
    }
    var q = c.from('profiles').select('id').eq('role', 'student').eq('is_blocked', false);
    if (dormId != null) q = q.eq('dormitory_id', dormId);
    final rows = _rows(await q);
    if (rows.isEmpty) return 0;
    await c.from('notifications').insert([
      for (final r in rows)
        {
          'user_id': r['id'],
          'type': type,
          'title': title,
          'body': body,
          'data': data,
        },
    ]);
    return rows.length;
  }

  Stream<int> unreadCount() {
    if (isDemo) return demo!.watchUnread();
    return c
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', uid)
        .map((rows) => rows.where((j) => j['is_read'] != true).length);
  }

  Future<void> markAllRead() async {
    if (isDemo) {
      for (var i = 0; i < demo!.notifications.length; i++) {
        final n = demo!.notifications[i];
        demo!.notifications[i] = AppNotification(
          id: n.id,
          userId: n.userId,
          type: n.type,
          title: n.title,
          body: n.body,
          data: n.data,
          isRead: true,
          createdAt: n.createdAt,
        );
      }
      return;
    }
    await c.from('notifications').update({'is_read': true}).eq('user_id', uid).eq('is_read', false);
  }

  Future<void> markNotificationRead(String id) async {
    if (isDemo) {
      final idx = demo!.notifications.indexWhere((n) => n.id == id);
      if (idx != -1) {
        final n = demo!.notifications[idx];
        demo!.notifications[idx] = AppNotification(
          id: n.id,
          userId: n.userId,
          type: n.type,
          title: n.title,
          body: n.body,
          data: n.data,
          isRead: true,
          createdAt: n.createdAt,
        );
      }
      return;
    }
    await c.from('notifications').update({'is_read': true}).eq('id', id).eq('user_id', uid);
  }

  Future<void> deleteNotification(String id) async {
    if (isDemo) {
      demo!.notifications.removeWhere((n) => n.id == id);
      return;
    }
    await c.from('notifications').delete().eq('id', id).eq('user_id', uid);
  }

  Future<void> deleteReadNotifications() async {
    if (isDemo) {
      demo!.notifications.removeWhere((n) => n.isRead);
      return;
    }
    await c.from('notifications').delete().eq('user_id', uid).eq('is_read', true);
  }

  Future<void> deleteAllNotifications() async {
    if (isDemo) {
      demo!.notifications.clear();
      return;
    }
    await c.from('notifications').delete().eq('user_id', uid);
  }

  // ---- Yurt Değişikliği Talepleri
  Future<List<DormChangeRequest>> myDormChangeRequests() async {
    if (isDemo) {
      return demo!.dormChangeRequests.where((r) => r.userId == uid).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    final r = await c
        .from('dorm_change_requests')
        .select()
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return _rows(r).map(DormChangeRequest.fromJson).toList();
  }

  Future<void> submitDormChangeRequest({
    required String requestedDormId,
    required String reason,
  }) async {
    final cleanReason = reason.trim();
    if (cleanReason.length < 5) {
      throw Exception('Lütfen en az 5 karakterlik geçerli bir sebep yazın.');
    }
    if (isDemo) {
      final me = demo!.currentProfile;
      final curDorm = demo!.dorms.where((d) => d.id == me.dormitoryId).firstOrNull;
      final reqDorm = demo!.dorms.where((d) => d.id == requestedDormId).firstOrNull;
      if (reqDorm == null) throw Exception('Yurt bulunamadı.');
      if (curDorm != null && curDorm.id == reqDorm.id) {
        throw Exception('Zaten bu yurtta kayıtlısın.');
      }
      if (curDorm != null && curDorm.type != reqDorm.type) {
        throw Exception('Erkek ve kız yurtları arasında geçiş yapılamaz.');
      }
      if (demo!.dormChangeRequests.any((r) => r.userId == uid && r.isPending)) {
        throw Exception('Zaten bekleyen bir yurt değişikliği talebin var.');
      }
      demo!.dormChangeRequests.insert(
        0,
        DormChangeRequest(
          id: 'dcr-${_uuid.v4()}',
          userId: uid,
          currentDormId: me.dormitoryId,
          requestedDormId: requestedDormId,
          reason: cleanReason,
          status: 'pending',
          createdAt: DateTime.now(),
        ),
      );
      return;
    }
    final me = await fetchProfile();
    await c.from('dorm_change_requests').insert({
      'user_id': uid,
      'current_dorm_id': me?.dormitoryId,
      'requested_dorm_id': requestedDormId,
      'reason': cleanReason,
    });
  }

  Future<List<DormChangeRequest>> adminDormChangeRequests() async {
    if (isDemo) {
      return List<DormChangeRequest>.from(demo!.dormChangeRequests)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    final r = await c
        .from('dorm_change_requests')
        .select()
        .order('created_at', ascending: false)
        .limit(200);
    return _rows(r).map(DormChangeRequest.fromJson).toList();
  }

  Future<void> resolveDormChangeRequest({
    required String requestId,
    required bool approve,
    String? adminNote,
  }) async {
    if (isDemo) {
      final idx = demo!.dormChangeRequests.indexWhere((r) => r.id == requestId);
      if (idx == -1) throw Exception('Talep bulunamadı.');
      final req = demo!.dormChangeRequests[idx];
      if (!req.isPending) throw Exception('Bu talep zaten sonuçlandırılmış.');
      if (approve && demo!.currentProfile.id == req.userId) {
        await updateProfile({
          'dormitory_id': req.requestedDormId,
          'block_id': null,
        });
      }
      demo!.dormChangeRequests[idx] = DormChangeRequest(
        id: req.id,
        userId: req.userId,
        currentDormId: req.currentDormId,
        requestedDormId: req.requestedDormId,
        reason: req.reason,
        status: approve ? 'approved' : 'rejected',
        adminNote: (adminNote ?? '').trim().isEmpty ? null : adminNote!.trim(),
        createdAt: req.createdAt,
        resolvedAt: DateTime.now(),
      );
      return;
    }
    await c.rpc('resolve_dorm_change_request', params: {
      'p_request_id': requestId,
      'p_approve': approve,
      'p_admin_note': adminNote,
    });
  }

  String _d(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

// =====================================================================
// Öğrenci Meydanı: becayiş, topluluk ilanları, sohbet, mekan, kişisel araçlar
// =====================================================================
class CommunityRepo {
  CommunityRepo(this._c, [this.demo]);
  final SupabaseClient? _c;
  final DemoBackend? demo;

  SupabaseClient get c => _c!;
  bool get isDemo => demo != null;
  String get uid => isDemo ? demo!.currentProfile.id : c.auth.currentUser!.id;

  // ---- Becayiş
  Future<List<SwapListing>> swapListings() async {
    if (isDemo) {
      final myDorm = demo!.currentProfile.dormitoryId;
      final myType = demo!.dorms.where((d) => d.id == myDorm).firstOrNull?.type;
      return demo!.swapListings
          .where((l) => l.status == 'active' && (myType == null || demo!.dorms.where((d) => d.id == l.fromDormId).firstOrNull?.type == myType))
          .toList();
    }
    final r = await c.from('swap_listings').select().eq('status', 'active').gt('expires_at', DateTime.now().toUtc().toIso8601String()).order('created_at', ascending: false);
    return _rows(r).map(SwapListing.fromJson).toList();
  }

  Future<SwapListing?> myActiveSwap() async {
    if (isDemo) {
      return demo!.swapListings.where((l) => l.userId == uid && l.status == 'active').firstOrNull;
    }
    final r = await c.from('swap_listings').select().eq('user_id', uid).eq('status', 'active').maybeSingle();
    return r == null ? null : SwapListing.fromJson(r);
  }

  Future<void> createSwap({required String fromDormId, String? roomType, required List<String> targets, String? reason, required bool urgent, required int days}) async {
    if (isDemo) {
      final l = SwapListing(
        id: 'swap-${_uuid.v4()}',
        userId: uid,
        fromDormId: fromDormId,
        targetDormIds: targets,
        roomType: roomType,
        reason: reason,
        urgency: urgent ? 'acil' : 'normal',
        status: 'active',
        createdAt: DateTime.now(),
        expiresAt: DateTime.now().add(Duration(days: days)),
      );
      demo!.swapListings.insert(0, l);
      final cross = demo!.swapListings.where((o) => o.userId != uid && o.status == 'active' && targets.contains(o.fromDormId) && o.targetDormIds.contains(fromDormId)).toList();
      if (cross.isNotEmpty) {
        demo!.pushNotification('swap', 'Birebir becayiş eşleşmesi bulundu!', '${cross.length} adet karşılıklı becayiş ilanı eşleşti.');
      }
      return;
    }
    await c.from('swap_listings').insert({
      'user_id': uid,
      'from_dorm_id': fromDormId,
      'room_type': roomType,
      'target_dorm_ids': targets,
      'reason': reason,
      'urgency': urgent ? 'acil' : 'normal',
      'expires_at': DateTime.now().add(Duration(days: days)).toUtc().toIso8601String(),
    });
  }

  Future<void> archiveSwap(String id) async {
    if (isDemo) {
      final idx = demo!.swapListings.indexWhere((l) => l.id == id);
      if (idx != -1) {
        final l = demo!.swapListings[idx];
        demo!.swapListings[idx] = SwapListing(
          id: l.id,
          userId: l.userId,
          fromDormId: l.fromDormId,
          targetDormIds: l.targetDormIds,
          urgency: l.urgency,
          status: 'archived',
          createdAt: l.createdAt,
          expiresAt: l.expiresAt,
          roomType: l.roomType,
          reason: l.reason,
        );
      }
      return;
    }
    await c.from('swap_listings').update({'status': 'archived'}).eq('id', id);
  }

  /// Çapraz eşleşen karşı ilanlar
  Future<List<SwapListing>> swapMatches(String myListingId) async {
    if (isDemo) {
      final mine = demo!.swapListings.where((l) => l.id == myListingId).firstOrNull;
      if (mine == null) return [];
      return demo!.swapListings
          .where((o) => o.id != mine.id && o.status == 'active' && mine.targetDormIds.contains(o.fromDormId) && o.targetDormIds.contains(mine.fromDormId))
          .toList();
    }
    final r = await c.from('swap_matches').select().or('listing_a.eq.$myListingId,listing_b.eq.$myListingId');
    final others = _rows(r).map((j) => (j['listing_a'] == myListingId ? j['listing_b'] : j['listing_a']) as String).toList();
    if (others.isEmpty) return [];
    final l = await c.from('swap_listings').select().inFilter('id', others).eq('status', 'active');
    return _rows(l).map(SwapListing.fromJson).toList();
  }

  Future<void> sendSwapRequest(String listingId, String? message) async {
    if (isDemo) {
      demo!.swapRequests.insert(
        0,
        SwapRequest(id: 'sr-${_uuid.v4()}', listingId: listingId, requesterId: uid, status: 'pending', createdAt: DateTime.now(), message: message),
      );
      return;
    }
    await c.from('swap_requests').insert({'listing_id': listingId, 'requester_id': uid, 'message': message});
  }

  Future<List<SwapRequest>> swapRequests() async {
    if (isDemo) return List<SwapRequest>.from(demo!.swapRequests);
    final r = await c.from('swap_requests').select().order('created_at', ascending: false);
    return _rows(r).map(SwapRequest.fromJson).toList();
  }

  Future<Map<String, SwapListing>> swapListingsByIds(List<String> ids) async {
    if (ids.isEmpty) return {};
    if (isDemo) {
      return {for (final l in demo!.swapListings) if (ids.contains(l.id)) l.id: l};
    }
    final r = await c.from('swap_listings').select().inFilter('id', ids);
    return {for (final j in _rows(r)) j['id'] as String: SwapListing.fromJson(j)};
  }

  Future<String?> respondSwap(String requestId, bool accept) async {
    if (isDemo) {
      final idx = demo!.swapRequests.indexWhere((r) => r.id == requestId);
      if (idx == -1) return null;
      final r = demo!.swapRequests[idx];
      demo!.swapRequests[idx] = SwapRequest(id: r.id, listingId: r.listingId, requesterId: r.requesterId, status: accept ? 'accepted' : 'rejected', createdAt: r.createdAt, message: r.message);
      if (!accept) return null;
      return demo!.ensureConversation(kind: 'swap', refId: r.listingId, title: 'Becayiş görüşmesi');
    }
    final r = await c.rpc('respond_swap_request', params: {'p_request': requestId, 'p_accept': accept});
    return r as String?;
  }

  Future<void> completeSwap(String requestId) async {
    if (isDemo) {
      final idx = demo!.swapRequests.indexWhere((r) => r.id == requestId);
      if (idx != -1) {
        final r = demo!.swapRequests[idx];
        demo!.swapRequests[idx] = SwapRequest(id: r.id, listingId: r.listingId, requesterId: r.requesterId, status: 'completed', createdAt: r.createdAt, message: r.message);
        await archiveSwap(r.listingId);
      }
      return;
    }
    await c.rpc('complete_swap', params: {'p_request': requestId});
  }

  Future<void> cancelSwapRequest(String id) async {
    if (isDemo) {
      demo!.swapRequests.removeWhere((r) => r.id == id);
      return;
    }
    await c.from('swap_requests').update({'status': 'cancelled'}).eq('id', id);
  }

  // ---- Topluluk ilanları
  Future<List<Post>> posts(PostKind kind) async {
    if (isDemo) {
      return demo!.posts.where((p) => p.kind == kind && p.isOpen).toList();
    }
    final r = await c.from('community_posts').select().eq('kind', kind.db).eq('status', 'open').order('created_at', ascending: false);
    return _rows(r).map(Post.fromJson).where((p) => p.isOpen).toList();
  }

  Future<List<Post>> recentPosts({int limit = 8}) async {
    if (isDemo) {
      final list = demo!.posts.where((p) => p.isOpen).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list.take(limit).toList();
    }
    final r = await c.from('community_posts').select().eq('status', 'open').order('created_at', ascending: false).limit(limit);
    return _rows(r).map(Post.fromJson).where((p) => p.isOpen).toList();
  }

  Future<List<Post>> myPosts() async {
    if (isDemo) return demo!.posts.where((p) => p.userId == uid).toList();
    final r = await c.from('community_posts').select().eq('user_id', uid).order('created_at', ascending: false);
    return _rows(r).map(Post.fromJson).toList();
  }

  Future<void> createPost({
    required PostKind kind,
    required String dormId,
    String? blockName,
    required String title,
    String? description,
    String? category,
    double? price,
    bool isFree = false,
    int? capacity,
    DateTime? startsAt,
    Map<String, dynamic> payload = const {},
    List<PickedImage> photos = const [],
  }) async {
    if (isDemo) {
      demo!.posts.insert(
        0,
        Post(
          id: 'p-${_uuid.v4()}',
          userId: uid,
          kind: kind,
          dormitoryId: dormId,
          blockName: blockName,
          title: title,
          description: description,
          category: category,
          price: price,
          isFree: isFree,
          capacity: capacity,
          startsAt: startsAt,
          expiresAt: kind == PostKind.borrow
              ? DateTime.now().add(const Duration(hours: 24))
              : kind == PostKind.game
                  ? (startsAt ?? DateTime.now()).add(const Duration(hours: 1))
                  : DateTime.now().add(const Duration(days: 30)),
          status: 'open',
          payload: payload,
          createdAt: DateTime.now(),
        ),
      );
      return;
    }
    final urls = <String>[];
    for (final p in photos.take(3)) {
      final path = '$uid/${_uuid.v4()}.${p.ext}';
      await c.storage.from('post-images').uploadBinary(path, p.bytes);
      urls.add(c.storage.from('post-images').getPublicUrl(path));
    }
    await c.from('community_posts').insert({
      'kind': kind.db,
      'dormitory_id': dormId,
      'block_name': blockName,
      'title': title,
      'description': description,
      'category': category,
      'price': price,
      'is_free': isFree,
      'capacity': capacity,
      'starts_at': startsAt?.toUtc().toIso8601String(),
      'payload': payload,
      'photo_urls': urls,
    });
  }

  Future<void> closePost(String id) async {
    if (isDemo) {
      final idx = demo!.posts.indexWhere((p) => p.id == id);
      if (idx != -1) {
        final p = demo!.posts[idx];
        demo!.posts[idx] = Post(
          id: p.id,
          userId: p.userId,
          kind: p.kind,
          dormitoryId: p.dormitoryId,
          title: p.title,
          status: 'closed',
          createdAt: p.createdAt,
          blockName: p.blockName,
          description: p.description,
          category: p.category,
          price: p.price,
          isFree: p.isFree,
          photoUrls: p.photoUrls,
          capacity: p.capacity,
          joinedCount: p.joinedCount,
          startsAt: p.startsAt,
          expiresAt: p.expiresAt,
          payload: p.payload,
        );
      }
      return;
    }
    await c.from('community_posts').update({'status': 'closed'}).eq('id', id);
  }

  Future<void> deletePost(String id) async {
    if (isDemo) {
      demo!.posts.removeWhere((p) => p.id == id);
      return;
    }
    await c.from('community_posts').delete().eq('id', id);
  }

  Future<String> joinPost(String id, String? message) async {
    if (isDemo) {
      final idx = demo!.posts.indexWhere((p) => p.id == id);
      if (idx == -1) throw Exception('İlan bulunamadı.');
      final p = demo!.posts[idx];
      final direct = p.kind == PostKind.game || p.kind == PostKind.ride || p.kind == PostKind.groupOrder;
      final status = direct ? 'accepted' : 'pending';
      demo!.postResponses.putIfAbsent(id, () => []).add(PostResponse(postId: id, userId: uid, status: status, message: message));
      if (direct) {
        final nextCount = p.joinedCount + 1;
        final full = p.capacity != null && nextCount >= p.capacity!;
        demo!.posts[idx] = Post(
          id: p.id,
          userId: p.userId,
          kind: p.kind,
          dormitoryId: p.dormitoryId,
          title: p.title,
          status: full ? 'closed' : p.status,
          createdAt: p.createdAt,
          blockName: p.blockName,
          description: p.description,
          category: p.category,
          price: p.price,
          isFree: p.isFree,
          photoUrls: p.photoUrls,
          capacity: p.capacity,
          joinedCount: nextCount,
          startsAt: p.startsAt,
          expiresAt: p.expiresAt,
          payload: p.payload,
        );
        demo!.ensureConversation(kind: 'post', refId: p.id, title: p.title, isGroup: true);
        return 'joined';
      }
      return 'pending';
    }
    return (await c.rpc('join_post', params: {'p_post': id, 'p_message': message})) as String;
  }

  Future<String?> respondPost(String postId, String userId, bool accept, {String? cargoDeliveryCode}) async {
    if (isDemo) {
      final list = demo!.postResponses[postId] ?? [];
      final idx = list.indexWhere((r) => r.userId == userId);
      if (idx != -1) {
        list[idx] = PostResponse(postId: postId, userId: userId, status: accept ? 'accepted' : 'rejected', message: list[idx].message);
      }
      if (!accept) return null;
      final p = demo!.posts.where((e) => e.id == postId).firstOrNull;
      final cid = demo!.ensureConversation(kind: 'post', refId: postId, title: p?.title ?? 'İlan görüşmesi');
      if (cargoDeliveryCode != null && cargoDeliveryCode.trim().isNotEmpty) {
        demo!.addSystemOrUserMessage(cid, uid, '📦 Onaylı Kargo Teslimat Kodu: ${cargoDeliveryCode.trim()}');
      }
      if (p?.kind == PostKind.cargo || p?.kind == PostKind.borrow) {
        await closePost(postId);
      }
      return cid;
    }
    final cid = (await c.rpc('respond_post', params: {'p_post': postId, 'p_user': userId, 'p_accept': accept})) as String?;
    if (cid != null && cargoDeliveryCode != null && cargoDeliveryCode.trim().isNotEmpty) {
      await sendMessage(cid, '📦 Onaylı Kargo Teslimat Kodu: ${cargoDeliveryCode.trim()}');
    }
    return cid;
  }

  Future<List<PostResponse>> postResponses(String postId) async {
    if (isDemo) return List<PostResponse>.from(demo!.postResponses[postId] ?? const []);
    final r = await c.from('post_responses').select().eq('post_id', postId).order('created_at');
    return _rows(r).map(PostResponse.fromJson).toList();
  }

  Future<PostResponse?> myResponse(String postId) async {
    if (isDemo) {
      return (demo!.postResponses[postId] ?? const []).where((r) => r.userId == uid).firstOrNull;
    }
    final r = await c.from('post_responses').select().eq('post_id', postId).eq('user_id', uid).maybeSingle();
    return r == null ? null : PostResponse.fromJson(r);
  }

  // ---- Sohbet
  Future<List<Conversation>> conversations() async {
    if (isDemo) return List<Conversation>.from(demo!.conversations);
    final r = await c.from('conversations').select().order('created_at', ascending: false);
    return _rows(r).map(Conversation.fromJson).toList();
  }

  Future<MezatItem?> mezatItemById(String id) async {
    if (isDemo) return demo!.mezatItems.where((m) => m.id == id).firstOrNull;
    final r = await c.from('mezat_items').select().eq('id', id).maybeSingle();
    return r == null ? null : MezatItem.fromJson(r);
  }

  Future<SwapListing?> swapListingById(String id) async {
    if (isDemo) return demo!.swapListings.where((l) => l.id == id).firstOrNull;
    final r = await c.from('swap_listings').select().eq('id', id).maybeSingle();
    return r == null ? null : SwapListing.fromJson(r);
  }

  Future<Post?> postById(String id) async {
    if (isDemo) return demo!.posts.where((p) => p.id == id).firstOrNull;
    final r = await c.from('community_posts').select().eq('id', id).maybeSingle();
    return r == null ? null : Post.fromJson(r);
  }

  Future<String?> conversationByRef(String kind, String refId) async {
    if (isDemo) {
      final p = demo!.posts.where((e) => e.id == refId).firstOrNull;
      return demo!.ensureConversation(kind: kind, refId: refId, title: p?.title ?? 'Görüşme');
    }
    final r = await c.from('conversations').select('id').eq('kind', kind).eq('ref_id', refId).limit(1);
    final l = _rows(r);
    return l.isEmpty ? null : l.first['id'] as String;
  }

  Stream<List<ChatMessage>> messages(String conversationId) {
    if (isDemo) return demo!.watchMessages(conversationId);
    return c
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromJson).toList());
  }

  Future<void> sendMessage(String conversationId, String body) async {
    if (isDemo) {
      demo!.addSystemOrUserMessage(conversationId, uid, body);
      return;
    }
    await c.from('messages').insert({'conversation_id': conversationId, 'sender_id': uid, 'body': body});
  }

  Stream<void> watchMessageEvents() {
    if (isDemo) return demo!.messageEvents;
    return c
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(1)
        .map((_) {});
  }

  Future<Map<String, ChatSummary>> chatSummaries(
    List<Conversation> convs,
    Map<String, DateTime> lastReadMap,
  ) async {
    if (convs.isEmpty) return const {};
    final out = <String, ChatSummary>{};
    if (isDemo) {
      for (final conv in convs) {
        final msgs = List<ChatMessage>.from(demo!.messagesByConv[conv.id] ?? const [])
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        final lastRead = lastReadMap[conv.id];
        final unread = msgs.where((m) {
          if (m.senderId == uid) return false;
          if (lastRead == null) return true;
          return m.createdAt.toUtc().isAfter(lastRead.toUtc());
        }).length;
        final last = msgs.lastOrNull;
        out[conv.id] = ChatSummary(
          conversationId: conv.id,
          unreadCount: unread,
          lastMessage: last?.body,
          lastMessageAt: last?.createdAt,
          lastSenderId: last?.senderId,
        );
      }
      return out;
    }

    try {
      final convIds = convs.map((e) => e.id).toList();
      final r = await c
          .from('messages')
          .select('conversation_id, sender_id, body, created_at')
          .inFilter('conversation_id', convIds)
          .order('created_at', ascending: false);
      final rows = _rows(r);
      final unreadByConv = <String, int>{};
      final lastByConv = <String, Map<String, dynamic>>{};
      for (final row in rows) {
        final cid = row['conversation_id']?.toString();
        if (cid == null) continue;
        lastByConv.putIfAbsent(cid, () => row);
        final senderId = row['sender_id']?.toString();
        if (senderId == uid) continue;
        final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '')?.toUtc();
        final lastRead = lastReadMap[cid]?.toUtc();
        if (createdAt != null && (lastRead == null || createdAt.isAfter(lastRead))) {
          unreadByConv[cid] = (unreadByConv[cid] ?? 0) + 1;
        }
      }
      for (final conv in convs) {
        final last = lastByConv[conv.id];
        out[conv.id] = ChatSummary(
          conversationId: conv.id,
          unreadCount: unreadByConv[conv.id] ?? 0,
          lastMessage: last?['body']?.toString(),
          lastMessageAt: last != null ? DateTime.tryParse(last['created_at']?.toString() ?? '')?.toLocal() : null,
          lastSenderId: last?['sender_id']?.toString(),
        );
      }
    } catch (_) {}
    return out;
  }

  // ---- Mekanlar
  Future<List<Place>> places() async {
    if (isDemo) {
      final list = List<Place>.from(demo!.places);
      list.sort((a, b) {
        if (a.isActiveSponsored != b.isActiveSponsored) return a.isActiveSponsored ? -1 : 1;
        return b.avgRating.compareTo(a.avgRating);
      });
      return list;
    }
    final r = await c.from('place_view').select().order('avg_rating', ascending: false);
    final list = _rows(r).map(Place.fromJson).toList();
    list.sort((a, b) {
      if (a.isActiveSponsored != b.isActiveSponsored) return a.isActiveSponsored ? -1 : 1;
      return b.avgRating.compareTo(a.avgRating);
    });
    return list;
  }

  Future<void> savePlaceAdmin({
    String? id,
    required String name,
    required List<String> tags,
    String? description,
    String? transportNote,
    String? address,
    bool discount = false,
    bool isSponsored = false,
    String? campaignText,
    DateTime? sponsorExpiresAt,
  }) async {
    if (isDemo) {
      final item = Place(
        id: id ?? 'pl-${_uuid.v4()}',
        name: name,
        tags: tags,
        description: description,
        address: address,
        transportNote: transportNote,
        studentDiscount: discount,
        isSponsored: isSponsored,
        campaignText: campaignText,
        sponsorExpiresAt: sponsorExpiresAt,
        avgRating: 5,
        voteCount: 1,
      );
      if (id == null) {
        demo!.places.insert(0, item);
      } else {
        final idx = demo!.places.indexWhere((e) => e.id == id);
        if (idx != -1) {
          final old = demo!.places[idx];
          demo!.places[idx] = Place(
            id: old.id,
            name: name,
            tags: tags,
            description: description,
            address: address,
            transportNote: transportNote,
            studentDiscount: discount,
            isSponsored: isSponsored,
            campaignText: campaignText,
            sponsorExpiresAt: sponsorExpiresAt,
            avgRating: old.avgRating,
            voteCount: old.voteCount,
            myRating: old.myRating,
          );
        }
      }
      return;
    }
    final payload = <String, dynamic>{
      'name': name,
      'tags': tags,
      'description': description,
      'transport_note': transportNote,
      'address': address,
      'student_discount': discount,
      'is_sponsored': isSponsored,
      'campaign_text': campaignText,
      'sponsor_expires_at': sponsorExpiresAt?.toUtc().toIso8601String(),
    };
    try {
      if (id == null) {
        await c.from('places').insert(payload);
      } else {
        await c.from('places').update(payload).eq('id', id);
      }
    } catch (_) {
      payload.remove('is_sponsored');
      payload.remove('campaign_text');
      payload.remove('sponsor_expires_at');
      if (id == null) {
        await c.from('places').insert(payload);
      } else {
        await c.from('places').update(payload).eq('id', id);
      }
    }
  }

  Future<void> deletePlace(String id) async {
    if (isDemo) {
      demo!.places.removeWhere((e) => e.id == id);
      return;
    }
    await c.from('places').delete().eq('id', id);
  }

  Future<void> addPlace({required String name, required List<String> tags, String? description, String? transportNote, String? address, bool discount = false}) async {
    if (isDemo) {
      demo!.places.insert(
        0,
        Place(
          id: 'pl-${_uuid.v4()}',
          name: name,
          tags: tags,
          description: description,
          address: address,
          transportNote: transportNote,
          studentDiscount: discount,
          avgRating: 5,
          voteCount: 1,
          myRating: 5,
          createdBy: uid,
        ),
      );
      return;
    }
    await c.from('places').insert({
      'name': name,
      'tags': tags,
      'description': description,
      'transport_note': transportNote,
      'address': address,
      'student_discount': discount,
      'created_by': uid,
    });
  }

  Future<void> votePlace(String placeId, int rating) async {
    if (isDemo) {
      final idx = demo!.places.indexWhere((p) => p.id == placeId);
      if (idx != -1) {
        final p = demo!.places[idx];
        final count = p.myRating == null ? p.voteCount + 1 : p.voteCount;
        final total = p.avgRating * p.voteCount - (p.myRating ?? 0) + rating;
        demo!.places[idx] = Place(
          id: p.id,
          name: p.name,
          tags: p.tags,
          description: p.description,
          address: p.address,
          lat: p.lat,
          lng: p.lng,
          transportNote: p.transportNote,
          studentDiscount: p.studentDiscount,
          avgRating: total / count,
          voteCount: count,
          myRating: rating,
        );
      }
      return;
    }
    await c.from('place_votes').upsert({'place_id': placeId, 'user_id': uid, 'rating': rating});
  }

  // ---- Kişisel araçlar
  Future<List<LeaveEntry>> leaveEntries() async {
    if (isDemo) return List<LeaveEntry>.from(demo!.leaves);
    final r = await c.from('leave_entries').select().eq('user_id', uid).order('start_date', ascending: false);
    return _rows(r).map(LeaveEntry.fromJson).toList();
  }

  Future<void> addLeave(DateTime start, DateTime end, String? note) async {
    if (isDemo) {
      demo!.leaves.insert(0, LeaveEntry(id: 'lv-${_uuid.v4()}', start: start, end: end, note: note));
      return;
    }
    await c.from('leave_entries').insert({
      'user_id': uid,
      'start_date': start.toIso8601String().substring(0, 10),
      'end_date': end.toIso8601String().substring(0, 10),
      'note': note,
    });
  }

  Future<void> deleteLeave(String id) async {
    if (isDemo) {
      demo!.leaves.removeWhere((e) => e.id == id);
      return;
    }
    await c.from('leave_entries').delete().eq('id', id);
  }

  Future<List<PersonalNote>> notes() async {
    if (isDemo) return List<PersonalNote>.from(demo!.notes);
    final r = await c.from('personal_notes').select().eq('user_id', uid).order('created_at', ascending: false);
    return _rows(r).map(PersonalNote.fromJson).toList();
  }

  Future<void> addNote(String body) async {
    if (isDemo) {
      demo!.notes.insert(0, PersonalNote(id: 'nt-${_uuid.v4()}', body: body, createdAt: DateTime.now()));
      return;
    }
    await c.from('personal_notes').insert({'user_id': uid, 'body': body});
  }

  Future<void> deleteNote(String id) async {
    if (isDemo) {
      demo!.notes.removeWhere((e) => e.id == id);
      return;
    }
    await c.from('personal_notes').delete().eq('id', id);
  }

  // ---- Öğrenciler Arası Toplu Forum (maks. 3 gün ömürlü, memura kapalı)
  Future<List<ForumTopic>> forumTopics({String? category}) async {
    final now = DateTime.now();
    if (isDemo) {
      return demo!.forumTopics
          .where((t) => !t.isExpired(now) && (category == null || t.category == category))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    var q = c.from('forum_topics').select().gt('expires_at', now.toUtc().toIso8601String());
    if (category != null) q = q.eq('category', category);
    final r = await q.order('created_at', ascending: false);
    return _rows(r).map(ForumTopic.fromJson).toList();
  }

  bool _isMissingForumAnonColumn(Object e) {
    if (e is! PostgrestException) return false;
    final msg = '${e.code ?? ''} ${e.message} ${e.details ?? ''}'.toLowerCase();
    return msg.contains('is_anonymous') && (msg.contains('pgrst204') || msg.contains('42703') || msg.contains('column'));
  }

  bool _isMissingVisibilityColumn(Object e) {
    if (e is! PostgrestException) return false;
    final msg = '${e.code ?? ''} ${e.message} ${e.details ?? ''}'.toLowerCase();
    return msg.contains('visibility') && (msg.contains('pgrst204') || msg.contains('42703') || msg.contains('column'));
  }

  Future<ForumTopic> createForumTopic({
    required String category,
    required String title,
    required String body,
    required int durationDays,
    String? dormId,
    String visibility = 'all',
    bool isAnonymous = false,
  }) async {
    final days = durationDays.clamp(1, maxForumDurationDays);
    final now = DateTime.now();
    final expiresAt = now.add(Duration(days: days));
    if (isDemo) {
      final t = ForumTopic(
        id: 'ft-${_uuid.v4()}',
        userId: uid,
        dormitoryId: dormId,
        visibility: visibility,
        category: category,
        title: title.trim(),
        body: body.trim(),
        isAnonymous: isAnonymous,
        replyCount: 0,
        createdAt: now,
        expiresAt: expiresAt,
      );
      demo!.forumTopics.insert(0, t);
      demo!.forumCommentsByTopic[t.id] = [];
      return t;
    }
    final payload = <String, dynamic>{
      'user_id': uid,
      'dormitory_id': ?dormId,
      'visibility': visibility,
      'category': category,
      'title': title.trim(),
      'body': body.trim(),
      'is_anonymous': isAnonymous,
      'expires_at': expiresAt.toUtc().toIso8601String(),
    };
    try {
      final r = await c.from('forum_topics').insert(payload).select().single();
      return ForumTopic.fromJson(r);
    } on PostgrestException catch (e) {
      if (_isMissingForumAnonColumn(e) || _isMissingVisibilityColumn(e)) {
        if (_isMissingForumAnonColumn(e) && isAnonymous) {
          throw Exception('Anonim form açabilmek için Supabase 0008 forum güncellemesi uygulanmalıdır.');
        }
        payload.remove('is_anonymous');
        payload.remove('visibility');
        final r = await c.from('forum_topics').insert(payload).select().single();
        return ForumTopic.fromJson(r);
      }
      rethrow;
    }
  }

  Future<void> deleteForumTopic(String topicId) async {
    if (isDemo) {
      demo!.forumTopics.removeWhere((t) => t.id == topicId);
      demo!.forumCommentsByTopic.remove(topicId);
      return;
    }
    await c.from('forum_topics').delete().eq('id', topicId);
  }

  Future<List<ForumComment>> forumComments(String topicId) async {
    final now = DateTime.now();
    if (isDemo) {
      final topic = demo!.forumTopics.where((t) => t.id == topicId).firstOrNull;
      if (topic == null || topic.isExpired(now)) return const [];
      final list = List<ForumComment>.from(demo!.forumCommentsByTopic[topicId] ?? const [])
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return [
        for (final item in list)
          ForumComment(
            id: item.id,
            topicId: item.topicId,
            parentCommentId: item.parentCommentId,
            userId: item.userId,
            body: item.body,
            isAnonymous: item.isAnonymous,
            createdAt: item.createdAt,
            likeCount: demo!.forumCommentLikes[item.id]?.length ?? 0,
            likedByMe: demo!.forumCommentLikes[item.id]?.contains(uid) ?? false,
          ),
      ];
    }
    final r = await c.from('forum_comments').select().eq('topic_id', topicId).order('created_at', ascending: true);
    final rows = _rows(r);
    if (rows.isEmpty) return const [];
    final commentIds = [for (final m in rows) m['id'].toString()];
    final counts = <String, int>{};
    final liked = <String>{};
    try {
      final likeRows = await c
          .from('forum_comment_likes')
          .select('comment_id, user_id')
          .inFilter('comment_id', commentIds);
      for (final lr in _rows(likeRows)) {
        final cid = lr['comment_id'].toString();
        counts[cid] = (counts[cid] ?? 0) + 1;
        if (lr['user_id'] == uid) liked.add(cid);
      }
    } catch (_) {}
    return [
      for (final m in rows)
        ForumComment.fromJson(
          m,
          likeCount: counts[m['id'].toString()] ?? 0,
          likedByMe: liked.contains(m['id'].toString()),
        ),
    ];
  }

  Future<bool> toggleForumCommentLike(String commentId) async {
    if (isDemo) {
      final set = demo!.forumCommentLikes.putIfAbsent(commentId, () => <String>{});
      if (set.contains(uid)) {
        set.remove(uid);
        return false;
      }
      set.add(uid);
      return true;
    }
    final existing = await c
        .from('forum_comment_likes')
        .select('comment_id')
        .eq('comment_id', commentId)
        .eq('user_id', uid)
        .maybeSingle();
    if (existing != null) {
      await c
          .from('forum_comment_likes')
          .delete()
          .eq('comment_id', commentId)
          .eq('user_id', uid);
      return false;
    }
    await c.from('forum_comment_likes').insert({
      'comment_id': commentId,
      'user_id': uid,
    });
    return true;
  }

  Future<void> addForumComment({
    required String topicId,
    required String body,
    String? parentCommentId,
    bool isAnonymous = false,
  }) async {
    final clean = body.trim();
    if (clean.length < 2) throw Exception('Yorum en az 2 karakter olmalıdır.');
    if (isDemo) {
      final idx = demo!.forumTopics.indexWhere((t) => t.id == topicId);
      if (idx == -1 || demo!.forumTopics[idx].isExpired(DateTime.now())) {
        throw Exception('Bu forum başlığının süresi dolmuş.');
      }
      final list = demo!.forumCommentsByTopic.putIfAbsent(topicId, () => []);
      list.add(
        ForumComment(
          id: 'fc-${_uuid.v4()}',
          topicId: topicId,
          parentCommentId: parentCommentId,
          userId: uid,
          body: clean,
          isAnonymous: isAnonymous,
          createdAt: DateTime.now(),
        ),
      );
      final t = demo!.forumTopics[idx];
      demo!.forumTopics[idx] = ForumTopic(
        id: t.id,
        userId: t.userId,
        dormitoryId: t.dormitoryId,
        category: t.category,
        title: t.title,
        body: t.body,
        isAnonymous: t.isAnonymous,
        replyCount: list.length,
        createdAt: t.createdAt,
        expiresAt: t.expiresAt,
      );
      return;
    }
    final payload = <String, dynamic>{
      'topic_id': topicId,
      'parent_comment_id': ?parentCommentId,
      'user_id': uid,
      'body': clean,
      'is_anonymous': isAnonymous,
    };
    try {
      await c.from('forum_comments').insert(payload);
    } on PostgrestException catch (e) {
      if (_isMissingForumAnonColumn(e)) {
        if (isAnonymous) {
          throw Exception('Anonim yorum göndermek için Supabase 0008 forum güncellemesi uygulanmalıdır.');
        }
        payload.remove('is_anonymous');
        await c.from('forum_comments').insert(payload);
        return;
      }
      rethrow;
    }
  }

  Future<void> deleteForumComment({required String topicId, required String commentId}) async {
    if (isDemo) {
      final list = demo!.forumCommentsByTopic[topicId];
      if (list != null) {
        list.removeWhere((c) => c.id == commentId || c.parentCommentId == commentId);
        final idx = demo!.forumTopics.indexWhere((t) => t.id == topicId);
        if (idx != -1) {
          final t = demo!.forumTopics[idx];
          demo!.forumTopics[idx] = ForumTopic(
            id: t.id,
            userId: t.userId,
            dormitoryId: t.dormitoryId,
            category: t.category,
            title: t.title,
            body: t.body,
            isAnonymous: t.isAnonymous,
            replyCount: list.length,
            createdAt: t.createdAt,
            expiresAt: t.expiresAt,
          );
        }
      }
      return;
    }
    await c.from('forum_comments').delete().eq('id', commentId);
  }

  // ---- Öğrenciler Arası Mezat (Satılık & Kiralık, zorunlu gizli tel no + mesajlaşma)
  Future<List<MezatItem>> mezatItems({String? listingType, String? category}) async {
    if (isDemo) {
      return demo!.mezatItems
          .where((m) =>
              m.status == 'active' &&
              (listingType == null || m.listingType == listingType) &&
              (category == null || m.category == category))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    var q = c.from('mezat_items').select().eq('status', 'active');
    if (listingType != null) q = q.eq('listing_type', listingType);
    if (category != null) q = q.eq('category', category);
    final r = await q.order('created_at', ascending: false);
    return _rows(r).map(MezatItem.fromJson).toList();
  }

  Future<String> createMezatItem({
    required String listingType,
    required String category,
    required String title,
    required String description,
    required double price,
    String? rentalPeriod,
    String? dormId,
    String visibility = 'all',
    List<PickedImage> photos = const [],
  }) async {
    if (listingType == 'kiralik' && (rentalPeriod == null || rentalPeriod.isEmpty)) {
      throw Exception('Kiralık ilanlarda kira periyodu seçilmelidir.');
    }
    if (isDemo) {
      final id = 'mz-${_uuid.v4()}';
      demo!.mezatItems.insert(
        0,
        MezatItem(
          id: id,
          userId: uid,
          dormitoryId: dormId,
          visibility: visibility,
          listingType: listingType,
          category: category,
          title: title.trim(),
          description: description.trim(),
          price: price,
          rentalPeriod: listingType == 'kiralik' ? rentalPeriod : null,
          status: 'active',
          createdAt: DateTime.now(),
        ),
      );
      return id;
    }
    final urls = <String>[];
    for (final p in photos.take(3)) {
      final path = '$uid/mezat_${_uuid.v4()}.${p.ext}';
      await c.storage.from('post-images').uploadBinary(path, p.bytes);
      urls.add(c.storage.from('post-images').getPublicUrl(path));
    }
    final payload = <String, dynamic>{
      'user_id': uid,
      'dormitory_id': dormId,
      'visibility': visibility,
      'listing_type': listingType,
      'category': category.trim().isEmpty ? 'Diğer' : category.trim(),
      'title': title.trim(),
      'description': description.trim(),
      'price': price,
      'rental_period': listingType == 'kiralik' ? rentalPeriod : null,
      'photo_urls': urls,
    };
    try {
      final row = await c.from('mezat_items').insert(payload).select('id').single();
      return row['id'].toString();
    } on PostgrestException catch (e) {
      if (_isMissingVisibilityColumn(e)) {
        payload.remove('visibility');
        final row = await c.from('mezat_items').insert(payload).select('id').single();
        return row['id'].toString();
      }
      rethrow;
    }
  }

  Future<void> deleteMezatItem(String itemId) async {
    if (isDemo) {
      demo!.mezatItems.removeWhere((m) => m.id == itemId);
      return;
    }
    await c.from('mezat_items').delete().eq('id', itemId);
  }

  Future<String> startMezatChat(MezatItem item) async {
    if (item.userId == uid) throw Exception('Kendi ilanına mesaj gönderemezsin.');
    if (isDemo) {
      return demo!.ensureConversation(kind: 'mezat', refId: item.id, title: 'Mezat: ${item.title}');
    }
    final res = await c.rpc('start_mezat_chat', params: {'p_item_id': item.id});
    return res as String;
  }

  // ---- Engelleme & Moderasyon
  Future<Set<String>> blockedUserIds() async {
    if (isDemo) {
      return Set<String>.from(demo!.blockedUserIds);
    }
    final r = await c.from('user_blocks').select('blocked_id').eq('blocker_id', uid);
    return _rows(r).map((e) => e['blocked_id'] as String).toSet();
  }

  Future<void> blockUser(String targetUserId) async {
    if (targetUserId == uid) return;
    if (isDemo) {
      demo!.blockUser(uid, targetUserId);
      return;
    }
    await c.from('user_blocks').upsert({
      'blocker_id': uid,
      'blocked_id': targetUserId,
    });
  }

  Future<void> unblockUser(String targetUserId) async {
    if (isDemo) {
      demo!.unblockUser(uid, targetUserId);
      return;
    }
    await c.from('user_blocks').delete().eq('blocker_id', uid).eq('blocked_id', targetUserId);
  }

  Future<void> report(String targetType, String targetId, String reason, {PickedImage? screenshot}) async {
    if (isDemo) {
      final ssUrl = screenshot != null ? 'demo://report_${_uuid.v4()}.${screenshot.ext}' : null;
      demo!.reports.insert(0, {
        'id': 'rep-${_uuid.v4()}',
        'reporter_id': uid,
        'target_type': targetType,
        'target_id': targetId,
        'reason': reason,
        'screenshot_url': ssUrl,
        'status': 'open',
        'created_at': DateTime.now(),
      });
      final openCount = demo!.reports
          .where((r) => r['target_type'] == targetType && r['target_id'] == targetId && r['status'] == 'open')
          .length;
      if (openCount >= 3) {
        await resolveReport(
          ModerationReport(
            id: demo!.reports.first['id'] as String,
            targetType: targetType,
            targetId: targetId,
            reason: reason,
            status: 'open',
            createdAt: DateTime.now(),
            screenshotUrl: ssUrl,
          ),
          removeTarget: true,
        );
      }
      return;
    }
    String? screenshotUrl;
    if (screenshot != null) {
      final path = '$uid/report_${_uuid.v4()}.${screenshot.ext}';
      await c.storage.from('post-images').uploadBinary(path, screenshot.bytes);
      screenshotUrl = c.storage.from('post-images').getPublicUrl(path);
    }
    await c.from('reports').insert({
      'reporter_id': uid,
      'target_type': targetType,
      'target_id': targetId,
      'reason': reason,
      'screenshot_url': ?screenshotUrl,
    });
  }

  String? _resolveDemoTargetOwner(String targetType, String targetId) {
    final d = demo!;
    return switch (targetType) {
      'user' => targetId,
      'place' => d.places.where((e) => e.id == targetId).firstOrNull?.createdBy,
      'forum_topic' => d.forumTopics.where((e) => e.id == targetId).firstOrNull?.userId,
      'forum_comment' => d.forumCommentsByTopic.values
          .expand((list) => list)
          .where((e) => e.id == targetId)
          .firstOrNull
          ?.userId,
      'mezat_item' => d.mezatItems.where((e) => e.id == targetId).firstOrNull?.userId,
      'community_post' => d.posts.where((e) => e.id == targetId).firstOrNull?.userId,
      'swap_listing' => d.swapListings.where((e) => e.id == targetId).firstOrNull?.userId,
      'meal_comment' => d.mealComments.where((e) => e.id == targetId).firstOrNull?.userId,
      _ => null,
    };
  }

  Future<List<ModerationReport>> moderationReports() async {
    if (isDemo) {
      return demo!.reports.map((raw) {
        final rep = ModerationReport.fromJson(raw);
        final owner = rep.reportedUserId ?? _resolveDemoTargetOwner(rep.targetType, rep.targetId);
        return owner != null ? rep.copyWith(reportedUserId: owner) : rep;
      }).toList();
    }
    final r = await c.from('reports').select().order('created_at', ascending: false);
    final list = _rows(r).map(ModerationReport.fromJson).toList();

    // Hedef içerik sahiplerini toplu çöz (Admin panelinde şikayet edilen kişiyi göstermek için)
    final ownerByKey = <String, String>{};
    Future<void> lookup(String type, String table, String col) async {
      final ids = list.where((e) => e.targetType == type && e.reportedUserId == null).map((e) => e.targetId).toSet().toList();
      if (ids.isEmpty) return;
      try {
        final rows = await c.from(table).select('id, $col').inFilter('id', ids);
        for (final row in _rows(rows)) {
          final id = row['id']?.toString();
          final owner = row[col]?.toString();
          if (id != null && owner != null) ownerByKey['$type:$id'] = owner;
        }
      } catch (_) {}
    }

    await Future.wait([
      lookup('place', 'places', 'created_by'),
      lookup('forum_topic', 'forum_topics', 'user_id'),
      lookup('forum_comment', 'forum_comments', 'user_id'),
      lookup('mezat_item', 'mezat_items', 'user_id'),
      lookup('community_post', 'community_posts', 'user_id'),
      lookup('swap_listing', 'swap_listings', 'user_id'),
      lookup('meal_comment', 'meal_comments', 'user_id'),
    ]);

    return [
      for (final rep in list)
        if (rep.reportedUserId != null)
          rep
        else if (rep.targetType == 'user')
          rep.copyWith(reportedUserId: rep.targetId)
        else if (ownerByKey.containsKey('${rep.targetType}:${rep.targetId}'))
          rep.copyWith(reportedUserId: ownerByKey['${rep.targetType}:${rep.targetId}'])
        else
          rep,
    ];
  }

  Future<void> resolveReport(ModerationReport r, {required bool removeTarget}) async {
    if (isDemo) {
      final idx = demo!.reports.indexWhere((e) => e['id'] == r.id);
      if (idx != -1) demo!.reports[idx]['status'] = removeTarget ? 'resolved' : 'dismissed';
      if (removeTarget) {
        if (r.targetType == 'community_post') demo!.posts.removeWhere((p) => p.id == r.targetId);
        if (r.targetType == 'swap_listing') demo!.swapListings.removeWhere((l) => l.id == r.targetId);
        if (r.targetType == 'forum_topic') {
          demo!.forumTopics.removeWhere((t) => t.id == r.targetId);
          demo!.forumCommentsByTopic.remove(r.targetId);
        }
        if (r.targetType == 'forum_comment') {
          for (final entry in demo!.forumCommentsByTopic.entries) {
            entry.value.removeWhere((c) => c.id == r.targetId || c.parentCommentId == r.targetId);
          }
        }
        if (r.targetType == 'mezat_item') {
          demo!.mezatItems.removeWhere((m) => m.id == r.targetId);
        }
        if (r.targetType == 'place') demo!.places.removeWhere((p) => p.id == r.targetId);
        if (r.targetType == 'meal_comment') demo!.mealComments.removeWhere((m) => m.id == r.targetId);
      }
      return;
    }
    if (removeTarget) {
      if (r.targetType == 'community_post') {
        await c.from('community_posts').update({'status': 'removed'}).eq('id', r.targetId);
      } else if (r.targetType == 'swap_listing') {
        await c.from('swap_listings').update({'status': 'removed'}).eq('id', r.targetId);
      } else if (r.targetType == 'forum_topic') {
        await c.from('forum_topics').delete().eq('id', r.targetId);
      } else if (r.targetType == 'forum_comment') {
        await c.from('forum_comments').delete().eq('id', r.targetId);
      } else if (r.targetType == 'meal_comment') {
        await c.from('meal_comments').delete().eq('id', r.targetId);
      } else if (r.targetType == 'mezat_item') {
        await c.from('mezat_items').update({'status': 'removed'}).eq('id', r.targetId);
      } else if (r.targetType == 'place') {
        await c.from('places').delete().eq('id', r.targetId);
      } else if (r.targetType == 'user') {
        await c.from('profiles').update({'is_blocked': true}).eq('id', r.targetId);
      }
    }
    await c.from('reports').update({'status': removeTarget ? 'resolved' : 'dismissed'}).eq('id', r.id);
  }
}
