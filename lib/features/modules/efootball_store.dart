import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/core.dart';

/// Eleme ağacında "boş / rakipsiz" slotu temsil eder (bay geçme veya iki oyuncunun da elenmesi).
const kEfBye = '__bye__';
const _kEfKey = 'efootball_tournament_v1';

/// Maç saati için izin verilen aralık: 20:00 – 23:30 (30 dk adımlarla), saat 00:00'da gün biter.
const int kEfSlotCount = 8;
const int kEfVoteOpenMin = 10;
const int kEfVoteCloseMin = 40;
const int kEfForfeitMin = 10;

const List<String> _months = ['Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz', 'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara'];

String efTimeLabel(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
String efDateLabel(DateTime t) => '${t.day} ${_months[t.month - 1]}';
String efCountdown(Duration d) {
  if (d.isNegative) return '0 dk';
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h > 0) return '$h sa $m dk';
  if (d.inMinutes > 0) return '${d.inMinutes} dk';
  return '${d.inSeconds} sn';
}

/// Kural bölümleri. `**kalın**` ve `!!kırmızı vurgu!!` işaretleri arayüzde biçimlenir.
class EfRuleSection {
  const EfRuleSection(this.title, this.icon, this.rules);
  final String title;
  final String icon; // arayüzde IconData'ya çevrilir
  final List<String> rules;
}

const List<EfRuleSection> efootballRuleSections = [
  EfRuleSection('Eşleşme & Maç Saati', 'schedule', [
    'Kontenjan dolunca eşleşmeler otomatik başlar; turnuva **eleme usulüdür** (kaybeden elenir).',
    'Maçlar **20:00 – 00:00** arasında oynanır. Eşleşme kartında **üstte yer alan oyuncu Ev Sahibi**dir.',
    'Saat için **3 farklı saat** önerilir. Rakip birini seçer ya da **yalnızca 1 kez** karşı teklif verebilir.',
    'Ortak saat bulunamazsa ya da **22:00**\'ye kadar kimse anlaşamazsa maç otomatik olarak !!23:30!!\'a atanır.',
  ]),
  EfRuleSection('Oda Kurulumu', 'meeting_room', [
    'Oda numarasını **Ev Sahibi** girer; belirlenen saatten itibaren en geç !!10 dakika!! içinde **8 haneli sayısal oda numarasını** sisteme yazmalıdır.',
    'Kod girilmezse Misafir "Ev sahibi odayı kurmadı" diyerek !!hükmen galip!! sayılır (zaman damgası sistemde tutulur).',
    'Maç süresi !!10 – 15 dakika!! aralığında **Ev Sahibi** tarafından belirlenir.',
    'Her iki tarafın da **oyuncu moralleri** !!Mükemmel!! olarak ayarlanmalıdır.',
    'Oda kurulurken !!Uzatmalar ve Penaltılar AÇIK!! olmalıdır.',
  ]),
  EfRuleSection('Kimlik & Hesap', 'badge', [
    'Maçlar **yalnızca cepteYURT profilinde kayıtlı eFootball Kullanıcı Adı** ile oynanır.',
    'Ekran görüntüsündeki oyuncu kullanıcı adı kayıtlı kullanıcı adı ile uyuşmazsa oyuncu !!otomatik diskalifiye!! edilir.',
    'Turnuva boyunca **başka bir kullanıcı adı ile giriş yapılamaz**. Kullanıcı adın eşleştiğin rakibe gösterilir.',
    'Hesap paylaşımı veya başkasına maç oynatma !!kalıcı yasak!! sebebidir.',
  ]),
  EfRuleSection('Sonuç Bildirimi', 'how_to_vote', [
    'Oylama paneli maç saatinden **10 dk sonra açılır, 40 dk sonra kapanır** (tekrar maçta **+10 dk uzatılır**). İşaretleme yapmak **kullanıcı sorumluluğundadır**.',
    'Süre bitene kadar seçim yapmayan oyuncunun yerine **karşı tarafın seçimi** kabul edilir.',
    'İki oyuncu da seçim yapmazsa !!her iki oyuncu da elenir!!.',
    'Seçimler birbirine zıtsa **maç geçmişini gösteren ekran görüntüsü** yüklemek zorunludur; sonucu yönetici belirler.',
    'Yanlış veya hileli seçim bildirimlerinde !!turnuvalardan kalıcı olarak banlanırsın!!.',
    'Rakibin gerçek skora liyakat göstermediğini düşünüyorsan **Şikayet Et** butonunu kullan.',
  ]),
  EfRuleSection('Bağlantı & Davranış', 'wifi_off', [
    'Bağlantı kopmaları **kullanıcı sorumluluğundadır**; galibiyet eFootball\'ın belirlediği sonuca göre verilir.',
    'İki oyuncunun aynı anda bağlantısı koparsa tekrar maç yapma isteği **oyuncuların kararına** bağlıdır.',
    'Küfür, hakaret ve sportmenlik dışı davranış !!diskalifiye!! sebebidir.',
  ]),
];

class EfPlayer {
  EfPlayer({required this.userId, required this.name, required this.gamerTag});
  final String userId;
  final String name;
  final String gamerTag;

  Map<String, dynamic> toJson() => {'userId': userId, 'name': name, 'gamerTag': gamerTag};
  factory EfPlayer.fromJson(Map<String, dynamic> j) => EfPlayer(
        userId: j['userId'] as String,
        name: (j['name'] as String?) ?? 'Öğrenci',
        gamerTag: (j['gamerTag'] as String?) ?? '',
      );
}

class EfMatch {
  EfMatch({required this.id, required this.round, required this.index, this.homeId, this.awayId});

  final String id;
  final int round;
  final int index;
  String? homeId;
  String? awayId;

  String? proposerId;
  List<DateTime> proposed = [];
  String? counterBy;
  List<DateTime> counter = [];
  bool counterUsed = false;
  DateTime? firstAgreedAt;
  DateTime? agreedAt;
  bool autoScheduled = false;

