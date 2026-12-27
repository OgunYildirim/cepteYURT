import 'dart:async';

import '../core/gsb_dorm_analyzer.dart';
import '../models/models.dart';
import 'monthly_menus.dart';
import 'repos.dart';

/// Supabase bağlantısı olmadığında veya "Demo Modu" seçildiğinde
/// tüm öğrenci, yurt memuru ve sistem yöneticisi akışlarını
/// bellek içinde canlı olarak çalıştıran sahte (in-memory) arka uç.
class DemoBackend {
  DemoBackend() {
    _seed();
  }

  static final instance = DemoBackend();

  UserRole currentRole = UserRole.student;
  final _machineCtrl = StreamController<void>.broadcast();
  final _msgCtrl = StreamController<void>.broadcast();
  final _notifCtrl = StreamController<void>.broadcast();

  late List<Dormitory> dorms;
  late Map<String, List<DormBlock>> blocksByDorm;
  late Profile studentProfile;
  late Profile staffProfile;
  late Profile adminProfile;
  late List<Profile> managedUsers;
  late List<StaffInvite> staffInvites;
  late Map<String, PublicProfile> publicProfiles;
  late List<Announcement> announcements;
  late List<Meal> meals;
  final Map<String, String> mealDorm = {};
  final Map<String, MealStats> mealStatsMap = {};
  final Map<String, int> myRatingsMap = {};
  final Map<String, bool> myAttendanceMap = {};
  late List<MealRequest> mealRequests;
  late List<MealComment> mealComments;
  late List<Ticket> tickets;
  final Map<String, List<TicketEvent>> ticketEvents = {};
  final Map<String, List<LaundryMachine>> machinesByDorm = {};
  final Set<String> myActiveMachines = {};
  final Set<String> myLaundryAlerts = {};
  late List<CanteenItem> canteenItems;
  late List<TransportRoute> transportRoutes;
  late List<SwapListing> swapListings;
  late List<SwapRequest> swapRequests;
  late List<Post> posts;
  final Map<String, List<PostResponse>> postResponses = {};
  late List<ForumTopic> forumTopics;
  final Map<String, List<ForumComment>> forumCommentsByTopic = {};
  final Map<String, Set<String>> forumCommentLikes = {};
  final List<DormChangeRequest> dormChangeRequests = [];
  late List<MezatItem> mezatItems;
  late List<Conversation> conversations;
  final Map<String, List<ChatMessage>> messagesByConv = {};
  late List<Place> places;
  late List<LeaveEntry> leaves;
  late List<PersonalNote> notes;
  late List<AppNotification> notifications;
  late List<Map<String, dynamic>> reports;
  final Map<String, Set<String>> blockedByUser = {};

  Set<String> get blockedUserIds => blockedByUser.putIfAbsent(currentProfile.id, () => <String>{});

  final Map<String, String> _demoPasswords = {};
  final Map<String, String> _pendingSignupPasswords = {};
  final Map<String, String> _pendingSignupSsids = {};
  final Map<String, String> _pendingSignupNames = {};
  final Map<String, String> _pendingSignupDormNames = {};
  final Map<String, ({bool inMalatya, double? lat, double? lng})> _pendingSignupLocs = {};

  Profile get currentProfile => switch (currentRole) {
        UserRole.student => studentProfile,
        UserRole.staff => staffProfile,
        UserRole.admin => adminProfile,
      };

  // ---- Demo kimlik doğrulama akışları (Supabase bağlı değilken)
  void registerStudentDemo({
    required String email,
    required String password,
    required String wifiSsid,
    required bool inMalatya,
    String? fullName,
    String? detectedDormName,
    double? lat,
    double? lng,
  }) {
    final e = email.trim().toLowerCase();
    _pendingSignupPasswords[e] = password;
    _pendingSignupSsids[e] = wifiSsid;
    if (fullName != null && fullName.trim().isNotEmpty) _pendingSignupNames[e] = fullName.trim();
    if (detectedDormName != null && detectedDormName.trim().isNotEmpty) {
      _pendingSignupDormNames[e] = detectedDormName.trim();
    }
    _pendingSignupLocs[e] = (inMalatya: inMalatya, lat: lat, lng: lng);
  }

  void verifySignupOtpDemo({required String email, required String code}) {
    final e = email.trim().toLowerCase();
    final pendingPwd = _pendingSignupPasswords[e];
    if (pendingPwd == null) {
      throw Exception('Bekleyen kayıt bulunamadı. Lütfen GSB Wi-Fi ve Malatya konumuyla tekrar kayıt başlatın.');
    }
    if (code.trim().length < 6) {
      throw Exception('Lütfen 6 haneli doğrulama kodunu girin.');
    }
    _demoPasswords[e] = pendingPwd;
    final ssid = _pendingSignupSsids.remove(e) ?? 'GSBWIFI';
    final pendingName = _pendingSignupNames.remove(e);
    final pendingDormName = _pendingSignupDormNames.remove(e);
    final loc = _pendingSignupLocs.remove(e);
    _pendingSignupPasswords.remove(e);
    final isEdu = e.endsWith('.edu.tr');

    final existingIdx = managedUsers.indexWhere((u) => u.email.toLowerCase() == e && u.role == UserRole.student);
    String? resolvedDormId = studentProfile.dormitoryId;
    if (pendingDormName != null && pendingDormName.isNotEmpty) {
      final matched = GsbDormAnalyzer.matchDormByText(pendingDormName, dorms);
      if (matched != null) resolvedDormId = matched.id;
    }
    final updated = Profile(
      id: existingIdx != -1 ? managedUsers[existingIdx].id : studentProfile.id,
      email: e,
      eduEmail: isEdu ? e : null,
      isEduVerified: isEdu,
      role: UserRole.student,
      fullName: pendingName ?? (existingIdx != -1 ? managedUsers[existingIdx].fullName : studentProfile.fullName),
      department: studentProfile.department,
      classYear: studentProfile.classYear,
      dormitoryId: resolvedDormId,
      blockId: resolvedDormId == studentProfile.dormitoryId ? studentProfile.blockId : null,
      roomType: studentProfile.roomType,
      roomNo: studentProfile.roomNo,
      pinned: studentProfile.pinned,
      leaveQuota: studentProfile.leaveQuota,
      curfewReminder: studentProfile.curfewReminder,
      prefs: studentProfile.prefs,
      isVerified: true,
      registeredViaGsb: true,
      registeredInMalatya: loc?.inMalatya ?? true,
      registeredWifiSsid: ssid,
      registeredLat: loc?.lat,
      registeredLng: loc?.lng,
    );
    studentProfile = updated;
    if (existingIdx != -1) {
      managedUsers[existingIdx] = updated;
    } else {
      managedUsers.insert(0, updated);
    }
    currentRole = UserRole.student;
  }

