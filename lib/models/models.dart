// Veritabanı satırlarının Dart karşılıkları.

DateTime _dt(dynamic v) => DateTime.parse(v as String).toLocal();
DateTime? _dtn(dynamic v) => v == null ? null : _dt(v);
List<String> _strs(dynamic v) => (v as List?)?.map((e) => e.toString()).toList() ?? <String>[];
double? _dbl(dynamic v) => v == null ? null : (v as num).toDouble();
int _int(dynamic v) => v == null ? 0 : (v as num).toInt();

// --------------------------------------------------------------- Roller
enum UserRole { student, admin }

UserRole roleFrom(String s) => UserRole.values.firstWhere((e) => e.name == s, orElse: () => UserRole.student);

// --------------------------------------------------------------- Yurt
class Dormitory {
  Dormitory({
    required this.id,
    required this.name,
    required this.type,
    required this.address,
    required this.district,
    this.postalCode,
    this.lat,
    this.lng,
    this.phone,
    this.nearestStop,
    this.laundryCount = 17,
    this.dryerCount = 8,
  });

  final String id, name, type, address, district;
  final String? postalCode, phone, nearestStop;
  final double? lat, lng;
  final int laundryCount, dryerCount;

  bool get isFemale => type == 'kiz';
  String get typeLabel => isFemale ? 'Kız' : 'Erkek';
  String get fullAddress => [address, if (postalCode != null) postalCode, district].join(', ');

  factory Dormitory.fromJson(Map<String, dynamic> j) => Dormitory(
        id: j['id'],
        name: j['name'],
        type: j['dorm_type'],
        address: j['address'],
        district: j['district'] ?? 'Malatya',
        postalCode: j['postal_code'],
        lat: _dbl(j['lat']),
        lng: _dbl(j['lng']),
        phone: j['phone'],
        nearestStop: j['nearest_stop'],
        laundryCount: _int(j['laundry_machine_count']),
        dryerCount: j.containsKey('dryer_machine_count') ? _int(j['dryer_machine_count']) : 8,
      );
}

class DormBlock {
  DormBlock({required this.id, required this.dormitoryId, required this.name});
  final String id, dormitoryId, name;
  factory DormBlock.fromJson(Map<String, dynamic> j) =>
      DormBlock(id: j['id'], dormitoryId: j['dormitory_id'], name: j['name']);
}

// --------------------------------------------------------------- Profil
class Profile {
  Profile({
    required this.id,
    required this.email,
    required this.role,
    this.username,
    this.eduEmail,
    this.isEduVerified = false,
    this.fullName,
    this.department,
    this.classYear,
    this.dormitoryId,
    this.blockId,
    this.roomType,
    this.roomNo,
    this.pinned = const [],
    this.leaveQuota = 30,
    this.trustScore = 100,
    this.curfewReminder,
    this.prefs = const {},
    this.isVerified = false,
    this.isBlocked = false,
    this.registeredViaGsb = false,
    this.registeredInMalatya = false,
    this.registeredWifiSsid,
    this.registeredLat,
    this.registeredLng,
  });

  final String id, email;
  final UserRole role;
  final String? username, eduEmail, fullName, department, dormitoryId, blockId, roomType, roomNo, curfewReminder, registeredWifiSsid;
  final int? classYear;
  final double? registeredLat, registeredLng;
  final List<String> pinned;
  final int leaveQuota;
  final int trustScore;
  final Map<String, dynamic> prefs;
  final bool isVerified, isEduVerified, isBlocked, registeredViaGsb, registeredInMalatya;