  String roomCode = '';
  DateTime? roomCodeAt;

  String? rematchRequestedBy;
  int rematchCount = 0;

  Map<String, String> votes = {};
  Set<String> evidence = {};
  Map<String, String> evidenceUrls = {};
  Set<String> reports = {};
  Map<String, String> reportDetails = {};
  Map<String, String> reportEvidenceUrls = {};
  bool dispute = false;
  String? winnerId;
  String resultNote = '';

  bool get decided => winnerId != null;
  bool get isPlayable => homeId != null && awayId != null && homeId != kEfBye && awayId != kEfBye;
  bool involves(String uid) => homeId == uid || awayId == uid;
  String? opponentOf(String uid) => homeId == uid ? awayId : (awayId == uid ? homeId : null);

  Map<String, dynamic> toJson() => {
        'id': id,
        'round': round,
        'index': index,
        'homeId': homeId,
        'awayId': awayId,
        'proposerId': proposerId,
        'proposed': [for (final d in proposed) d.toIso8601String()],
        'counterBy': counterBy,
        'counter': [for (final d in counter) d.toIso8601String()],
        'counterUsed': counterUsed,
        'firstAgreedAt': firstAgreedAt?.toIso8601String(),
        'agreedAt': agreedAt?.toIso8601String(),
        'autoScheduled': autoScheduled,
        'roomCode': roomCode,
        'roomCodeAt': roomCodeAt?.toIso8601String(),
        'rematchRequestedBy': rematchRequestedBy,
        'rematchCount': rematchCount,
        'votes': votes,
        'evidence': evidence.toList(),
        'evidenceUrls': evidenceUrls,
        'reports': reports.toList(),
        'reportDetails': reportDetails,
        'reportEvidenceUrls': reportEvidenceUrls,
        'dispute': dispute,
        'winnerId': winnerId,
        'resultNote': resultNote,
      };

  factory EfMatch.fromJson(Map<String, dynamic> j) {
    final m = EfMatch(
      id: j['id'] as String,
      round: (j['round'] as num).toInt(),
      index: (j['index'] as num).toInt(),
      homeId: j['homeId'] as String?,
      awayId: j['awayId'] as String?,
    );
    DateTime? d(dynamic v) => v == null ? null : DateTime.tryParse(v as String);
    m.proposerId = j['proposerId'] as String?;
    m.proposed = [for (final v in (j['proposed'] as List? ?? const [])) DateTime.parse(v as String)];
    m.counterBy = j['counterBy'] as String?;
    m.counter = [for (final v in (j['counter'] as List? ?? const [])) DateTime.parse(v as String)];
    m.counterUsed = j['counterUsed'] == true;
    m.firstAgreedAt = d(j['firstAgreedAt']);
    m.agreedAt = d(j['agreedAt']);
    m.autoScheduled = j['autoScheduled'] == true;
    m.roomCode = (j['roomCode'] as String?) ?? '';
    m.roomCodeAt = d(j['roomCodeAt']);
    m.rematchRequestedBy = j['rematchRequestedBy'] as String?;
    m.rematchCount = (j['rematchCount'] as num?)?.toInt() ?? 0;
    m.votes = Map<String, String>.from((j['votes'] as Map?) ?? const {});
    m.evidence = {...((j['evidence'] as List?) ?? const []).cast<String>()};
    m.evidenceUrls = Map<String, String>.from((j['evidenceUrls'] as Map?) ?? const {});
    m.reports = {...((j['reports'] as List?) ?? const []).cast<String>()};
    m.reportDetails = Map<String, String>.from((j['reportDetails'] as Map?) ?? const {});
    m.reportEvidenceUrls = Map<String, String>.from((j['reportEvidenceUrls'] as Map?) ?? const {});
    m.dispute = j['dispute'] == true;
    m.winnerId = j['winnerId'] as String?;
    m.resultNote = (j['resultNote'] as String?) ?? '';
    return m;
  }
}

/// Tek bir eFootball turnuvasının tüm durumu ve kuralları (saf Dart; birim test edilebilir).
class EfTournament {
  EfTournament({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.prizeSummary,
    required this.isFree,
    required this.entryFeeLabel,
    required this.capacity,
    this.prizePlaces = 3,
    this.prize1 = '2.000 ₺',
    this.prize2 = '1.000 ₺',
    this.prize3 = '500 ₺',
  });

  final String id;
  String title;
  String subtitle;
  String prizeSummary;
  bool isFree;
  String entryFeeLabel;
  int capacity;
  int prizePlaces;
  String prize1;
  String prize2;
  String prize3;

  static String formatPrizes({
    required int places,
    required String p1,
    required String p2,
    required String p3,
  }) {
    final items = <String>[
      if (p1.trim().isNotEmpty) '🥇 ${p1.trim()}',
      if (places >= 2 && p2.trim().isNotEmpty) '🥈 ${p2.trim()}',
      if (places >= 3 && p3.trim().isNotEmpty) '🥉 ${p3.trim()}',
    ];
    return items.isEmpty ? 'Ödül açıklanacak' : items.join('   ');
  }

  List<EfPlayer> players = [];
  bool started = false;
  String startDayIso = '';
  List<List<EfMatch>> rounds = [];

  factory EfTournament.initial() => EfTournament(
        id: 'efootball-mobile-1',
        title: 'eFootball Mobile Turnuvası',
        subtitle: '1v1 • Eleme Usulü • Kupa Senin',
        prizeSummary: '🥇 2.000 ₺   🥈 1.000 ₺   🥉 500 ₺',
        isFree: true,
        entryFeeLabel: 'Ücretsiz',
        capacity: 64,
      );

  String get categoryBadge => isFree ? 'Ücretsiz' : 'Ücretli • $entryFeeLabel';
  bool get isFull => players.length >= capacity;
  EfPlayer? player(String? uid) => players.where((p) => p.userId == uid).firstOrNull;
  bool isRegistered(String uid) => players.any((p) => p.userId == uid);
  bool get finished => started && rounds.isNotEmpty && rounds.last.first.decided;
  String? get championId => finished ? rounds.last.first.winnerId : null;