  void verifyOptionalEduDemo({required String eduEmail, required String code}) {
    final e = eduEmail.trim().toLowerCase();
    if (!e.endsWith('.edu.tr')) {
      throw Exception('Lütfen .edu.tr uzantılı üniversite e-postası girin.');
    }
    if (code.trim().length < 6) {
      throw Exception('Lütfen 6 haneli doğrulama kodunu girin.');
    }
    final p = studentProfile;
    studentProfile = Profile(
      id: p.id,
      email: p.email,
      eduEmail: e,
      isEduVerified: true,
      role: p.role,
      fullName: p.fullName,
      department: p.department,
      classYear: p.classYear,
      dormitoryId: p.dormitoryId,
      blockId: p.blockId,
      roomType: p.roomType,
      roomNo: p.roomNo,
      pinned: p.pinned,
      leaveQuota: p.leaveQuota,
      curfewReminder: p.curfewReminder,
      prefs: p.prefs,
      isVerified: true,
      isBlocked: p.isBlocked,
      registeredViaGsb: p.registeredViaGsb,
      registeredInMalatya: p.registeredInMalatya,
      registeredWifiSsid: p.registeredWifiSsid,
      registeredLat: p.registeredLat,
      registeredLng: p.registeredLng,
    );
  }

  void signInStudentDemo({required String email, required String password}) {
    final e = email.trim().toLowerCase();
    if (password.isEmpty) throw Exception('Şifrenizi girin.');
    final known = managedUsers.where((u) => u.role == UserRole.student && u.email.toLowerCase() == e).firstOrNull;
    if (known == null) {
      throw Exception(
        'Bu e-posta ile kayıtlı öğrenci hesabı bulunamadı. İlk kayıt için GSB Wi-Fi ağına bağlanıp "İlk Kayıt" sekmesini kullanın.',
      );
    }
    if (known.isBlocked) {
      throw Exception('Hesabınız yönetici tarafından engellenmiştir.');
    }
    final storedPwd = _demoPasswords[e];
    if (storedPwd != null && storedPwd != password) {
      throw Exception('E-posta veya şifre hatalı.');
    }
    studentProfile = known;
    currentRole = UserRole.student;
  }

  UserRole signInStaffDemo({required String identifier, required String password}) {
    final id = identifier.trim().toLowerCase();
    if (id.isEmpty) throw Exception('Kullanıcı adı veya kurumsal e-posta girin.');
    if (password.isEmpty) throw Exception('Şifrenizi girin.');

    final matchedUser = managedUsers.where((u) {
      if (u.role == UserRole.student) return false;
      return u.email.toLowerCase() == id || (u.username?.toLowerCase() == id);
    }).firstOrNull;

    if (matchedUser != null) {
      if (matchedUser.isBlocked) {
        throw Exception('Personel hesabınız engellenmiştir.');
      }
      if (matchedUser.role == UserRole.admin) {
        adminProfile = matchedUser;
      } else {
        staffProfile = matchedUser;
      }
      currentRole = matchedUser.role;
      return matchedUser.role;
    }

    final matchedInvite = staffInvites.where((inv) {
      return inv.email.toLowerCase() == id || (inv.username?.toLowerCase() == id);
    }).firstOrNull;

    if (matchedInvite != null) {
      final p = Profile(
        id: 'user-${matchedInvite.role.name}-invite',
        email: matchedInvite.email,
        username: matchedInvite.username,
        role: matchedInvite.role,
        fullName: matchedInvite.fullName ?? matchedInvite.email,
        dormitoryId: matchedInvite.dormitoryId ?? 'dorm-4',
        isVerified: true,
      );
      if (matchedInvite.role == UserRole.admin) {
        adminProfile = p;
      } else {
        staffProfile = p;
      }
      currentRole = matchedInvite.role;
      return matchedInvite.role;
    }

    throw Exception('Kullanıcı adı veya e-posta hatalı.');
  }

  set currentProfile(Profile p) {
    switch (currentRole) {
      case UserRole.student:
        studentProfile = p;
      case UserRole.staff:
        staffProfile = p;
      case UserRole.admin:
        adminProfile = p;
    }
  }

  void _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    dorms = [
      Dormitory(
        id: 'dorm-1',
        name: 'Eşref Bitlis Kız Öğrenci Yurdu',
        type: 'kiz',
        address: 'Bulgurlu Mah. Cuma Sok. No: 12-14',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.3455,
        lng: 38.4162,
        phone: '0422 502 09 94',
        nearestStop: 'Maksan / Bulgurlu Durağı (Trambüs & 17B)',
        laundryCount: 17,
        dryerCount: 8,
      ),
      Dormitory(
        id: 'dorm-2',
        name: 'Malatya Kız Öğrenci Yurdu',
        type: 'kiz',
        address: 'Üniversite Mah. Kampüs Cad. Sosyal Tesisler No: 6/7',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.3349,
        lng: 38.4308,
        phone: '0422 341 05 08',
        nearestStop: 'Diş Hekimliği / Rektörlük Durağı',
        laundryCount: 15,
        dryerCount: 6,
      ),
      Dormitory(
        id: 'dorm-3',
        name: 'Gözde Kız Öğrenci Yurdu',
        type: 'kiz',
        address: 'Orduzu Mah. Kanyon Cad. Beydağı Öğrenci Yurdu Müdürlüğü Blok No: 17/1',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.3506,
        lng: 38.3686,
        phone: null,
        nearestStop: 'Seyrantepe / Beydağı Durağı',
        laundryCount: 14,
        dryerCount: 6,
      ),
      Dormitory(
        id: 'dorm-4',
        name: 'İlhan Akıncı Kız Öğrenci Yurdu',
        type: 'kiz',
        address: 'Üniversite Mah. Elazığ Bulvarı No: 5 (Kampüs Doğu)',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.3295,
        lng: 38.4502,
        phone: '0422 503 00 71',
        nearestStop: 'BESYO / Yonca Kavşak Durağı',
        laundryCount: 17,
        dryerCount: 8,
      ),
      Dormitory(
        id: 'dorm-5',
        name: 'Beydağı A Blok Erkek Öğrenci Yurdu',
        type: 'erkek',
        address: 'Orduzu Mah. Kanyon Cad. Elazığ Yolu 1. Km No: 28 (A Blok)',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.3494,
        lng: 38.3665,
        phone: '0422 371 16 71',
        nearestStop: 'Seyrantepe / Malatya Anadolu Lisesi Durağı',
        laundryCount: 17,
        dryerCount: 8,
      ),
      Dormitory(
        id: 'dorm-6',
        name: 'Beydağı B Blok Erkek Öğrenci Yurdu',
        type: 'erkek',
        address: 'Üniversite Mah. Kaşifler Sok. (Beydağı B Blok)',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.340155,
        lng: 38.419328,
        phone: '0422 371 16 71',
        nearestStop: 'Üniversite / Kaşifler Sok. Durağı',
        laundryCount: 17,
        dryerCount: 8,
      ),
      Dormitory(
        id: 'dorm-7',
        name: 'Battalgazi Erkek Öğrenci Yurdu',
        type: 'erkek',
        address: 'Bulgurlu Mah. Elazığ Bulvarı No: 83/5',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.3476,
        lng: 38.4052,
        phone: '0422 311 11 45',
        nearestStop: 'Battalgazi Erkek Yurdu Durağı (Trambüs & 17B)',
        laundryCount: 17,
        dryerCount: 8,
      ),
      Dormitory(
        id: 'dorm-8',
        name: 'TÜGVA Erkek Öğrenci Yurdu',
        type: 'erkek',
        address: 'Orduzu Mah. Yıkılhan Sok. No: 7/A (15 Temmuz Okçular Tepesi)',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.35157,
        lng: 38.36439,
        phone: '0552 859 00 14',
        nearestStop: 'Seyrantepe / Orduzu Durağı',
        laundryCount: 14,
        dryerCount: 6,
      ),
      Dormitory(
        id: 'dorm-9',
        name: 'Ayşe Kurel Erkek Öğrenci Yurdu',
        type: 'erkek',
        address: 'Üniversite Mah. Karbeyaz Sok. No: 101',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.3367,
        lng: 38.4222,
        phone: '0422 341 19 38',
        nearestStop: 'Üniversite / Karbeyaz Sok. Durağı',
        laundryCount: 12,
        dryerCount: 6,
      ),
      Dormitory(
        id: 'dorm-10',
        name: 'Sultanlar Sarayı Kız Öğrenci Yurdu',
        type: 'kiz',
        address: 'Göztepe Mah. Fevzi Çakmak Cad. No: 1/1',
        district: 'Battalgazi / Malatya',
        postalCode: '44210',
        lat: 38.355708,
        lng: 38.334330,
        phone: '0422 311 09 09',
        nearestStop: 'Göztepe / Fevzi Çakmak Cad. Durağı',
        laundryCount: 14,
        dryerCount: 6,
      ),
    ];