  bool get isStaff => role == UserRole.admin;
  bool get needsSetup => role == UserRole.student && (dormitoryId == null || (fullName ?? '').isEmpty);
  String get firstName => (fullName ?? '').trim().split(' ').first;
  String get roleLabel => switch (role) {
        UserRole.student => 'Öğrenci',
        UserRole.admin => 'Sistem Yöneticisi',
      };
  bool pref(String key) => (prefs[key] as bool?) ?? true;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: j['id'],
        email: j['email'],
        role: roleFrom(j['role']),
        username: j['username'],
        eduEmail: j['edu_email'],
        isEduVerified: j['is_edu_verified'] == true,
        fullName: j['full_name'],
        department: j['department'],
        classYear: j['class_year'] as int?,
        dormitoryId: j['dormitory_id'],
        blockId: j['block_id'],
        roomType: j['room_type'],
        roomNo: j['room_no'],
        pinned: _strs(j['pinned_modules']),
        leaveQuota: _int(j['leave_quota_days']),
        trustScore: ((j['trust_score'] as num?)?.toInt() ?? 100).clamp(0, 100),
        curfewReminder: j['curfew_reminder']?.toString(),
        prefs: Map<String, dynamic>.from(j['notification_prefs'] ?? {}),
        isVerified: j['is_verified'] == true,
        isBlocked: j['is_blocked'] == true,
        registeredViaGsb: j['registered_via_gsb'] == true,
        registeredInMalatya: j['registered_in_malatya'] == true,
        registeredWifiSsid: j['registered_wifi_ssid'],
        registeredLat: _dbl(j['registered_lat']),
        registeredLng: _dbl(j['registered_lng']),
      );
}


/// Başka öğrencilerin açık profili (ilan kartlarında gösterilir).
class PublicProfile {
  PublicProfile({required this.id, this.fullName, this.department, this.classYear, this.isVerified = false});
  final String id;
  final String? fullName, department;
  final int? classYear;
  final bool isVerified;

  String get name => (fullName == null || fullName!.isEmpty) ? 'Öğrenci' : fullName!;
  String get subtitle => [
        if (department != null && department!.isNotEmpty) department,
        if (classYear != null && classYear! > 0) '$classYear. sınıf',
      ].join(' • ');

  factory PublicProfile.fromJson(Map<String, dynamic> j) => PublicProfile(
        id: j['id'],
        fullName: j['full_name'],
        department: j['department'],
        classYear: j['class_year'] as int?,
        isVerified: j['is_verified'] == true,
      );
}

// --------------------------------------------------------------- Duyuru
class Announcement {
  Announcement({
    required this.id,
    required this.dormitoryId,
    required this.title,
    required this.body,
    required this.category,
    required this.publishedAt,
    this.imageUrl,
    this.isUrgent = false,
    this.isFeatured = false,
    this.targetBlockIds = const [],
  });

  final String id, dormitoryId, title, body, category;
  final String? imageUrl;
  final bool isUrgent, isFeatured;
  final DateTime publishedAt;
  final List<String> targetBlockIds;

  factory Announcement.fromJson(Map<String, dynamic> j) => Announcement(
        id: j['id'],
        dormitoryId: j['dormitory_id'],
        title: j['title'],
        body: j['body'],
        category: j['category'] ?? 'Genel',
        publishedAt: _dt(j['published_at']),
        imageUrl: j['image_url'],
        isUrgent: j['is_urgent'] == true,
        isFeatured: j['is_featured'] == true,
        targetBlockIds: _strs(j['target_block_ids']),
      );
}

// --------------------------------------------------------------- Yemek
class Meal {
  Meal({required this.id, required this.date, required this.kind, required this.items, this.calories, this.note});
  final String id, kind; // kahvalti | aksam
  final DateTime date;
  final List<String> items;
  final int? calories;
  final String? note;

  String get kindLabel => kind == 'kahvalti' ? 'Kahvaltı' : 'Akşam Yemeği';

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
        id: j['id'],
        date: DateTime.parse(j['meal_date'] as String),
        kind: j['kind'],
        items: _strs(j['items']),
        calories: j['calories'] as int?,
        note: j['note'],
      );
}

class MealStats {
  MealStats({this.avg = 0, this.count = 0, this.ateIn = 0, this.ateOut = 0});
  final double avg;
  final int count, ateIn, ateOut;
  int get total => ateIn + ateOut;
  double get inPct => total == 0 ? 0 : ateIn / total;