  Iterable<EfMatch> get allMatches sync* {
    for (final r in rounds) {
      yield* r;
    }
  }

  EfMatch? matchById(String id) => allMatches.where((m) => m.id == id).firstOrNull;

  // ---------------------------------------------------------------- Başvuru
  String? register({required String userId, required String name, required String gamerTag, DateTime? now}) {
    final tag = gamerTag.trim();
    if (started) return 'Başvurular kapandı; eşleşmeler başladı.';
    if (isRegistered(userId)) return 'Bu turnuvaya zaten başvurdun.';
    if (tag.length < 3) return 'eFootball kullanıcı adın en az 3 karakter olmalıdır.';
    if (players.any((p) => p.gamerTag.toLowerCase() == tag.toLowerCase())) {
      return 'Bu eFootball kullanıcı adı başka bir oyuncuya ait.';
    }
    if (isFull) return 'Kontenjan doldu.';
    players.add(EfPlayer(userId: userId, name: name.trim().isEmpty ? 'Öğrenci' : name.trim(), gamerTag: tag));
    if (isFull) startBracket(now: now);
    return null;
  }

  String? unregister(String userId) {
    if (started) return 'Eşleşmeler başladığı için başvuru geri çekilemez.';
    players.removeWhere((p) => p.userId == userId);
    return null;
  }

  // ---------------------------------------------------------------- Eleme ağacı
  String? startBracket({DateTime? now, math.Random? random}) {
    if (started) return 'Eşleşmeler zaten başladı.';
    if (players.length < 2) return 'Eşleşme için en az 2 oyuncu gerekir.';
    final rnd = random ?? math.Random();
    final shuffled = [...players]..shuffle(rnd);
    var size = 2;
    while (size < shuffled.length) {
      size *= 2;
    }
    // Önce ev sahibi (çift) slotlar, sonra misafir slotlar dolar: bay-bay eşleşmesi en aza iner.
    final order = [for (var i = 0; i < size; i += 2) i, for (var i = 1; i < size; i += 2) i];
    final slots = List<String?>.filled(size, kEfBye);
    for (var k = 0; k < shuffled.length; k++) {
      slots[order[k]] = shuffled[k].userId;
    }
    final n = DateTime.fromMillisecondsSinceEpoch((now ?? DateTime.now()).millisecondsSinceEpoch);
    final base = DateTime(n.year, n.month, n.day).add(const Duration(days: 1));
    startDayIso = base.toIso8601String();
    rounds = [];
    var count = size ~/ 2;
    var r = 0;
    while (count >= 1) {
      rounds.add([
        for (var i = 0; i < count; i++)
          EfMatch(
            id: 'm$r-$i',
            round: r,
            index: i,
            homeId: r == 0 ? slots[i * 2] : null,
            awayId: r == 0 ? slots[i * 2 + 1] : null,
          ),
      ]);
      count ~/= 2;
      r++;
    }
    started = true;
    settle();
    return null;
  }

  String roundName(int r) {
    if (rounds.isEmpty) return '';
    final remaining = rounds.first.length * 2 >> r;
    return switch (remaining) {
      2 => 'FİNAL',
      4 => 'YARI FİNAL',
      8 => 'ÇEYREK FİNAL',
      _ => 'SON $remaining',
    };
  }

  DateTime matchDay(int round) =>
      DateTime.parse(startDayIso).add(Duration(days: round * 2));
  List<DateTime> slotsFor(int round) => [
        for (var i = 0; i < kEfSlotCount; i++) matchDay(round).add(Duration(hours: 20, minutes: 30 * i)),
      ];
  DateTime deadlineFor(int round) => matchDay(round).add(const Duration(hours: 22));
  DateTime fallbackFor(int round) => matchDay(round).add(const Duration(hours: 23, minutes: 30));

  bool _validSlot(DateTime t, int round) => slotsFor(round).any((s) => s.isAtSameMomentAs(t));

  /// Bay / iki taraflı eleme durumlarını çözer ve kazananları üst tura taşır.
  void settle() {
    var changed = true;
    while (changed) {
      changed = false;
      for (final round in rounds) {
        for (final m in round) {
          if (m.winnerId == null && m.homeId != null && m.awayId != null) {
            final h = m.homeId!, a = m.awayId!;
            if (h == kEfBye && a == kEfBye) {
              m.winnerId = kEfBye;
              changed = true;
            } else if (h == kEfBye) {
              m.winnerId = a;
              m.resultNote = 'Rakipsiz tur (bay)';
              changed = true;
            } else if (a == kEfBye) {
              m.winnerId = h;
              m.resultNote = 'Rakipsiz tur (bay)';
              changed = true;
            }
          }
          if (m.winnerId != null && m.round < rounds.length - 1) {
            final next = rounds[m.round + 1][m.index ~/ 2];
            final home = m.index.isEven;
            if ((home ? next.homeId : next.awayId) != m.winnerId) {
              if (home) {
                next.homeId = m.winnerId;
              } else {
                next.awayId = m.winnerId;
              }
              changed = true;
            }
          }
        }
      }
    }
  }

  // ---------------------------------------------------------------- Oyuncu sorguları
  EfMatch? currentMatchOf(String uid) {
    for (final m in allMatches) {
      if (m.involves(uid) && !m.decided) return m;
    }
    return null;
  }

  EfMatch? lastMatchOf(String uid) {
    EfMatch? last;
    for (final m in allMatches) {
      if (m.involves(uid) && m.isPlayable) last = m;
    }
    return last;
  }

  bool isEliminated(String uid) {
    if (!started || !isRegistered(uid)) return false;
    if (championId == uid) return false;
    return currentMatchOf(uid) == null;
  }