    blocksByDorm = {
      for (final d in dorms)
        d.id: [
          DormBlock(id: '${d.id}-a', dormitoryId: d.id, name: 'A Blok'),
          DormBlock(id: '${d.id}-b', dormitoryId: d.id, name: 'B Blok'),
          DormBlock(id: '${d.id}-c', dormitoryId: d.id, name: 'C Blok'),
        ],
    };

    studentProfile = Profile(
      id: 'user-student-1',
      email: 'ogun.yildirim@inonu.edu.tr',
      eduEmail: 'ogun.yildirim@inonu.edu.tr',
      isEduVerified: true,
      role: UserRole.student,
      fullName: 'Ogün Yıldırım',
      department: 'Bilgisayar Mühendisliği',
      classYear: 4,
      dormitoryId: 'dorm-4',
      blockId: 'dorm-4-a',
      roomType: 'uc',
      roomNo: '304',
      pinned: const ['meals', 'laundry', 'swap', 'canteen'],
      leaveQuota: 30,
      curfewReminder: '23:00',
      prefs: const {'announcements': true, 'tickets': true, 'swaps': true, 'meal_reminder': true},
      isVerified: true,
      registeredViaGsb: true,
      registeredInMalatya: true,
      registeredWifiSsid: 'GSBWIFI',
      registeredLat: 38.3340,
      registeredLng: 38.4320,
    );

    staffProfile = Profile(
      id: 'user-staff-1',
      email: 'memur.ilhanakinci@kyk.gov.tr',
      username: 'memur.ilhanakinci',
      role: UserRole.staff,
      fullName: 'Ahmet Kaya',
      dormitoryId: 'dorm-4',
      isVerified: true,
    );

    adminProfile = Profile(
      id: 'user-admin-1',
      email: 'admin@cepteyurt.com',
      username: 'admin',
      role: UserRole.admin,
      fullName: 'Admin',
      dormitoryId: 'dorm-4',
      isVerified: true,
    );

    managedUsers = [
      studentProfile,
      Profile(
        id: 'user-student-2',
        email: 'emre.demir@inonu.edu.tr',
        role: UserRole.student,
        fullName: 'Emre Demir',
        department: 'Elektrik-Elektronik Müh.',
        classYear: 3,
        dormitoryId: 'dorm-5',
        isVerified: true,
        registeredViaGsb: true,
        registeredWifiSsid: 'GSBWIFI',
      ),
      Profile(
        id: 'user-student-3',
        email: 'burak.sahin@inonu.edu.tr',
        role: UserRole.student,
        fullName: 'Burak Şahin',
        department: 'Tıp Fakültesi',
        classYear: 2,
        dormitoryId: 'dorm-6',
        isVerified: true,
        registeredViaGsb: true,
        registeredWifiSsid: 'GSBWIFI',
      ),
      Profile(
        id: 'user-student-5',
        email: 'zeynep.arslan@inonu.edu.tr',
        role: UserRole.student,
        fullName: 'Zeynep Arslan',
        department: 'Hukuk Fakültesi',
        classYear: 3,
        dormitoryId: 'dorm-1',
        isVerified: true,
        registeredViaGsb: true,
        registeredWifiSsid: 'GSBWIFI',
      ),
      staffProfile,
      Profile(
        id: 'user-staff-2',
        email: 'memur.esrefbitlis@kyk.gov.tr',
        username: 'memur.esrefbitlis',
        role: UserRole.staff,
        fullName: 'Elif Yılmaz',
        dormitoryId: 'dorm-1',
        isVerified: true,
      ),
      adminProfile,
    ];