  factory MealStats.fromJson(Map<String, dynamic> j) => MealStats(
        avg: _dbl(j['avg_rating']) ?? 0,
        count: _int(j['rating_count']),
        ateIn: _int(j['ate_in']),
        ateOut: _int(j['ate_out']),
      );
}

class MealRequest {
  MealRequest({required this.id, required this.body, required this.supportCount, required this.supportedByMe, required this.isMine, required this.createdAt});
  final String id, body;
  final int supportCount;
  final bool supportedByMe, isMine;
  final DateTime createdAt;

  factory MealRequest.fromJson(Map<String, dynamic> j) => MealRequest(
        id: j['id'],
        body: j['body'],
        supportCount: _int(j['support_count']),
        supportedByMe: j['supported_by_me'] == true,
        isMine: j['is_mine'] == true,
        createdAt: _dt(j['created_at']),
      );
}

/// Günlük yemekhane yorum saat penceresi:
/// - 06:00–16:00 → `'kahvalti'`
/// - 16:00–23:00 → `'aksam'`
/// - Diğer saatler (23:00–06:00) → `null` (kapalı ve gizli)
String? activeMealCommentKind(DateTime now) {
  final h = now.hour;
  if (h >= 6 && h < 16) return 'kahvalti';
  if (h >= 16 && h < 23) return 'aksam';
  return null;
}

bool isMealCommentWindowOpen(String kind, DateTime now) => activeMealCommentKind(now) == kind;

String mealCommentWindowLabel(String kind) => kind == 'kahvalti' ? '06:00–16:00' : '16:00–23:00';

class MealComment {
  MealComment({
    required this.id,
    required this.dormitoryId,
    required this.mealDate,
    required this.kind,
    required this.userId,
    required this.body,
    required this.createdAt,
    this.mealId,
  });

  final String id, dormitoryId, kind, userId, body;
  final String? mealId;
  final DateTime mealDate, createdAt;

  factory MealComment.fromJson(Map<String, dynamic> j) => MealComment(
        id: j['id'],
        dormitoryId: j['dormitory_id'],
        mealId: j['meal_id'],
        mealDate: DateTime.parse(j['meal_date'] as String),
        kind: j['kind'],
        userId: j['user_id'],
        body: j['body'],
        createdAt: _dt(j['created_at']),
      );
}

// --------------------------------------------------------------- Bilet
enum TicketStatus {
  iletildi('iletildi', 'İletildi'),
  inceleniyor('inceleniyor', 'İnceleniyor'),
  islemeAlindi('isleme_alindi', 'İşleme Alındı'),
  cozuldu('cozuldu', 'Çözüldü');

  const TicketStatus(this.db, this.label);
  final String db, label;
  static TicketStatus from(String s) => values.firstWhere((e) => e.db == s, orElse: () => iletildi);
}

class Ticket {
  Ticket({
    required this.id,
    required this.kind,
    required this.category,
    required this.description,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.dormitoryId,
    this.blockName,
    this.roomNo,
    this.photoUrls = const [],
    this.isAnonymous = false,
    this.requesterName,
  });

  final String id, kind, category, description;
  final TicketStatus status;
  final DateTime createdAt, updatedAt;
  final String? dormitoryId, blockName, roomNo, requesterName;
  final List<String> photoUrls;
  final bool isAnonymous;

  bool get isFault => kind == 'ariza';
  String get kindLabel => isFault ? 'Arıza / Bakım' : 'Şikayet / Öneri';

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        id: j['id'],
        kind: j['kind'],
        category: j['category'],
        description: j['description'],
        status: TicketStatus.from(j['status']),
        createdAt: _dt(j['created_at']),
        updatedAt: _dt(j['updated_at']),
        dormitoryId: j['dormitory_id'],
        blockName: j['block_name'],
        roomNo: j['room_no'],
        photoUrls: _strs(j['photo_urls']),
        isAnonymous: j['is_anonymous'] == true,
        requesterName: j['requester_name'],
      );
}