  // ---------------------------------------------------------------- Saat anlaşması
  EfMatch? _mine(String matchId, String uid) {
    final m = matchById(matchId);
    if (m == null || !m.isPlayable || !m.involves(uid)) return null;
    return m;
  }

  String? _checkTimes(EfMatch m, List<DateTime> times, {required int min, required int max}) {
    final unique = {for (final t in times) t.millisecondsSinceEpoch};
    if (unique.length != times.length) return 'Aynı saati birden fazla seçemezsin.';
    if (times.length < min || times.length > max) {
      return min == max ? 'Tam olarak $min farklı saat seçmelisin.' : 'En az $min, en fazla $max saat seçebilirsin.';
    }
    if (times.any((t) => !_validSlot(t, m.round))) return 'Saatler 20:00 – 23:30 aralığında olmalıdır.';
    return null;
  }

  String? proposeTimes(String matchId, String uid, List<DateTime> times, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    tick(now ?? DateTime.now());
    if (m.decided) return 'Maç sonuçlandı.';
    if (m.agreedAt != null) return 'Maç saati zaten belirlendi.';
    if (m.proposerId != null) return 'Bu maç için zaten saat önerildi.';
    final err = _checkTimes(m, times, min: 3, max: 3);
    if (err != null) return err;
    m.proposerId = uid;
    m.proposed = [...times]..sort();
    return null;
  }

  String? counterPropose(String matchId, String uid, List<DateTime> times, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    tick(now ?? DateTime.now());
    if (m.agreedAt != null) return 'Maç saati zaten belirlendi.';
    if (m.proposerId == null || m.proposerId == uid) return 'Karşı teklif için rakibin önerisi gerekir.';
    if (m.counterUsed) return 'Karşı teklif hakkını kullandın.';
    final err = _checkTimes(m, times, min: 1, max: 3);
    if (err != null) return err;
    m.counterUsed = true;
    m.counterBy = uid;
    m.counter = [...times]..sort();
    return null;
  }

  String? acceptTime(String matchId, String uid, DateTime time, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    tick(now ?? DateTime.now());
    if (m.agreedAt != null) return 'Maç saati zaten belirlendi.';
    if (m.proposerId == null) return 'Henüz saat önerilmedi.';
    final options = m.counter.isNotEmpty ? m.counter : m.proposed;
    final allowedUser = m.counter.isNotEmpty ? m.proposerId : m.opponentOf(m.proposerId!);
    if (uid != allowedUser) return 'Bu teklife yanıt verme sırası sende değil.';
    if (!options.any((t) => t.isAtSameMomentAs(time))) return 'Seçtiğin saat tekliflerde yok.';
    m.agreedAt = time;
    m.autoScheduled = false;
    return null;
  }

  // ---------------------------------------------------------------- Oda & hükmen
  String? setRoomCode(String matchId, String uid, String code, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    final t = now ?? DateTime.now();
    tick(t);
    if (m.decided) return 'Maç sonuçlandı.';
    if (m.homeId != uid) return 'Oda kodunu yalnızca Ev Sahibi girebilir.';
    if (m.agreedAt == null) return 'Önce maç saati belirlenmelidir.';
    if (t.isBefore(m.agreedAt!)) return 'Oda kodu maç saatinde girilebilir.';
    final clean = code.trim();
    if (!RegExp(r'^\d{8}$').hasMatch(clean)) {
      return 'eFootball oda numarası tam 8 haneli sayı olmalıdır (örn. 12345678).';
    }
    m.roomCode = clean;
    m.roomCodeAt = t;
    return null;
  }

  String? claimForfeit(String matchId, String uid, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    final t = now ?? DateTime.now();
    if (m.decided) return 'Maç sonuçlandı.';
    if (m.awayId != uid) return 'Hükmen galibiyet yalnızca Misafir tarafından istenebilir.';
    if (m.agreedAt == null) return 'Maç saati henüz belirlenmedi.';
    if (m.roomCode.isNotEmpty) return 'Ev sahibi oda kodunu girdi.';
    if (t.isBefore(m.agreedAt!.add(const Duration(minutes: kEfForfeitMin)))) {
      return 'Ev sahibine oda kurması için $kEfForfeitMin dakika tanınır.';
    }
    m.winnerId = uid;
    m.resultNote = 'Ev sahibi odayı kurmadı (hükmen galibiyet)';
    settle();
    return null;
  }

  // ---------------------------------------------------------------- Tekrar Maç (Karşılıklı İnisiyatif)
  String? requestRematch(String matchId, String uid, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    final t = now ?? DateTime.now();
    tick(t);
    if (m.decided) return 'Maç sonuçlandı.';
    if (m.dispute || m.votes.isNotEmpty) return 'Oylama veya itiraz başladıktan sonra tekrar maç istenemez.';
    if (m.agreedAt == null || m.roomCode.isEmpty) return 'Tekrar maç yalnızca oda kurulduktan sonra istenebilir.';
    if (m.rematchCount >= 1) return 'Her maçta en fazla 1 kez tekrar maç yapılabilir.';
    if (m.rematchRequestedBy != null) return 'Zaten bekleyen bir tekrar maç isteği var.';
    m.rematchRequestedBy = uid;
    return null;
  }

  String? respondRematch(String matchId, String uid, bool accept, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    final t = now ?? DateTime.now();
    if (m.decided) return 'Maç sonuçlandı.';
    if (m.rematchRequestedBy == null || m.rematchRequestedBy == uid) {
      return 'Yanıtlanacak bir tekrar maç isteği yok.';
    }
    m.rematchRequestedBy = null;
    if (accept) {
      m.firstAgreedAt ??= m.agreedAt;
      m.rematchCount += 1;
      m.roomCode = '';
      m.roomCodeAt = null;
      m.votes.clear();
      m.dispute = false;
      m.agreedAt = t;
      m.resultNote = 'Karşılıklı onayla tekrar maç başlatıldı (+10 dk oylama uzatması)';
    }
    return null;
  }