    staffInvites = [
      StaffInvite(
        email: 'memur.ilhanakinci@kyk.gov.tr',
        username: 'memur.ilhanakinci',
        role: UserRole.staff,
        dormitoryId: 'dorm-4',
        fullName: 'Ahmet Kaya',
        createdAt: now.subtract(const Duration(days: 14)),
      ),
      StaffInvite(
        email: 'memur.esrefbitlis@kyk.gov.tr',
        username: 'memur.esrefbitlis',
        role: UserRole.staff,
        dormitoryId: 'dorm-1',
        fullName: 'Elif Yılmaz',
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      StaffInvite(
        email: 'yonetici@cepteyurt.gov.tr',
        username: 'yonetici',
        role: UserRole.admin,
        fullName: 'Sistem Yöneticisi',
        createdAt: now.subtract(const Duration(days: 30)),
      ),
    ];

    publicProfiles = {
      'user-student-1': PublicProfile(id: 'user-student-1', fullName: 'Ogün Yıldırım', department: 'Bilgisayar Mühendisliği', classYear: 4, isVerified: true),
      'user-student-2': PublicProfile(id: 'user-student-2', fullName: 'Emre Demir', department: 'Elektrik-Elektronik Müh.', classYear: 3, isVerified: true),
      'user-student-3': PublicProfile(id: 'user-student-3', fullName: 'Burak Şahin', department: 'Tıp Fakültesi', classYear: 2, isVerified: true),
      'user-student-4': PublicProfile(id: 'user-student-4', fullName: 'Mert Çelik', department: 'Makine Mühendisliği', classYear: 4, isVerified: true),
      'user-student-5': PublicProfile(id: 'user-student-5', fullName: 'Zeynep Arslan', department: 'Hukuk Fakültesi', classYear: 3, isVerified: true),
      'user-student-6': PublicProfile(id: 'user-student-6', fullName: 'Ayşe Karataş', department: 'Mimarlık', classYear: 2, isVerified: true),
    };

    announcements = [
      for (final d in dorms) ...[
        Announcement(
          id: 'ann-1-${d.id}',
          dormitoryId: d.id,
          title: 'Planlı Sıcak Su Bakım Çalışması',
          body: 'Yarın 10:00 – 13:00 saatleri arasında kazan dairesi periyodik bakımı nedeniyle A ve B bloklarda geçici sıcak su kesintisi yaşanacaktır.',
          category: 'Kesinti',
          publishedAt: now.subtract(const Duration(hours: 3)),
          isUrgent: true,
          isFeatured: true,
        ),
        Announcement(
          id: 'ann-2-${d.id}',
          dormitoryId: d.id,
          title: 'Bahar Dönemi İzin ve Giriş Saati Hatırlatması',
          body: 'Hafta sonu evci izni alacak öğrencilerin Cuma saat 19:00’a kadar izin işlemlerini tamamlamaları gerekmektedir. Yurt son giriş saati 23:00’tür.',
          category: 'Kayıt / İzin',
          publishedAt: now.subtract(const Duration(days: 1)),
          isFeatured: true,
        ),
        Announcement(
          id: 'ann-3-${d.id}',
          dormitoryId: d.id,
          title: 'Çamaşırhane Kullanım Kuralları',
          body: 'Yıkama süresi biten çamaşırların 10 dakika içinde makinelerden alınması, diğer öğrencilerimizin sıra beklememesi adına önemle rica olunur.',
          category: 'Genel',
          publishedAt: now.subtract(const Duration(days: 2)),
        ),
      ],
    ];

    meals = [];
    for (final d in dorms) {
      for (final day in allMonthlyMenus) {
        final stamp = '${day.date.year}-${day.date.month}-${day.date.day}';
        final bId = 'meal-b-${d.id}-$stamp';
        final aId = 'meal-a-${d.id}-$stamp';
        meals.add(Meal(id: bId, date: day.date, kind: 'kahvalti', items: List<String>.from(day.breakfast)));
        meals.add(Meal(id: aId, date: day.date, kind: 'aksam', items: List<String>.from(day.dinner)));
        mealDorm[bId] = d.id;
        mealDorm[aId] = d.id;
        mealStatsMap[bId] = MealStats();
        mealStatsMap[aId] = MealStats();
      }
    }

    mealRequests = [
      MealRequest(id: 'mreq-1', body: 'Haftada en az bir gün Kayseri mantısı veya içli köfte çıksın', supportCount: 64, supportedByMe: true, isMine: false, createdAt: now.subtract(const Duration(days: 1))),
      MealRequest(id: 'mreq-2', body: 'Kahvaltıda haşlanmış yumurta yanında filtre kahve seçeneği olsun', supportCount: 41, supportedByMe: false, isMine: true, createdAt: now.subtract(const Duration(hours: 14))),
      MealRequest(id: 'mreq-3', body: 'Vize haftasında gece çorbası ikramı yapılsın', supportCount: 39, supportedByMe: false, isMine: false, createdAt: now.subtract(const Duration(days: 2))),
    ];

    tickets = [
      Ticket(
        id: 't-1',
        dormitoryId: 'dorm-4',
        kind: 'ariza',
        category: 'İnternet / Wi-Fi',
        description: '3. kat koridor sonundaki Wi-Fi erişim noktası akşam saatlerinde sık sık kopuyor.',
        status: TicketStatus.inceleniyor,
        createdAt: now.subtract(const Duration(hours: 6)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        blockName: 'A Blok',
        roomNo: '304',
        requesterName: 'Ogün Yıldırım',
      ),
      Ticket(
        id: 't-2',
        dormitoryId: 'dorm-4',
        kind: 'sikayet',
        category: 'Ortak Alanlar',
        description: 'Etüt odasındaki priz çoklayıcıların yarısı çalışmıyor, yenilenmesini rica ederiz.',
        status: TicketStatus.cozuldu,
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 1)),
        blockName: 'A Blok',
        isAnonymous: true,
      ),
      Ticket(
        id: 't-3',
        dormitoryId: 'dorm-1',
        kind: 'ariza',
        category: 'Sıcak Su',
        description: 'B Blok 2. katta sabah saatlerinde sıcak su basıncı düşüyor.',
        status: TicketStatus.iletildi,
        createdAt: now.subtract(const Duration(hours: 4)),
        updatedAt: now.subtract(const Duration(hours: 4)),
        blockName: 'B Blok',
        roomNo: '214',
        requesterName: 'Zeynep Arslan',
      ),
      Ticket(
        id: 't-4',
        dormitoryId: 'dorm-5',
        kind: 'ariza',
        category: 'Isınma',
        description: 'Oda peteğinin alt kısmı ısınmıyor, hava yapılması gerekebilir.',
        status: TicketStatus.islemeAlindi,
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 5)),
        blockName: 'A Blok',
        roomNo: '112',
        requesterName: 'Emre Demir',
      ),
    ];
    ticketEvents['t-1'] = [
      TicketEvent(id: 'te-1', status: TicketStatus.iletildi, isStaff: false, message: 'Talebiniz iletildi.', createdAt: now.subtract(const Duration(hours: 6))),
      TicketEvent(id: 'te-2', status: TicketStatus.inceleniyor, isStaff: true, message: 'Teknik servis ekibine yönlendirildi, bugün kontrol edilecek.', createdAt: now.subtract(const Duration(hours: 2))),
    ];
    ticketEvents['t-2'] = [
      TicketEvent(id: 'te-3', status: TicketStatus.iletildi, isStaff: false, message: 'Talebiniz iletildi.', createdAt: now.subtract(const Duration(days: 3))),
      TicketEvent(id: 'te-4', status: TicketStatus.cozuldu, isStaff: true, message: 'Etüt salonuna 6 adet yeni grup priz takıldı.', createdAt: now.subtract(const Duration(days: 1))),
    ];
    ticketEvents['t-3'] = [
      TicketEvent(id: 'te-5', status: TicketStatus.iletildi, isStaff: false, message: 'Talebiniz iletildi.', createdAt: now.subtract(const Duration(hours: 4))),
    ];
    ticketEvents['t-4'] = [
      TicketEvent(id: 'te-6', status: TicketStatus.iletildi, isStaff: false, message: 'Talebiniz iletildi.', createdAt: now.subtract(const Duration(days: 1))),
      TicketEvent(id: 'te-7', status: TicketStatus.islemeAlindi, isStaff: true, message: 'Isıtma teknisyeni gün içinde odayı kontrol edecek.', createdAt: now.subtract(const Duration(hours: 5))),
    ];

    for (final d in dorms) {
      machinesByDorm[d.id] = [
        for (var n = 1; n <= d.laundryCount; n++)
          LaundryMachine(
            id: '${d.id}-m-$n',
            number: n,
            kind: 'camasir',
            status: n == 3 || n == 11
                ? 'dolu'
                : n == 7
                    ? 'arizali'
                    : 'bos',
            endsAt: n == 3
                ? now.add(const Duration(minutes: 42))
                : n == 11
                    ? now.add(const Duration(hours: 1, minutes: 15))
                    : null,
          ),
        for (var n = 1; n <= d.dryerCount; n++)
          LaundryMachine(
            id: '${d.id}-d-$n',
            number: n,
            kind: 'kurutma',
            status: n == 1 ? 'dolu' : 'bos',
            endsAt: n == 1 ? now.add(const Duration(minutes: 25)) : null,
          ),
      ];
    }

    canteenItems = [
      CanteenItem(id: 'c-1', category: 'Ekstra Ana Yemekler', name: 'Tavuk Döner Porsiyon', price: 110, updatedAt: now.subtract(const Duration(days: 2))),
      CanteenItem(id: 'c-2', category: 'Ekstra Ana Yemekler', name: 'Izgara Köfte Ekmek', price: 95, updatedAt: now.subtract(const Duration(days: 2))),
      CanteenItem(id: 'c-3', category: 'Tost & Sandviç', name: 'Kaşarlı Tost', price: 45, updatedAt: now.subtract(const Duration(days: 2))),
      CanteenItem(id: 'c-4', category: 'Tost & Sandviç', name: 'Karışık Bazlama Tost', price: 65, updatedAt: now.subtract(const Duration(days: 2))),
      CanteenItem(id: 'c-5', category: 'Sıcak / Soğuk İçecekler', name: 'Demleme Çay', price: 10, updatedAt: now.subtract(const Duration(days: 2))),
      CanteenItem(id: 'c-6', category: 'Sıcak / Soğuk İçecekler', name: 'Türk Kahvesi / Filtre Kahve', price: 35, updatedAt: now.subtract(const Duration(days: 2))),
      CanteenItem(id: 'c-7', category: 'Atıştırmalıklar', name: 'Kayısılı Bar & Kuruyemiş', price: 30, updatedAt: now.subtract(const Duration(days: 2))),
    ];

    transportRoutes = [
      TransportRoute(
        id: 'r-1',
        name: 'Kampüs İçi Ücretsiz Ring',
        kind: 'ring',
        direction: 'Yurtlar Bölgesi → Mühendislik → Tıp Fakültesi → Kütüphane',
        stopName: 'Yurtlar Önü Ana Durak',
        weekday: const ['07:45', '08:00', '08:15', '08:30', '09:00', '10:00', '12:00', '13:30', '15:00', '17:00', '18:30', '21:00'],
        weekend: const ['09:00', '11:00', '14:00', '17:00', '20:00'],
      ),
      TransportRoute(
        id: 'r-2',
        name: 'Trambüs (100. Yıl – MAŞTİ – Üniversite)',
        kind: 'tram',
        direction: 'Üniversite ↔ Merkez (Soykan) ↔ MAŞTİ Otogar',
        stopName: 'Üniversite Trambüs İstasyonu',
        weekday: const ['07:00', '07:20', '07:40', '08:00', '08:20', '09:00', '10:00', '12:00', '14:00', '16:00', '17:30', '19:00', '21:30', '22:30'],
        weekend: const ['08:00', '09:00', '10:30', '12:00', '14:00', '16:00', '18:00', '20:00', '22:00'],
      ),
      TransportRoute(
        id: 'r-3',
        name: '17B Belediye Otobüsü (Fahri Kayahan – Kampüs)',
        kind: 'bus',
        direction: 'Yeşilyurt / Fahri Kayahan ↔ Merkez ↔ Kampüs Yurtlar',
        stopName: 'Kampüs Doğu Durağı',
        weekday: const ['07:30', '08:15', '09:30', '11:30', '13:30', '15:30', '17:15', '19:00', '21:15'],
        weekend: const ['08:30', '11:00', '14:30', '17:30', '20:30'],
      ),
    ];

    swapListings = [
      // Erkek yurtları arası ilanlar (öğrenci varsayılan: İlhan Akıncı Erkek Yurdu - dorm-4)
      SwapListing(
        id: 'swap-1',
        userId: 'user-student-2',
        fromDormId: 'dorm-5',
        targetDormIds: const ['dorm-4'],
        roomType: 'uc',
        reason: 'Fakülteme daha yakın olmak için İlhan Akıncı Erkek Öğrenci Yurdu’na geçmek istiyorum.',
        urgency: 'acil',
        status: 'active',
        createdAt: now.subtract(const Duration(hours: 5)),
        expiresAt: now.add(const Duration(days: 28)),
      ),
      SwapListing(
        id: 'swap-2',
        userId: 'user-student-3',
        fromDormId: 'dorm-6',
        targetDormIds: const ['dorm-4', 'dorm-5'],
        roomType: 'dort',
        reason: 'Arkadaşımla aynı yurtta kalmak için İlhan Akıncı veya Beydağı A Blok arıyorum.',
        urgency: 'normal',
        status: 'active',
        createdAt: now.subtract(const Duration(days: 1)),
        expiresAt: now.add(const Duration(days: 20)),
      ),
      // Kız yurtları arası ilanlar (erkek öğrenci hesabında RLS kuralı gereği gizlenir)
      SwapListing(
        id: 'swap-3',
        userId: 'user-student-5',
        fromDormId: 'dorm-1',
        targetDormIds: const ['dorm-2', 'dorm-3'],
        roomType: 'cift',
        reason: 'Malatya Kız veya Gözde Kız Öğrenci Yurdu’na geçiş yapmak istiyorum.',
        urgency: 'normal',
        status: 'active',
        createdAt: now.subtract(const Duration(hours: 9)),
        expiresAt: now.add(const Duration(days: 25)),
      ),
    ];

    swapRequests = [];

    posts = [
      Post(
        id: 'p-1',
        userId: 'user-student-2',
        kind: PostKind.secondHand,
        dormitoryId: 'dorm-4',
        blockName: 'B Blok',
        title: 'Mezuniyet nedeniyle temiz çalışma masası lambası & kettle',
        description: 'İkisi de sorunsuz çalışıyor. Ayrı ayrı veya birlikte verebilirim.',
        category: 'Kettle / Elektronik',
        price: 350,
        status: 'open',
        createdAt: now.subtract(const Duration(hours: 4)),
        expiresAt: now.add(const Duration(days: 20)),
      ),
      Post(
        id: 'p-2',
        userId: 'user-student-4',
        kind: PostKind.secondHand,
        dormitoryId: 'dorm-4',
        blockName: 'A Blok',
        title: 'Veri Yapıları ve Algoritmalar Ders Notları + Kitap',
        description: 'Ücretsiz devrediyorum, alt dönem arkadaşların işine yarasın.',
        category: 'Ders Kitabı',
        isFree: true,
        status: 'open',
        createdAt: now.subtract(const Duration(days: 1)),
        expiresAt: now.add(const Duration(days: 25)),
      ),
      Post(
        id: 'p-3',
        userId: 'user-student-3',
        kind: PostKind.ride,
        dormitoryId: 'dorm-4',
        blockName: 'A Blok',
        title: 'Cuma 17:30 MAŞTİ Otogar taksi paylaşımı',
        description: 'Yurt önünden MAŞTİ’ye taksiyle geçeceğim, 2 kişi daha katılabilir.',
        category: 'Otogar (MAŞTİ)',
        capacity: 3,
        joinedCount: 1,
        startsAt: today.add(const Duration(days: 1, hours: 17, minutes: 30)),
        status: 'open',
        payload: const {'fare': 240},
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      Post(
        id: 'p-4',
        userId: 'user-student-2',
        kind: PostKind.groupOrder,
        dormitoryId: 'dorm-4',
        blockName: 'A Blok',
        title: 'Getir / Migros Hemen ortak market siparişi (A Blok)',
        description: 'Minimum sepet için 180 ₺ eksik, teslimat ücretini bölüşelim.',
        category: 'Market',
        capacity: 3,
        joinedCount: 1,
        startsAt: now.add(const Duration(hours: 1)),
        status: 'open',
        payload: const {'min_cart': 300},
        createdAt: now.subtract(const Duration(minutes: 25)),
      ),
      Post(
        id: 'p-5',
        userId: 'user-student-4',
        kind: PostKind.borrow,
        dormitoryId: 'dorm-4',
        blockName: 'A Blok',
        title: 'Bu akşamlık buharlı ütü lazım (1 saatliğine)',
        description: 'Yarın sunumum var, gömlek ütüleyip hemen teslim edeceğim.',
        category: 'Ütü',
        status: 'open',
        payload: const {'return_time': '1 saat içinde', 'urgency': 'Bu akşam'},
        createdAt: now.subtract(const Duration(hours: 1)),
        expiresAt: now.add(const Duration(hours: 23)),
      ),
      Post(
        id: 'p-6',
        userId: 'user-student-2',
        kind: PostKind.cargo,
        dormitoryId: 'dorm-4',
        blockName: 'B Blok',
        title: '14:00–16:00 arası gelecek Trendyol kargomu teslim alabilecek var mı?',
        description: 'Derste olacağım, danışmadan teslim alıp akşam bana verebilecek arkadaş arıyorum.',
        category: 'Trendyol Express',
        status: 'open',
        payload: const {'window': '14:00 – 16:00', 'size': 'Küçük', 'point': 'B Blok Danışma', 'delivery_code': '482915'},
        createdAt: now.subtract(const Duration(hours: 2)),
        expiresAt: now.add(const Duration(days: 2)),
      ),
      Post(
        id: 'p-7',
        userId: 'user-student-3',
        kind: PostKind.game,
        dormitoryId: 'dorm-4',
        blockName: 'C Blok',
        title: 'Akşam 21:00 Kampüs Halı Saha — Kaleci ve 1 Defans Aranıyor!',
        description: 'Saha kiralandı, eksik 2 kişi tamamlanınca kadro tamamdır.',
        category: 'Halı Saha',
        capacity: 2,
        joinedCount: 0,
        startsAt: today.add(const Duration(hours: 21)),
        status: 'open',
        payload: const {'location': 'Kampüs Batı Halı Saha'},
        createdAt: now.subtract(const Duration(hours: 1)),
        expiresAt: today.add(const Duration(hours: 22)),
      ),
      Post(
        id: 'p-8',
        userId: 'user-student-4',
        kind: PostKind.skill,
        dormitoryId: 'dorm-4',
        blockName: 'A Blok',
        title: 'Laptop Termal Macun Değişimi & Fan Temizliği / Format',
        description: 'Bilgisayar mühendisliği 4. sınıf öğrencisiyim, termal macun elimde mevcut.',
        category: 'Teknoloji',
        price: 100,
        status: 'open',
        payload: const {'type': 'Yardım edebilirim'},
        createdAt: now.subtract(const Duration(days: 2)),
      ),
    ];

    conversations = [
      Conversation(id: 'conv-1', kind: 'post', title: 'Cuma 17:30 MAŞTİ Otogar taksi paylaşımı', isGroup: true, createdAt: now.subtract(const Duration(hours: 1))),
    ];
    messagesByConv['conv-1'] = [
      ChatMessage(id: 'm-1', senderId: 'user-student-3', body: 'Selam, Cuma 17:25 gibi A Blok nizamiye önünde buluşalım mı?', createdAt: now.subtract(const Duration(minutes: 45))),
      ChatMessage(id: 'm-2', senderId: 'user-student-1', body: 'Bana uyar, valizim küçük zaten. Görüşürüz!', createdAt: now.subtract(const Duration(minutes: 30))),
    ];

    places = [
      Place(
        id: 'pl-1',
        name: 'Kanalboyu Kitap & Kahve Evi',
        tags: const ['sessiz_ders', 'sosyal'],
        description: 'Üst katı tamamen sessiz çalışma alanı, her masada priz ve hızlı Wi-Fi var.',
        address: 'Kanalboyu Cad. Merkez / Malatya',
        lat: 38.3485,
        lng: 38.3180,
        transportNote: 'Trambüs ile Merkez durağında inip 5 dk yürüyüş',
        studentDiscount: true,
        avgRating: 4.8,
        voteCount: 42,
        myRating: 5,
      ),
      Place(
        id: 'pl-2',
        name: 'Kampüs Ev Yemekleri Lokantası',
        tags: const ['uygun_yemek'],
        description: '3 çeşit sulu yemek + ayran öğrenciye özel indirimli.',
        address: 'Üniversite Mah. Kampüs Karşısı',
        lat: 38.3380,
        lng: 38.4260,
        transportNote: 'Yurttan yürüyerek 10 dk veya 17B otobüsü',
        studentDiscount: true,
        avgRating: 4.5,
        voteCount: 67,
      ),
      Place(
        id: 'pl-3',
        name: '7/24 Vize-Final Çalışma Kafe',
        tags: const ['sessiz_ders', 'gece_acik'],
        description: 'Sınav dönemlerinde sabaha kadar açık, çay ikramı var.',
        address: 'Fahri Kayahan Blv. Yeşilyurt / Malatya',
        lat: 38.3401,
        lng: 38.2910,
        transportNote: '17B otobüsü doğrudan önünden geçiyor',
        studentDiscount: false,
        avgRating: 4.6,
        voteCount: 29,
      ),
    ];

    leaves = [
      LeaveEntry(id: 'lv-1', start: today.subtract(const Duration(days: 15)), end: today.subtract(const Duration(days: 13)), note: 'Aile ziyareti'),
      LeaveEntry(id: 'lv-2', start: today.subtract(const Duration(days: 35)), end: today.subtract(const Duration(days: 34)), note: 'Hafta sonu izni'),
    ];

    notes = [
      PersonalNote(id: 'nt-1', body: 'Yurt son giriş saati 23:00 — Cuma akşamı kütüphaneden 22:30 ringiyle dön.', createdAt: now.subtract(const Duration(days: 1))),
      PersonalNote(id: 'nt-2', body: 'Çamaşır deterjanı ve yumuşatıcı alınacak.', createdAt: now.subtract(const Duration(days: 3))),
    ];

    notifications = [
      AppNotification(id: 'n-1', type: 'announcement', title: '🚨 Planlı Sıcak Su Bakım Çalışması', body: 'Yarın 10:00 – 13:00 saatleri arasında sıcak su kesintisi yaşanacaktır.', isRead: false, createdAt: now.subtract(const Duration(hours: 3))),
      AppNotification(id: 'n-2', type: 'ticket', title: 'Talebiniz güncellendi', body: 'Teknik servis ekibine yönlendirildi, bugün kontrol edilecek.', isRead: false, createdAt: now.subtract(const Duration(hours: 2))),
      AppNotification(id: 'n-3', type: 'swap', title: 'Birebir becayiş eşleşmesi bulundu!', body: 'Beydağı A Blok Erkek Yurdu → İlhan Akıncı Erkek Yurdu yönünde karşılıklı ilan mevcut.', isRead: true, createdAt: now.subtract(const Duration(hours: 5))),
    ];

    mealComments = [
      MealComment(
        id: 'mc-1',
        dormitoryId: 'dorm-4',
        mealDate: today,
        kind: 'kahvalti',
        userId: 'user-student-2',
        body: 'Bugün kahvaltıda menemen ve çay gayet sıcaktı, erkenden yetişmeye değer.',
        createdAt: DateTime(today.year, today.month, today.day, 8, 15),
      ),
      MealComment(
        id: 'mc-2',
        dormitoryId: 'dorm-4',
        mealDate: today,
        kind: 'kahvalti',
        userId: 'user-student-3',
        body: 'Poğaçalar taze ama peynir porsiyonu biraz küçük kalmış.',
        createdAt: DateTime(today.year, today.month, today.day, 9, 40),
      ),
      MealComment(
        id: 'mc-3',
        dormitoryId: 'dorm-4',
        mealDate: today,
        kind: 'aksam',
        userId: 'user-student-2',
        body: 'Akşam çorbası çok iyiydi, ana yemek porsiyonu doyurucu.',
        createdAt: DateTime(today.year, today.month, today.day, 17, 50),
      ),
      MealComment(
        id: 'mc-4',
        dormitoryId: 'dorm-4',
        mealDate: today,
        kind: 'aksam',
        userId: 'user-student-3',
        body: '19:30 civarı sıra biraz uzuyor, erken inmek rahat oluyor.',
        createdAt: DateTime(today.year, today.month, today.day, 18, 25),
      ),
    ];

    forumTopics = [
      ForumTopic(
        id: 'ft-1',
        userId: 'user-student-2',
        dormitoryId: null,
        category: 'Tavsiye',
        title: 'Final haftasında kampüste en sakin çalışma alanı neresi?',
        body: 'Kütüphane akşam 19:00’dan sonra çok doluyor. Priz ve Wi-Fi sıkıntısı olmayan, gece geç saate kadar açık sessiz yer öneriniz var mı?',
        replyCount: 2,
        createdAt: now.subtract(const Duration(hours: 6)),
        expiresAt: now.add(const Duration(days: 2, hours: 18)),
      ),
      ForumTopic(
        id: 'ft-2',
        userId: 'user-student-5',
        dormitoryId: 'dorm-1',
        category: 'Yurt Yaşamı',
        title: 'Trambüs ve 17B en yoğun hangi saatlerde oluyor?',
        body: 'Sabah 08:30 dersi için yurttan kaçta çıkmamı önerirsiniz? Tecrübeli arkadaşlar yazabilir mi?',
        replyCount: 1,
        createdAt: now.subtract(const Duration(hours: 14)),
        expiresAt: now.add(const Duration(days: 2, hours: 10)),
      ),
    ];

    forumCommentsByTopic['ft-1'] = [
      ForumComment(
        id: 'fc-1',
        topicId: 'ft-1',
        userId: 'user-student-3',
        body: 'Kanalboyu Kitap & Kahve Evi’nin üst katı tamamen sessiz, her masada priz var.',
        createdAt: now.subtract(const Duration(hours: 4)),
      ),
      ForumComment(
        id: 'fc-2',
        topicId: 'ft-1',
        parentCommentId: 'fc-1',
        userId: 'user-student-1',
        body: 'Katılıyorum, sınav dönemi saat 18:00’den önce gidersen rahat yer bulursun.',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
    ];

    forumCommentsByTopic['ft-2'] = [
      ForumComment(
        id: 'fc-3',
        topicId: 'ft-2',
        userId: 'user-student-2',
        body: '07:45 ringi veya 07:50 trambüsü en rahatı, 08:05 sonrası ayakta kalıyor.',
        createdAt: now.subtract(const Duration(hours: 9)),
      ),
    ];

    mezatItems = [
      MezatItem(
        id: 'mz-1',
        userId: 'user-student-2',
        dormitoryId: 'dorm-5',
        listingType: 'satilik',
        category: 'Elektronik',
        title: 'Az Kullanılmış Kettle (1.7L)',
        description: 'Yurttan ayrıldığım için satılık. Çelik gövde, çalışır durumda, kutusu duruyor.',
        price: 350,
        status: 'active',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      MezatItem(
        id: 'mz-2',
        userId: 'user-student-3',
        dormitoryId: 'dorm-6',
        listingType: 'kiralik',
        category: 'Elektronik',
        title: 'Bilimsel Hesap Makinesi (Casio fx-991EX)',
        description: 'Vize ve final haftalarında sınavlık kiralayabilirim. Temiz teslim edip temiz alıyorum.',
        price: 60,
        rentalPeriod: 'haftalik',
        status: 'active',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      MezatItem(
        id: 'mz-3',
        userId: 'user-student-5',
        dormitoryId: 'dorm-1',
        listingType: 'satilik',
        category: 'Ders Kitabı',
        title: 'Temiz Diferansiyel Denklemler & Lineer Cebir Seti',
        description: 'Not alınmamış, sıfır ayarında iki kitap birlikte uygun fiyata.',
        price: 220,
        status: 'active',
        createdAt: now.subtract(const Duration(days: 1, hours: 6)),
      ),
    ];

    reports = [
      {
        'id': 'rep-1',
        'target_type': 'community_post',
        'target_id': 'p-1',
        'reason': 'Fiyat piyasanın çok üzerinde yazılmış, kontrol edilmesini rica ederim.',
        'status': 'open',
        'created_at': now.subtract(const Duration(hours: 2)),
      },
    ];
  }

  Stream<List<LaundryMachine>> watchMachines(String dormId) async* {
    yield List<LaundryMachine>.from(machinesByDorm[dormId] ?? const []);
    await for (final _ in _machineCtrl.stream) {
      yield List<LaundryMachine>.from(machinesByDorm[dormId] ?? const []);
    }
  }

  void notifyMachines() => _machineCtrl.add(null);

  Stream<List<ChatMessage>> watchMessages(String convId) async* {
    List<ChatMessage> sorted() {
      final list = List<ChatMessage>.from(messagesByConv[convId] ?? const []);
      list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return list;
    }

    yield sorted();
    await for (final _ in _msgCtrl.stream) {
      yield sorted();
    }
  }

  void notifyMessages() => _msgCtrl.add(null);

  Stream<int> watchUnread() async* {
    yield notifications.where((n) => !n.isRead).length;
    await for (final _ in _notifCtrl.stream) {
      yield notifications.where((n) => !n.isRead).length;
    }
  }

  void pushNotification(String type, String title, String? body) {
    notifications.insert(
      0,
      AppNotification(
        id: 'n-${DateTime.now().microsecondsSinceEpoch}',
        type: type,
        title: title,
        body: body,
        isRead: false,
        createdAt: DateTime.now(),
      ),
    );
    _notifCtrl.add(null);
  }

  String ensureConversation({required String kind, required String refId, required String title, bool isGroup = false}) {
    final existing = conversations.where((c) => c.id == '$kind-$refId' || c.title == title).firstOrNull;
    if (existing != null) return existing.id;
    final id = '$kind-$refId';
    conversations.insert(0, Conversation(id: id, kind: kind, title: title, isGroup: isGroup, createdAt: DateTime.now()));
    messagesByConv.putIfAbsent(id, () => []);
    return id;
  }

  void blockUser(String blockerId, String targetId) {
    if (blockerId == targetId) return;
    blockedByUser.putIfAbsent(blockerId, () => <String>{}).add(targetId);
    notifyMessages();
  }

  void unblockUser(String blockerId, String targetId) {
    blockedByUser[blockerId]?.remove(targetId);
    notifyMessages();
  }

  final List<TrustScoreLog> trustScoreLogs = [];

  int adjustTrustScore({
    required String userId,
    required int delta,
    required String reason,
    String sourceType = 'manual',
    String? sourceId,
    String? adminId,
  }) {
    if (delta == 0) throw Exception('Puan değişimi sıfır olamaz.');
    final cleanReason = reason.trim();
    if (cleanReason.length < 3) throw Exception('Lütfen en az 3 karakterlik sebep girin.');

    int oldScore = 100;
    final idx = managedUsers.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      oldScore = managedUsers[idx].trustScore;
    } else if (currentProfile.id == userId) {
      oldScore = currentProfile.trustScore;
    } else {
      throw Exception('Kullanıcı bulunamadı.');
    }

    final newScore = (oldScore + delta).clamp(0, 100);
    if (idx != -1) {
      final u = managedUsers[idx];
      managedUsers[idx] = Profile(
        id: u.id,
        email: u.email,
        username: u.username,
        eduEmail: u.eduEmail,
        isEduVerified: u.isEduVerified,
        role: u.role,
        fullName: u.fullName,
        department: u.department,
        classYear: u.classYear,
        dormitoryId: u.dormitoryId,
        blockId: u.blockId,
        roomType: u.roomType,
        roomNo: u.roomNo,
        pinned: u.pinned,
        leaveQuota: u.leaveQuota,
        trustScore: newScore,
        curfewReminder: u.curfewReminder,
        prefs: u.prefs,
        isVerified: u.isVerified,
        isBlocked: u.isBlocked,
        registeredViaGsb: u.registeredViaGsb,
        registeredInMalatya: u.registeredInMalatya,
        registeredWifiSsid: u.registeredWifiSsid,
        registeredLat: u.registeredLat,
        registeredLng: u.registeredLng,
      );
    }
    if (currentProfile.id == userId) {
      final u = currentProfile;
      currentProfile = Profile(
        id: u.id,
        email: u.email,
        username: u.username,
        eduEmail: u.eduEmail,
        isEduVerified: u.isEduVerified,
        role: u.role,
        fullName: u.fullName,
        department: u.department,
        classYear: u.classYear,
        dormitoryId: u.dormitoryId,
        blockId: u.blockId,
        roomType: u.roomType,
        roomNo: u.roomNo,
        pinned: u.pinned,
        leaveQuota: u.leaveQuota,
        trustScore: newScore,
        curfewReminder: u.curfewReminder,
        prefs: u.prefs,
        isVerified: u.isVerified,
        isBlocked: u.isBlocked,
        registeredViaGsb: u.registeredViaGsb,
        registeredInMalatya: u.registeredInMalatya,
        registeredWifiSsid: u.registeredWifiSsid,
        registeredLat: u.registeredLat,
        registeredLng: u.registeredLng,
      );
    }

    trustScoreLogs.insert(
      0,
      TrustScoreLog(
        id: 'ts-${DateTime.now().microsecondsSinceEpoch}',
        userId: userId,
        adminId: adminId,
        delta: delta,
        oldScore: oldScore,
        newScore: newScore,
        reason: cleanReason,
        sourceType: sourceType,
        sourceId: sourceId,
        createdAt: DateTime.now(),
      ),
    );
    notifications.insert(
      0,
      AppNotification(
        id: 'n-ts-${DateTime.now().microsecondsSinceEpoch}',
        type: 'trust_score',
        title: newScore < oldScore ? 'Güven Skoru Düşürüldü' : 'Güven Skoru Güncellendi',
        body: 'Güven skorun $newScore/100 oldu. Sebep: $cleanReason',
        isRead: false,
        createdAt: DateTime.now(),
      ),
    );
    return newScore;
  }

  int revertTrustScoreLog(String logId, {String? adminId}) {
    final idx = trustScoreLogs.indexWhere((l) => l.id == logId);
    if (idx == -1) throw Exception('Kayıt bulunamadı.');
    final log = trustScoreLogs[idx];
    if (log.reverted) throw Exception('Bu işlem zaten geri alındı.');
    trustScoreLogs[idx] = TrustScoreLog(
      id: log.id,
      userId: log.userId,
      adminId: log.adminId,
      delta: log.delta,
      oldScore: log.oldScore,
      newScore: log.newScore,
      reason: log.reason,
      sourceType: log.sourceType,
      sourceId: log.sourceId,
      reverted: true,
      createdAt: log.createdAt,
    );
    return adjustTrustScore(
      userId: log.userId,
      delta: -log.delta,
      reason: 'Hata düzeltme / Geri alma: ${log.reason}',
      sourceType: 'revert',
      sourceId: log.id,
      adminId: adminId,
    );
  }

  bool isBlockedBetween(String a, String b) =>
      (blockedByUser[a]?.contains(b) ?? false) || (blockedByUser[b]?.contains(a) ?? false);

  void deleteAccount(String userId) {
    managedUsers.removeWhere((u) => u.id == userId);
    posts.removeWhere((p) => p.userId == userId);
    swapListings.removeWhere((s) => s.userId == userId);
    forumTopics.removeWhere((t) => t.userId == userId);
    for (final list in forumCommentsByTopic.values) {
      list.removeWhere((c) => c.userId == userId);
    }
    mezatItems.removeWhere((m) => m.userId == userId);
    mealComments.removeWhere((c) => c.userId == userId);
    leaves.clear();
    notes.clear();
    notifications.clear();
    blockedByUser.remove(userId);
    for (final s in blockedByUser.values) {
      s.remove(userId);
    }
  }

  void addSystemOrUserMessage(String convId, String senderId, String body) {
    final conv = conversations.where((c) => c.id == convId).firstOrNull;
    if (conv != null && !conv.isGroup) {
      final existing = messagesByConv[convId] ?? const [];
      final otherIds = existing.map((m) => m.senderId).where((id) => id != senderId).toSet();
      if (otherIds.any((other) => isBlockedBetween(senderId, other))) {
        throw Exception('Engelleme nedeniyle bu kullanıcıya mesaj gönderemezsiniz.');
      }
    }
    messagesByConv.putIfAbsent(convId, () => []).add(
          ChatMessage(
            id: 'm-${DateTime.now().microsecondsSinceEpoch}',
            senderId: senderId,
            body: body,
            createdAt: DateTime.now(),
          ),
        );
    notifyMessages();
  }
}

/// Rapor satırı modeli (Sistem Yöneticisi moderasyon paneli için)
class ModerationReport {
  ModerationReport({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.screenshotUrl,
  });

  final String id, targetType, targetId, reason, status;
  final DateTime createdAt;
  final String? screenshotUrl;

  String get targetLabel => switch (targetType) {
        'swap_listing' => 'Becayiş İlanı',
        'community_post' => 'Topluluk İlanı',
        'forum_topic' => 'Forum Başlığı',
        'forum_comment' => 'Forum Yorumu',
        'mezat_item' => 'Mezat İlanı',
        'place' => 'Mekan Önerisi',
        'user' => 'Kullanıcı',
        _ => targetType,
      };

      factory ModerationReport.fromJson(Json j) => ModerationReport(
        id: j['id'],
        targetType: j['target_type'],
        targetId: j['target_id'],
        reason: j['reason'],
        status: j['status'],
        createdAt: j['created_at'] is DateTime ? j['created_at'] as DateTime : DateTime.parse(j['created_at'] as String).toLocal(),
        screenshotUrl: j['screenshot_url'] as String?,
      );
}