class TicketEvent {
  TicketEvent({required this.id, required this.status, required this.isStaff, required this.createdAt, this.message});
  final String id;
  final TicketStatus status;
  final bool isStaff;
  final String? message;
  final DateTime createdAt;

  factory TicketEvent.fromJson(Map<String, dynamic> j) => TicketEvent(
        id: j['id'],
        status: TicketStatus.from(j['status']),
        isStaff: j['author_is_staff'] == true,
        message: j['message'],
        createdAt: _dt(j['created_at']),
      );
}

// --------------------------------------------------------------- Çamaşırhane
class LaundryMachine {
  LaundryMachine({
    required this.id,
    required this.number,
    required this.status,
    this.kind = 'camasir',
    this.endsAt,
  });
  final String id, status, kind; // status: bos | dolu | arizali | kind: camasir | kurutma
  final int number;
  final DateTime? endsAt;

  bool get isDryer => kind == 'kurutma';
  String get kindLabel => isDryer ? 'Kurutma' : 'Çamaşır';

  Duration? get remaining {
    if (status != 'dolu' || endsAt == null) return null;
    final d = endsAt!.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  /// Süresi bitmiş ama henüz boşaltılmamış makine: çamaşır alınmayı bekliyor.
  bool get isDone => status == 'dolu' && remaining == Duration.zero;
  bool get isBroken => status == 'arizali';
  bool get isFree => status == 'bos';

  factory LaundryMachine.fromJson(Map<String, dynamic> j) => LaundryMachine(
        id: j['id'],
        number: _int(j['number']),
        status: j['status'],
        kind: (j['machine_kind'] as String?) ?? 'camasir',
        endsAt: _dtn(j['ends_at']),
      );
}

// --------------------------------------------------------------- Kantin / ulaşım
class CanteenItem {
  CanteenItem({required this.id, required this.category, required this.name, required this.price, required this.updatedAt, this.sortOrder = 0, this.dormitoryId});
  final String id, category, name;
  final double price;
  final int sortOrder;
  final String? dormitoryId;
  final DateTime updatedAt;

  factory CanteenItem.fromJson(Map<String, dynamic> j) => CanteenItem(
        id: j['id'],
        category: j['category'],
        name: j['name'],
        price: _dbl(j['price']) ?? 0,
        sortOrder: _int(j['sort_order']),
        dormitoryId: j['dormitory_id'],
        updatedAt: _dt(j['updated_at']),
      );
}

class TransportRoute {
  TransportRoute({required this.id, required this.name, required this.kind, this.direction, this.stopName, this.weekday = const [], this.weekend = const []});
  final String id, name, kind;
  final String? direction, stopName;
  final List<String> weekday, weekend; // "HH:mm:ss"

  factory TransportRoute.fromJson(Map<String, dynamic> j) {
    final deps = (j['transport_departures'] as List?) ?? [];
    List<String> pick(String k) => deps
        .where((d) => d['day_kind'] == k)
        .map((d) => (d['departure_time'] as String).substring(0, 5))
        .toList()
      ..sort();
    return TransportRoute(
      id: j['id'],
      name: j['name'],
      kind: j['route_kind'],
      direction: j['direction'],
      stopName: j['stop_name'],
      weekday: pick('weekday'),
      weekend: pick('weekend'),
    );
  }
}

// --------------------------------------------------------------- Becayiş
class SwapListing {
  SwapListing({
    required this.id,
    required this.userId,
    required this.fromDormId,
    required this.targetDormIds,
    required this.urgency,
    required this.status,
    required this.createdAt,
    required this.expiresAt,
    this.roomType,
    this.reason,
  });

  final String id, userId, fromDormId, urgency, status;
  final List<String> targetDormIds;
  final String? roomType, reason;
  final DateTime createdAt, expiresAt;

  bool get isUrgent => urgency == 'acil';