  // ---------------------------------------------------------------- Oylama
  DateTime? voteOpenAt(EfMatch m) => m.agreedAt?.add(Duration(minutes: kEfVoteOpenMin + m.rematchCount * 10));
  DateTime? voteCloseAt(EfMatch m) => m.agreedAt?.add(Duration(minutes: kEfVoteCloseMin + m.rematchCount * 10));

  String? vote(String matchId, String uid, String claimedWinnerId, {DateTime? now}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    final t = now ?? DateTime.now();
    tick(t);
    if (m.decided) return 'Maç sonuçlandı.';
    if (m.agreedAt == null) return 'Maç saati henüz belirlenmedi.';
    if (!m.involves(claimedWinnerId)) return 'Geçersiz seçim.';
    if (t.isBefore(voteOpenAt(m)!)) return 'Oylama paneli ${efTimeLabel(voteOpenAt(m)!)} saatinde açılır.';
    if (!t.isBefore(voteCloseAt(m)!)) return 'Oylama paneli kapandı.';
    if (m.dispute) return 'Sonuç itirazda; yönetici kararı bekleniyor.';
    if (m.votes.containsKey(uid)) return 'Seçimini zaten gönderdin.';
    m.votes[uid] = claimedWinnerId;
    if (m.votes.length == 2) {
      final values = m.votes.values.toSet();
      if (values.length == 1) {
        m.winnerId = values.first;
        m.resultNote = 'Her iki oyuncu aynı sonucu bildirdi';
        settle();
      } else {
        m.dispute = true;
        m.resultNote = 'Seçimler çelişiyor; ekran görüntüsü bekleniyor';
      }
    }
    return null;
  }

  String? uploadEvidence(String matchId, String uid, {String? screenshotUrl}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    if (!m.dispute) return 'Yalnızca itiraz durumunda ekran görüntüsü istenir.';
    m.evidence.add(uid);
    if (screenshotUrl != null && screenshotUrl.trim().isNotEmpty) {
      m.evidenceUrls[uid] = screenshotUrl.trim();
    }
    return null;
  }

  String? report(String matchId, String uid, {String reason = '', String note = '', String? screenshotUrl}) {
    final m = _mine(matchId, uid);
    if (m == null) return 'Bu maça erişimin yok.';
    if (!m.reports.add(uid)) return 'Bu maç için zaten şikayet ettin.';
    final summary = [if (reason.trim().isNotEmpty) reason.trim(), if (note.trim().isNotEmpty) note.trim()].join(' — ');
    if (summary.isNotEmpty) m.reportDetails[uid] = summary;
    if (screenshotUrl != null && screenshotUrl.trim().isNotEmpty) {
      m.reportEvidenceUrls[uid] = screenshotUrl.trim();
    }
    return null;
  }

  String? dismissReport(String matchId, String reporterId) {
    final m = matchById(matchId);
    if (m == null) return 'Maç bulunamadı.';
    m.reports.remove(reporterId);
    m.reportDetails.remove(reporterId);
    m.reportEvidenceUrls.remove(reporterId);
    return null;
  }

  String? removePlayer(String userId) {
    if (started) return 'Eşleşmeler başladığı için oyuncu çıkarılamaz.';
    players.removeWhere((p) => p.userId == userId);
    return null;
  }

  void updateSettings({
    String? title,
    String? subtitle,
    bool? isFree,
    String? entryFeeLabel,
    int? capacity,
    int? prizePlaces,
    String? prize1,
    String? prize2,
    String? prize3,
  }) {
    if (title != null && title.trim().isNotEmpty) this.title = title.trim();
    if (subtitle != null && subtitle.trim().isNotEmpty) this.subtitle = subtitle.trim();
    if (isFree != null) this.isFree = isFree;
    if (entryFeeLabel != null) {
      this.entryFeeLabel = this.isFree ? 'Ücretsiz' : (entryFeeLabel.trim().isEmpty ? '50 ₺' : entryFeeLabel.trim());
    } else if (this.isFree) {
      this.entryFeeLabel = 'Ücretsiz';
    }
    if (capacity != null && capacity >= 4) this.capacity = capacity;
    if (prizePlaces != null) this.prizePlaces = prizePlaces.clamp(1, 3);
    if (prize1 != null) this.prize1 = prize1.trim();
    if (prize2 != null) this.prize2 = prize2.trim();
    if (prize3 != null) this.prize3 = prize3.trim();
    prizeSummary = EfTournament.formatPrizes(
      places: this.prizePlaces,
      p1: this.prize1,
      p2: this.prize2,
      p3: this.prize3,
    );
  }

  /// Yönetici kararı: [winnerId] bir oyuncu id'si ya da [kEfBye] (iki oyuncu da elenir).
  String? staffResolve(String matchId, String winnerId) {
    final m = matchById(matchId);
    if (m == null) return 'Maç bulunamadı.';
    if (winnerId != kEfBye && !m.involves(winnerId)) return 'Geçersiz oyuncu.';
    m.winnerId = winnerId;
    m.dispute = false;
    m.resultNote = winnerId == kEfBye ? 'Yönetici kararı: iki oyuncu da elendi' : 'Yönetici kararıyla sonuçlandı';
    settle();
    return null;
  }

  /// Oyuncu kendi isteğiyle maçtan çekilir; rakibi hükmen galip sayılarak üst tura çıkar.
  String? withdrawFromMatch(String matchId, String uid) {
    final m = matchById(matchId);
    if (m == null) return 'Maç bulunamadı.';
    if (m.decided) return 'Bu maç zaten sonuçlandı.';
    if (!m.involves(uid)) return 'Bu maçta yer almıyorsun.';
    final oppId = m.opponentOf(uid);
    if (oppId == null || oppId == kEfBye) return 'Rakip bulunamadı.';
    m.winnerId = oppId;
    m.dispute = false;
    m.resultNote = '${player(uid)?.name ?? 'Oyuncu'} maçtan çekildi; rakip hükmen kazandı';
    settle();
    return null;
  }