  factory SwapListing.fromJson(Map<String, dynamic> j) => SwapListing(
        id: j['id'],
        userId: j['user_id'],
        fromDormId: j['from_dorm_id'],
        targetDormIds: _strs(j['target_dorm_ids']),
        urgency: j['urgency'],
        status: j['status'],
        createdAt: _dt(j['created_at']),
        expiresAt: _dt(j['expires_at']),
        roomType: j['room_type'],
        reason: j['reason'],
      );
}

class SwapRequest {
  SwapRequest({required this.id, required this.listingId, required this.requesterId, required this.status, required this.createdAt, this.message});
  final String id, listingId, requesterId, status;
  final String? message;
  final DateTime createdAt;

  factory SwapRequest.fromJson(Map<String, dynamic> j) => SwapRequest(
        id: j['id'],
        listingId: j['listing_id'],
        requesterId: j['requester_id'],
        status: j['status'],
        message: j['message'],
        createdAt: _dt(j['created_at']),
      );
}

// --------------------------------------------------------------- Topluluk ilanları
enum PostKind {
  secondHand('second_hand'),
  ride('ride'),
  groupOrder('group_order'),
  borrow('borrow'),
  cargo('cargo'),
  game('game'),
  skill('skill');

  const PostKind(this.db);
  final String db;
  static PostKind from(String s) => values.firstWhere((e) => e.db == s);
}

class Post {
  Post({
    required this.id,
    required this.userId,
    required this.kind,
    required this.dormitoryId,
    required this.title,
    required this.status,
    required this.createdAt,
    this.blockName,
    this.description,
    this.category,
    this.price,
    this.isFree = false,
    this.photoUrls = const [],
    this.capacity,
    this.joinedCount = 0,
    this.startsAt,
    this.expiresAt,
    this.payload = const {},
  });

  final String id, userId, dormitoryId, title, status;
  final PostKind kind;
  final String? blockName, description, category;
  final double? price;
  final bool isFree;
  final List<String> photoUrls;
  final int? capacity;
  final int joinedCount;
  final DateTime? startsAt, expiresAt;
  final DateTime createdAt;
  final Map<String, dynamic> payload;

  bool get isOpen => status == 'open' && (expiresAt == null || expiresAt!.isAfter(DateTime.now()));
  int? get remainingSlots => capacity == null ? null : (capacity! - joinedCount).clamp(0, capacity!);

  factory Post.fromJson(Map<String, dynamic> j) => Post(
        id: j['id'],
        userId: j['user_id'],
        kind: PostKind.from(j['kind']),
        dormitoryId: j['dormitory_id'],
        title: j['title'],
        status: j['status'],
        createdAt: _dt(j['created_at']),
        blockName: j['block_name'],
        description: j['description'],
        category: j['category'],
        price: _dbl(j['price']),
        isFree: j['is_free'] == true,
        photoUrls: _strs(j['photo_urls']),
        capacity: j['capacity'] as int?,
        joinedCount: _int(j['joined_count']),
        startsAt: _dtn(j['starts_at']),
        expiresAt: _dtn(j['expires_at']),
        payload: Map<String, dynamic>.from(j['payload'] ?? {}),
      );
}

class PostResponse {
  PostResponse({required this.postId, required this.userId, required this.status, this.message});
  final String postId, userId, status;
  final String? message;
  factory PostResponse.fromJson(Map<String, dynamic> j) => PostResponse(
        postId: j['post_id'],
        userId: j['user_id'],
        status: j['status'],
        message: j['message'],
      );
}

// --------------------------------------------------------------- Sohbet
class Conversation {
  Conversation({
    required this.id,
    required this.kind,
    required this.isGroup,
    required this.createdAt,
    this.refId,
    this.title,
  });
  final String id, kind;
  final String? refId, title;
  final bool isGroup;
  final DateTime createdAt;
  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        id: j['id'],
        kind: j['kind'],
        refId: j['ref_id'],
        title: j['title'],
        isGroup: j['is_group'] == true,
        createdAt: _dt(j['created_at']),
      );
}

class ChatMessage {
  ChatMessage({required this.id, required this.senderId, required this.body, required this.createdAt});
  final String id, senderId, body;
  final DateTime createdAt;
  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'],
        senderId: j['sender_id'],
        body: j['body'],
        createdAt: _dt(j['created_at']),
      );
}

class ChatSummary {
  const ChatSummary({
    required this.conversationId,
    required this.unreadCount,
    this.lastMessage,
    this.lastMessageAt,
    this.lastSenderId,
  });

  final String conversationId;
  final int unreadCount;
  final String? lastMessage, lastSenderId;
  final DateTime? lastMessageAt;

  bool get hasUnread => unreadCount > 0;
}

// --------------------------------------------------------------- Mekan
class Place {
  Place({
    required this.id,
    required this.name,
    required this.tags,
    required this.avgRating,
    required this.voteCount,
    this.description,
    this.address,
    this.lat,
    this.lng,
    this.transportNote,
    this.studentDiscount = false,
    this.isSponsored = false,
    this.campaignText,
    this.sponsorExpiresAt,
    this.myRating,
    this.createdBy,
  });
  final String id, name;
  final List<String> tags;
  final String? description, address, transportNote, campaignText, createdBy;
  final double? lat, lng;
  final bool studentDiscount, isSponsored;
  final DateTime? sponsorExpiresAt;
  final double avgRating;
  final int voteCount;
  final int? myRating;

  bool get isActiveSponsored =>
      isSponsored && (sponsorExpiresAt == null || sponsorExpiresAt!.isAfter(DateTime.now()));

  int? get sponsorRemainingDays {
    if (!isSponsored || sponsorExpiresAt == null) return null;
    final diff = sponsorExpiresAt!.difference(DateTime.now());
    if (diff.isNegative) return 0;
    return (diff.inHours / 24).ceil();
  }

  factory Place.fromJson(Map<String, dynamic> j) => Place(
        id: j['id'],
        name: j['name'],
        tags: _strs(j['tags']),
        description: j['description'],
        address: j['address'],
        lat: _dbl(j['lat']),
        lng: _dbl(j['lng']),
        transportNote: j['transport_note'],
        studentDiscount: j['student_discount'] == true,
        isSponsored: j['is_sponsored'] == true,
        campaignText: j['campaign_text'],
        sponsorExpiresAt: _dtn(j['sponsor_expires_at']),
        avgRating: _dbl(j['avg_rating']) ?? 0,
        voteCount: _int(j['vote_count']),
        myRating: j['my_rating'] as int?,
        createdBy: j['created_by'] as String?,
      );
}

// --------------------------------------------------------------- Öğrenci Toplu Forumu
const List<String> forumCategories = ['Genel', 'Tavsiye', 'Ders & Sınav', 'Yurt Yaşamı', 'Etkinlik'];
const int maxForumDurationDays = 3;

/// Forum ve Mezat görünürlük kapsamı yardımcıları
String genderDormScopeValue(Dormitory? myDorm) =>
    (myDorm?.isFemale ?? false) ? 'female_dorms' : 'male_dorms';

String genderDormScopeLabel(Dormitory? myDorm) =>
    (myDorm?.isFemale ?? false) ? 'Kız Yurtları' : 'Erkek Yurtları';

bool canUserViewDormScope({
  required String visibility,
  required String? targetDormId,
  required String ownerId,
  required Profile me,
  required Dormitory? myDorm,
}) {
  if (me.isStaff || ownerId == me.id) return true;
  return switch (visibility) {
    'female_dorms' => myDorm?.isFemale == true,
    'male_dorms' => myDorm != null && !myDorm.isFemale,
    'dorm' => me.dormitoryId != null && targetDormId == me.dormitoryId,
    _ => true,
  };
}

class ForumTopic {
  ForumTopic({
    required this.id,
    required this.userId,
    required this.category,
    required this.title,
    required this.body,
    required this.replyCount,
    required this.createdAt,
    required this.expiresAt,
    this.dormitoryId,
    this.visibility = 'all',
    this.isAnonymous = false,
  });

  final String id, userId, category, title, body, visibility;
  final String? dormitoryId;
  final int replyCount;
  final DateTime createdAt, expiresAt;
  final bool isAnonymous;