  // ---------------------------------------------------------------- Zaman akışı
  /// Süresi dolan saat anlaşmalarını 23:30'a atar, kapanan oylamaları sonuçlandırır.
  bool tick(DateTime now) {
    var changed = false;
    for (final m in allMatches) {
      if (m.decided || !m.isPlayable) continue;
      if (m.agreedAt == null && !now.isBefore(deadlineFor(m.round))) {
        m.agreedAt = fallbackFor(m.round);
        m.autoScheduled = true;
        changed = true;
      }
      if (m.agreedAt != null && !m.dispute && !now.isBefore(voteCloseAt(m)!)) {
        if (m.votes.length == 1) {
          m.winnerId = m.votes.values.first;
          m.resultNote = 'Süre doldu; tek taraflı seçim kabul edildi';
        } else {
          m.winnerId = kEfBye;
          m.resultNote = 'Hiçbir oyuncu sonuç bildirmedi; iki oyuncu da elendi';
        }
        changed = true;
      }
    }
    if (changed) settle();
    return changed;
  }

  // ---------------------------------------------------------------- Test yardımcıları
  void debugFill() {
    var i = 1;
    while (!isFull) {
      final id = 'test-bot-$i';
      if (!isRegistered(id)) {
        players.add(EfPlayer(userId: id, name: 'Test Oyuncu $i', gamerTag: 'TestPlayer$i'));
      }
      i++;
    }
    startBracket();
  }

  void debugSetAgreed(String matchId, DateTime t) {
    final m = matchById(matchId);
    if (m == null) return;
    m.agreedAt = t;
    m.proposerId ??= m.homeId;
  }

  void debugQuickMatch({required String userId, required String name, required bool asHome}) {
    final cleanName = name.trim().isEmpty ? 'Sen' : name.trim();
    players = [
      EfPlayer(
        userId: asHome ? userId : 'test-opponent-1',
        name: asHome ? cleanName : 'Rakip Ahmet',
        gamerTag: asHome ? 'BenimAdim_44' : 'AhmetEF_44',
      ),
      EfPlayer(
        userId: asHome ? 'test-opponent-1' : userId,
        name: asHome ? 'Rakip Ahmet' : cleanName,
        gamerTag: asHome ? 'AhmetEF_44' : 'BenimAdim_44',
      ),
      EfPlayer(userId: 'test-bot-3', name: 'Test Oyuncu 3', gamerTag: 'BotEF_03'),
      EfPlayer(userId: 'test-bot-4', name: 'Test Oyuncu 4', gamerTag: 'BotEF_04'),
    ];
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day).add(const Duration(days: 1));
    startDayIso = day.toIso8601String();
    rounds = [
      [
        EfMatch(id: 'm0-0', round: 0, index: 0, homeId: players[0].userId, awayId: players[1].userId),
        EfMatch(id: 'm0-1', round: 0, index: 1, homeId: players[2].userId, awayId: players[3].userId),
      ],
      [
        EfMatch(id: 'm1-0', round: 1, index: 0),
      ],
    ];
    started = true;
  }

  // ---------------------------------------------------------------- JSON
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'prizeSummary': prizeSummary,
        'isFree': isFree,
        'entryFeeLabel': entryFeeLabel,
        'capacity': capacity,
        'prizePlaces': prizePlaces,
        'prize1': prize1,
        'prize2': prize2,
        'prize3': prize3,
        'players': [for (final p in players) p.toJson()],
        'started': started,
        'startDayIso': startDayIso,
        'rounds': [
          for (final r in rounds) [for (final m in r) m.toJson()],
        ],
      };

  factory EfTournament.fromJson(Map<String, dynamic> j) {
    final base = EfTournament.initial();
    final rawPrize = (j['prizeSummary'] as String?) ?? base.prizeSummary;
    final cleanPrize = rawPrize
        .replaceAll('1. ', '🥇 ')
        .replaceAll('2. ', '🥈 ')
        .replaceAll('3. ', '🥉 ')
        .replaceAll('  •  ', '   ');
    final t = EfTournament(
      id: (j['id'] as String?) ?? base.id,
      title: (j['title'] as String?) ?? base.title,
      subtitle: (j['subtitle'] as String?) ?? base.subtitle,
      prizeSummary: cleanPrize,
      isFree: (j['isFree'] as bool?) ?? base.isFree,
      entryFeeLabel: (j['entryFeeLabel'] as String?) ?? base.entryFeeLabel,
      capacity: (j['capacity'] as num?)?.toInt() ?? base.capacity,
      prizePlaces: (j['prizePlaces'] as num?)?.toInt() ?? base.prizePlaces,
      prize1: (j['prize1'] as String?) ?? base.prize1,
      prize2: (j['prize2'] as String?) ?? base.prize2,
      prize3: (j['prize3'] as String?) ?? base.prize3,
    );
    t.players = [
      for (final p in (j['players'] as List? ?? const [])) EfPlayer.fromJson(p as Map<String, dynamic>),
    ];
    t.started = j['started'] == true;
    t.startDayIso = (j['startDayIso'] as String?) ?? '';
    t.rounds = [
      for (final r in (j['rounds'] as List? ?? const []))
        [for (final m in (r as List)) EfMatch.fromJson(m as Map<String, dynamic>)],
    ];
    return t;
  }

  EfTournament clone() => EfTournament.fromJson(jsonDecode(jsonEncode(toJson())) as Map<String, dynamic>);
}

/// Durumu hem yerel SharedPreferences'ta hem de canlı Supabase (`efootball_tournaments` + Realtime)
/// üzerinde senkronize tutar.
class EfootballNotifier extends Notifier<EfTournament> {
  RealtimeChannel? _channel;

  bool get _useSupabase =>
      AppConfig.isConfigured &&
      !WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  @override
  EfTournament build() {
    ref.onDispose(() {
      _channel?.unsubscribe();
      _channel = null;
    });
    final initial = EfTournament.initial();
    _load(initial.id);
    return initial;
  }

  Future<void> _load(String tournamentId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kEfKey);
      if (raw != null && raw.isNotEmpty) {
        final t = EfTournament.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        t.tick(DateTime.now());
        state = t;
      }
    } catch (e) {
      debugPrint('eFootball yerel durumu okunamadı: $e');
    }

    if (!_useSupabase) return;
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser != null) {
        final row = await client
            .from('efootball_tournaments')
            .select('state')
            .eq('id', tournamentId)
            .maybeSingle();
        if (row != null && row['state'] is Map) {
          final remote = EfTournament.fromJson(
            Map<String, dynamic>.from(row['state'] as Map),
          );
          remote.tick(DateTime.now());
          state = remote;
          await _saveLocal(remote);
        }
      }
      _subscribeRealtime(tournamentId);
    } catch (e) {
      debugPrint('eFootball Supabase yükleme hatası: $e');
    }
  }

  void _subscribeRealtime(String tournamentId) {
    if (_channel != null || !_useSupabase) return;
    final client = Supabase.instance.client;
    _channel = client
        .channel('ef_tournament_$tournamentId')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'efootball_tournaments',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: tournamentId,
          ),
          callback: (payload) {
            final rawState = payload.newRecord['state'];
            if (rawState is! Map) return;
            try {
              final remote = EfTournament.fromJson(
                Map<String, dynamic>.from(rawState),
              );
              remote.tick(DateTime.now());
              state = remote;
              _saveLocal(remote);
            } catch (e) {
              debugPrint('eFootball Realtime ayrıştırma hatası: $e');
            }
          },
        )
        .subscribe();
  }

  Future<void> _saveLocal(EfTournament t) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kEfKey, jsonEncode(t.toJson()));
    } catch (_) {}
  }

  Future<void> _persist(EfTournament t) async {
    await _saveLocal(t);
    if (!_useSupabase) return;
    try {
      final client = Supabase.instance.client;
      final uid = client.auth.currentUser?.id;
      if (uid == null) return;
      await client.from('efootball_tournaments').upsert({
        'id': t.id,
        'state': t.toJson(),
        'updated_by': uid,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
    } catch (e) {
      debugPrint('eFootball Supabase kaydetme hatası: $e');
    }
  }

  String? _apply(String? Function(EfTournament t) action) {
    final t = state.clone();
    final err = action(t);
    if (err == null) {
      state = t;
      _persist(t);
    }
    return err;
  }

  void tick() {
    final t = state.clone();
    if (t.tick(DateTime.now())) {
      state = t;
      _persist(t);
    }
  }

  Future<void> _notifyCompetition(
    List<String> userIds,
    String title,
    String body, {
    Map<String, dynamic>? data,
    bool includeSelf = false,
  }) async {
    if (!_useSupabase || userIds.isEmpty) return;
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) return;
      await client.rpc('notify_competition_event', params: {
        'p_user_ids': userIds,
        'p_title': title,
        'p_body': body,
        'p_data': data ?? <String, dynamic>{},
        'p_include_self': includeSelf,
      });
    } catch (e) {
      debugPrint('eFootball bildirim hatası: $e');
    }
  }

  Future<void> _notifyAdmins(
    String type,
    String title,
    String body, {
    Map<String, dynamic>? data,
  }) async {
    if (!_useSupabase) return;
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) return;
      await client.rpc('notify_admins_event', params: {
        'p_type': type,
        'p_title': title,
        'p_body': body,
        'p_data': data ?? <String, dynamic>{},
      });
    } catch (e) {
      debugPrint('eFootball admin bildirim hatası: $e');
    }
  }

  Future<void> announceTournament() async {
    if (!_useSupabase) return;
    try {
      final client = Supabase.instance.client;
      if (client.auth.currentUser == null) return;
      final t = state;
      await client.rpc('notify_tournament_announced', params: {
        'p_title': 'Yeni Turnuva Açıldı: ${t.title}',
        'p_body': '${t.prizeSummary} • ${t.entryFeeLabel} • Kontenjan: ${t.capacity} kişi',
        'p_data': {'tournament_id': t.id},
      });
    } catch (e) {
      debugPrint('eFootball turnuva duyuru hatası: $e');
    }
  }

  String? _opponentOf(EfTournament t, String matchId, String uid) {
    final m = t.matchById(matchId);
    if (m == null) return null;
    if (m.homeId == uid) return m.awayId;
    if (m.awayId == uid) return m.homeId;
    return null;
  }

  String? register({required String userId, required String name, required String gamerTag}) {
    final wasStarted = state.started;
    final err = _apply((t) => t.register(userId: userId, name: name, gamerTag: gamerTag));
    if (err == null && !wasStarted && state.started) {
      unawaited(_notifyCompetition(
        [for (final p in state.players) p.userId],
        'Eşleşmeler Belli Oldu!',
        'Turnuva kontenjanı doldu. İlk tur rakibini hemen görebilirsin.',
        includeSelf: true,
      ));
      unawaited(_notifyAdmins(
        'competition',
        'Turnuva Kontenjanı Doldu',
        '${state.title} (${state.capacity} kişi) doldu ve eşleşmeler başladı.',
        data: {'tournament_id': state.id},
      ));
    }
    return err;
  }

  String? unregister(String userId) => _apply((t) => t.unregister(userId));

  String? startBracket() {
    final wasStarted = state.started;
    final err = _apply((t) => t.startBracket());
    if (err == null && !wasStarted && state.started) {
      unawaited(_notifyCompetition(
        [for (final p in state.players) p.userId],
        'Eşleşmeler Başladı!',
        'Fikstür oluşturuldu. Rakibini ve maç saatini hemen gör.',
        includeSelf: true,
      ));
    }
    return err;
  }

  String? proposeTimes(String matchId, String uid, List<DateTime> times) {
    final err = _apply((t) => t.proposeTimes(matchId, uid, times));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          'Maç Saati Önerisi',
          'Rakibin maç için 3 farklı saat önerdi. Birini seç veya karşı teklif ver.',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? counterPropose(String matchId, String uid, List<DateTime> times) {
    final err = _apply((t) => t.counterPropose(matchId, uid, times));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          'Karşı Saat Teklifi',
          'Rakibin farklı saatler önerdi. Maç saatini seçmeyi unutma.',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? acceptTime(String matchId, String uid, DateTime time) {
    final err = _apply((t) => t.acceptTime(matchId, uid, time));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          'Maç Saati Kesinleşti!',
          'Ortak maç saati onaylandı: ${efTimeLabel(time)}',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? setRoomCode(String matchId, String uid, String code) {
    final err = _apply((t) => t.setRoomCode(matchId, uid, code));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          'Oda Kodu Hazır: ${code.trim()}',
          'Ev sahibi oda kodunu girdi. Hemen maça katılabilirsin!',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? claimForfeit(String matchId, String uid) {
    final err = _apply((t) => t.claimForfeit(matchId, uid));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          'Hükmen Maç Kararı',
          'Oda süresinde kurulmadığı için maç hükmen sonuçlandı.',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? requestRematch(String matchId, String uid) {
    final err = _apply((t) => t.requestRematch(matchId, uid));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          'Tekrar Maç İsteği',
          'Rakibin bağlantı kopması nedeniyle tekrar maç oynamak istiyor.',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? respondRematch(String matchId, String uid, bool accept) {
    final err = _apply((t) => t.respondRematch(matchId, uid, accept));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          accept ? 'Tekrar Maç Onaylandı' : 'Tekrar Maç Reddedildi',
          accept
              ? 'Yeni oda kodu girilip maç tekrar oynanacak.'
              : 'Rakibin tekrar maç isteğini reddetti.',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? vote(String matchId, String uid, String winnerId) {
    final before = state.matchById(matchId);
    final wasDisputed = before?.dispute ?? false;
    final err = _apply((t) => t.vote(matchId, uid, winnerId));
    if (err == null) {
      final after = state.matchById(matchId);
      if (after != null && !wasDisputed && after.dispute) {
        unawaited(_notifyAdmins(
          'admin_report',
          'eFootball Zıt Sonuç İtirazı',
          'Maç #${after.index + 1} için iki oyuncu farklı sonuç işaretledi. İnceleme gerekiyor.',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }

  String? uploadEvidence(String matchId, String uid, {String? screenshotUrl}) =>
      _apply((t) => t.uploadEvidence(matchId, uid, screenshotUrl: screenshotUrl));

  String? report(String matchId, String uid, {String reason = '', String note = '', String? screenshotUrl}) {
    final err = _apply((t) => t.report(matchId, uid, reason: reason, note: note, screenshotUrl: screenshotUrl));
    if (err == null) {
      final m = state.matchById(matchId);
      final summary = reason.trim().isNotEmpty ? reason.trim() : 'Maç içi kural ihlali bildirimi';
      unawaited(_notifyAdmins(
        'admin_report',
        'eFootball Maç Şikayeti',
        'Maç #${(m?.index ?? 0) + 1}: $summary',
        data: {'match_id': matchId},
      ));
    }
    return err;
  }

  String? staffResolve(String matchId, String winnerId) {
    final m = state.matchById(matchId);
    final err = _apply((t) => t.staffResolve(matchId, winnerId));
    if (err == null && m != null) {
      final targets = [
        if (m.homeId != null && m.homeId != kEfBye) m.homeId!,
        if (m.awayId != null && m.awayId != kEfBye) m.awayId!,
      ];
      unawaited(_notifyCompetition(
        targets,
        'Yönetici Maç Kararı',
        'Maç sonucu yönetici tarafından onaylandı.',
        data: {'match_id': matchId},
        includeSelf: true,
      ));
    }
    return err;
  }

  String? withdrawFromMatch(String matchId, String uid) {
    final err = _apply((t) => t.withdrawFromMatch(matchId, uid));
    if (err == null) {
      final opp = _opponentOf(state, matchId, uid);
      if (opp != null) {
        unawaited(_notifyCompetition(
          [opp],
          'Rakip Maçtan Çekildi!',
          'Rakibin maçtan çekildiği için hükmen üst tura çıktın.',
          data: {'match_id': matchId},
        ));
      }
    }
    return err;
  }
  String? dismissReport(String matchId, String reporterId) =>
      _apply((t) => t.dismissReport(matchId, reporterId));
  String? removePlayer(String userId) => _apply((t) => t.removePlayer(userId));
  void updateSettings({
    String? title,
    String? subtitle,
    bool? isFree,
    String? entryFeeLabel,
    int? capacity,
    int? prizePlaces,
    String? prize1,
    String? prize2,
    String? prize3,
  }) =>
      _apply((t) {
        t.updateSettings(
          title: title,
          subtitle: subtitle,
          isFree: isFree,
          entryFeeLabel: entryFeeLabel,
          capacity: capacity,
          prizePlaces: prizePlaces,
          prize1: prize1,
          prize2: prize2,
          prize3: prize3,
        );
        return null;
      });
  void resetTournament() {
    state = EfTournament.initial();
    _persist(state);
  }

  void debugFill() => _apply((t) {
        t.debugFill();
        return null;
      });
  void debugSetAgreed(String matchId, DateTime when) => _apply((t) {
        t.debugSetAgreed(matchId, when);
        return null;
      });
  void debugQuickMatch({required String userId, required String name, required bool asHome}) => _apply((t) {
        t.debugQuickMatch(userId: userId, name: name, asHome: asHome);
        return null;
      });
  void debugReset() {
    state = EfTournament.initial();
    _persist(state);
  }
}

final efootballProvider = NotifierProvider<EfootballNotifier, EfTournament>(EfootballNotifier.new);