  bool isExpired(DateTime now) => !expiresAt.isAfter(now);

  String remainingLabel(DateTime now) {
    final diff = expiresAt.difference(now);
    if (diff.isNegative || diff.inMinutes <= 0) return 'Süresi doldu';
    final days = diff.inDays;
    final hours = diff.inHours.remainder(24);
    if (days > 0) return hours > 0 ? '$days gün $hours sa kaldı' : '$days gün kaldı';
    if (diff.inHours > 0) return '${diff.inHours} sa kaldı';
    return '${diff.inMinutes} dk kaldı';
  }

  factory ForumTopic.fromJson(Map<String, dynamic> j) {
    final dormId = j['dormitory_id'] as String?;
    final rawVis = j['visibility'] as String?;
    return ForumTopic(
      id: j['id'],
      userId: j['user_id'],
      dormitoryId: dormId,
      visibility: rawVis ?? (dormId != null ? 'dorm' : 'all'),
      category: j['category'] ?? 'Genel',
      title: j['title'],
      body: j['body'],
      replyCount: _int(j['reply_count']),
      createdAt: _dt(j['created_at']),
      expiresAt: _dt(j['expires_at']),
      isAnonymous: j['is_anonymous'] == true,
    );
  }
}

class ForumComment {
  ForumComment({
    required this.id,
    required this.topicId,
    required this.userId,
    required this.body,
    required this.createdAt,
    this.parentCommentId,
    this.isAnonymous = false,
    this.likeCount = 0,
    this.likedByMe = false,
  });

  final String id, topicId, userId, body;
  final String? parentCommentId;
  final DateTime createdAt;
  final bool isAnonymous;
  final int likeCount;
  final bool likedByMe;

  factory ForumComment.fromJson(
    Map<String, dynamic> j, {
    int likeCount = 0,
    bool likedByMe = false,
  }) =>
      ForumComment(
        id: j['id'],
        topicId: j['topic_id'],
        parentCommentId: j['parent_comment_id'],
        userId: j['user_id'],
        body: j['body'],
        createdAt: _dt(j['created_at']),
        isAnonymous: j['is_anonymous'] == true,
        likeCount: likeCount,
        likedByMe: likedByMe,
      );
}

// --------------------------------------------------------------- Mezat (Satılık / Kiralık)
const List<String> mezatCategories = ['Elektronik', 'Mini Buzdolabı', 'Ders Kitabı', 'Mobilya', 'Kırtasiye', 'Spor', 'Diğer'];
const Map<String, String> mezatRentalPeriods = {
  'gunluk': 'Günlük',
  'haftalik': 'Haftalık',
  'aylik': 'Aylık',
};

String normalizeTrPhone(String raw) => raw.replaceAll(RegExp(r'[^0-9]'), '');

bool isValidTrPhone(String raw) {
  final d = normalizeTrPhone(raw);
  return d.length >= 10 && d.length <= 12 && (d.startsWith('05') || d.startsWith('5') || d.startsWith('905'));
}

class MezatItem {
  MezatItem({
    required this.id,
    required this.userId,
    required this.listingType,
    required this.category,
    required this.title,
    required this.description,
    required this.price,
    required this.status,
    required this.createdAt,
    this.dormitoryId,
    this.visibility = 'all',
    this.rentalPeriod,
    this.photoUrls = const [],
  });

  final String id, userId, listingType, category, title, description, status, visibility;
  final String? dormitoryId, rentalPeriod;
  final double price;
  final List<String> photoUrls;
  final DateTime createdAt;

  bool get isSatilik => listingType == 'satilik';
  bool get isKiralik => listingType == 'kiralik';
  String get typeLabel => isKiralik ? 'Kiralık' : 'Satılık';
  String get periodLabel => rentalPeriod == null ? '' : (mezatRentalPeriods[rentalPeriod] ?? '');
  String get priceText {
    final p = '${price.toStringAsFixed(0)} ₺';
    return isKiralik && periodLabel.isNotEmpty ? '$p / $periodLabel' : p;
  }

  factory MezatItem.fromJson(Map<String, dynamic> j) => MezatItem(
        id: j['id'],
        userId: j['user_id'],
        dormitoryId: j['dormitory_id'],
        visibility: (j['visibility'] as String?) ?? 'all',
        listingType: j['listing_type'],
        category: j['category'] ?? 'Diğer',
        title: j['title'],
        description: j['description'],
        price: _dbl(j['price']) ?? 0,
        rentalPeriod: j['rental_period'],
        photoUrls: _strs(j['photo_urls']),
        status: j['status'] ?? 'active',
        createdAt: _dt(j['created_at']),
      );
}

// --------------------------------------------------------------- Kişisel
class LeaveEntry {
  LeaveEntry({required this.id, required this.start, required this.end, this.note});
  final String id;
  final DateTime start, end;
  final String? note;
  int get days => end.difference(start).inDays + 1;
  factory LeaveEntry.fromJson(Map<String, dynamic> j) => LeaveEntry(
        id: j['id'],
        start: DateTime.parse(j['start_date'] as String),
        end: DateTime.parse(j['end_date'] as String),
        note: j['note'],
      );
}

class PersonalNote {
  PersonalNote({required this.id, required this.body, required this.createdAt});
  final String id, body;
  final DateTime createdAt;
  factory PersonalNote.fromJson(Map<String, dynamic> j) =>
      PersonalNote(id: j['id'], body: j['body'], createdAt: _dt(j['created_at']));
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.isRead,
    required this.createdAt,
    this.userId,
    this.body,
    this.data = const {},
  });
  final String id, type, title;
  final String? userId, body;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic> data;
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'],
        userId: j['user_id']?.toString(),
        type: j['type'],
        title: j['title'],
        body: j['body'],
        isRead: j['is_read'] == true,
        createdAt: _dt(j['created_at']),
        data: (j['data'] as Map<String, dynamic>?) ?? const {},
      );
}

class DormChangeRequest {
  DormChangeRequest({
    required this.id,
    required this.userId,
    required this.requestedDormId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.currentDormId,
    this.adminNote,
    this.resolvedAt,
  });

  final String id, userId, requestedDormId, reason, status;
  final String? currentDormId, adminNote;
  final DateTime createdAt;
  final DateTime? resolvedAt;

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  factory DormChangeRequest.fromJson(Map<String, dynamic> j) => DormChangeRequest(
        id: j['id'].toString(),
        userId: j['user_id'].toString(),
        currentDormId: j['current_dorm_id']?.toString(),
        requestedDormId: j['requested_dorm_id'].toString(),
        reason: (j['reason'] ?? '').toString(),
        status: (j['status'] ?? 'pending').toString(),
        adminNote: j['admin_note']?.toString(),
        createdAt: _dt(j['created_at']),
        resolvedAt: j['resolved_at'] == null ? null : _dt(j['resolved_at']),
      );
}

// --------------------------------------------------------------- Güven Skoru Geçmişi
class TrustScoreLog {
  TrustScoreLog({
    required this.id,
    required this.userId,
    required this.delta,
    required this.oldScore,
    required this.newScore,
    required this.reason,
    required this.sourceType,
    required this.createdAt,
    this.adminId,
    this.sourceId,
    this.reverted = false,
  });

  final String id, userId, reason, sourceType;
  final String? adminId, sourceId;
  final int delta, oldScore, newScore;
  final bool reverted;
  final DateTime createdAt;

  factory TrustScoreLog.fromJson(Map<String, dynamic> j) => TrustScoreLog(
        id: j['id'].toString(),
        userId: j['user_id'].toString(),
        adminId: j['admin_id']?.toString(),
        delta: _int(j['delta']),
        oldScore: _int(j['old_score']),
        newScore: _int(j['new_score']),
        reason: (j['reason'] ?? '').toString(),
        sourceType: (j['source_type'] ?? 'manual').toString(),
        sourceId: j['source_id']?.toString(),
        reverted: j['reverted'] == true,
        createdAt: _dt(j['created_at']),
      );
}
