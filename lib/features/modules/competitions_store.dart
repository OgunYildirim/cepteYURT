import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/core.dart';

const _kCompConfigKey = 'competition_config_v2';
const _kCompEntriesKey = 'competition_entries_v2';

enum PaymentMethod { iban, cash }

enum EntryStatus { pending, approved, rejected }

class CompetitionEvent {
  const CompetitionEvent({
    required this.id,
    required this.codePrefix,
    required this.title,
    required this.subtitle,
    required this.isFree,
    required this.requiresGamerTag,
    required this.gamerTagLabel,
    required this.gamerTagHint,
    required this.dateLabel,
    required this.timeLabel,
    required this.formatLabel,
    required this.entryFeeLabel,
    required this.prizeSummary,
    required this.maxParticipants,
    required this.iban,
    required this.ibanHolder,
    required this.roomCode,
    required this.roomCodeVisible,
    required this.rules,
  });

  final String id;
  final String codePrefix;
  final String title;
  final String subtitle;
  final bool isFree;
  final bool requiresGamerTag;
  final String gamerTagLabel;
  final String gamerTagHint;
  final String dateLabel;
  final String timeLabel;
  final String formatLabel;
  final String entryFeeLabel;
  final String prizeSummary;
  final int maxParticipants;
  final String iban;
  final String ibanHolder;
  final String roomCode;
  final bool roomCodeVisible;
  final List<String> rules;

  String get categoryBadge => isFree ? 'Ücretsiz • Ödüllü' : 'Ücretli • Ödüllü';

  CompetitionEvent copyWith({
    String? id,
    String? codePrefix,
    String? title,
    String? subtitle,
    bool? isFree,
    bool? requiresGamerTag,
    String? gamerTagLabel,
    String? gamerTagHint,
    String? dateLabel,
    String? timeLabel,
    String? formatLabel,
    String? entryFeeLabel,
    String? prizeSummary,
    int? maxParticipants,
    String? iban,
    String? ibanHolder,
    String? roomCode,
    bool? roomCodeVisible,
    List<String>? rules,
  }) =>
      CompetitionEvent(
        id: id ?? this.id,
        codePrefix: codePrefix ?? this.codePrefix,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        isFree: isFree ?? this.isFree,
        requiresGamerTag: requiresGamerTag ?? this.requiresGamerTag,
        gamerTagLabel: gamerTagLabel ?? this.gamerTagLabel,
        gamerTagHint: gamerTagHint ?? this.gamerTagHint,
        dateLabel: dateLabel ?? this.dateLabel,
        timeLabel: timeLabel ?? this.timeLabel,
        formatLabel: formatLabel ?? this.formatLabel,
        entryFeeLabel: entryFeeLabel ?? this.entryFeeLabel,
        prizeSummary: prizeSummary ?? this.prizeSummary,
        maxParticipants: maxParticipants ?? this.maxParticipants,
        iban: iban ?? this.iban,
        ibanHolder: ibanHolder ?? this.ibanHolder,
        roomCode: roomCode ?? this.roomCode,
        roomCodeVisible: roomCodeVisible ?? this.roomCodeVisible,
        rules: rules ?? this.rules,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'codePrefix': codePrefix,
        'title': title,
        'subtitle': subtitle,
        'isFree': isFree,
        'requiresGamerTag': requiresGamerTag,
        'gamerTagLabel': gamerTagLabel,
        'gamerTagHint': gamerTagHint,
        'dateLabel': dateLabel,
        'timeLabel': timeLabel,
        'formatLabel': formatLabel,
        'entryFeeLabel': entryFeeLabel,
        'prizeSummary': prizeSummary,
        'maxParticipants': maxParticipants,
        'iban': iban,
        'ibanHolder': ibanHolder,
        'roomCode': roomCode,
        'roomCodeVisible': roomCodeVisible,
        'rules': rules,
      };

  factory CompetitionEvent.fromJson(Map<String, dynamic> m) => CompetitionEvent(
        id: (m['id'] as String?) ?? 'kahoot-room',
        codePrefix: (m['codePrefix'] as String?) ?? 'KHT',
        title: (m['title'] as String?) ?? 'Kahoot Bilgi Yarışması',
        subtitle: (m['subtitle'] as String?) ?? '3 haftalık dönemin aktif etkinlik odası',
        isFree: (m['isFree'] as bool?) ?? true,
        requiresGamerTag: (m['requiresGamerTag'] as bool?) ?? false,
        gamerTagLabel: (m['gamerTagLabel'] as String?) ?? 'Oyun Kullanıcı Adı / ID',
        gamerTagHint: (m['gamerTagHint'] as String?) ?? 'Örn. Oyuncu_44',
        dateLabel: (m['dateLabel'] as String?) ?? 'Yakında',
        timeLabel: (m['timeLabel'] as String?) ?? '21:00',
        formatLabel: (m['formatLabel'] as String?) ?? 'Canlı • 20 Saniye Tur',
        entryFeeLabel: (m['entryFeeLabel'] as String?) ?? 'Ücretsiz',
        prizeSummary: (m['prizeSummary'] as String?) ?? '1. 1.000 ₺  •  2. 500 ₺  •  3. 250 ₺',
        maxParticipants: (m['maxParticipants'] as num?)?.toInt() ?? 100,
        iban: (m['iban'] as String?) ?? 'TR12 0001 0000 0000 1234 5678 90',
        ibanHolder: (m['ibanHolder'] as String?) ?? 'cepteYURT Etkinlik Koordinasyon',
        roomCode: (m['roomCode'] as String?) ?? '849 210',
        roomCodeVisible: (m['roomCodeVisible'] as bool?) ?? false,
        rules: (m['rules'] as List?)?.cast<String>() ??
            const [
              'Her 3 haftada yalnızca tek bir ana yarışma/turnuva odası açılır.',
              'Kahoot ücretsiz ve ödüllüdür; takma ad girmeden tek dokunuşla katılabilirsin.',
              'Etkinlik saatinde Oda PIN’i doğrudan bu ekranda açılır.',
            ],
      );
}

class UpcomingCompetition {
  const UpcomingCompetition({
    required this.id,
    required this.title,
    required this.dateLabel,
    required this.detail,
    required this.isFree,
  });

  final String id;
  final String title;
  final String dateLabel;
  final String detail;
  final bool isFree;

  String get badge => isFree ? 'Ücretsiz • Ödüllü' : 'Ücretli • Ödüllü';

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dateLabel': dateLabel,
        'detail': detail,
        'isFree': isFree,
      };

  factory UpcomingCompetition.fromJson(Map<String, dynamic> m) => UpcomingCompetition(
        id: (m['id'] as String?) ?? '${DateTime.now().microsecondsSinceEpoch}',
        title: (m['title'] as String?) ?? 'Turnuva',
        dateLabel: (m['dateLabel'] as String?) ?? 'Yakında',
        detail: (m['detail'] as String?) ?? '',
        isFree: (m['isFree'] as bool?) ?? false,
      );
}

class CompetitionEntry {
  const CompetitionEntry({
    required this.id,
    required this.competitionId,
    required this.userId,
    required this.userName,
    required this.gamerTag,
    required this.code,
    required this.method,
    required this.status,
    required this.markedPaid,
    required this.createdAtIso,
  });

  final String id;
  final String competitionId;
  final String userId;
  final String userName;
  final String gamerTag;
  final String code;
  final PaymentMethod method;
  final EntryStatus status;
  final bool markedPaid;
  final String createdAtIso;

  CompetitionEntry copyWith({
    EntryStatus? status,
    bool? markedPaid,
  }) =>
      CompetitionEntry(
        id: id,
        competitionId: competitionId,
        userId: userId,
        userName: userName,
        gamerTag: gamerTag,
        code: code,
        method: method,
        status: status ?? this.status,
        markedPaid: markedPaid ?? this.markedPaid,
        createdAtIso: createdAtIso,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'competitionId': competitionId,
        'userId': userId,
        'userName': userName,
        'gamerTag': gamerTag,
        'code': code,
        'method': method.name,
        'status': status.name,
        'markedPaid': markedPaid,
        'createdAtIso': createdAtIso,
      };

  factory CompetitionEntry.fromJson(Map<String, dynamic> m) => CompetitionEntry(
        id: m['id'] as String,
        competitionId: m['competitionId'] as String,
        userId: m['userId'] as String,
        userName: (m['userName'] as String?) ?? 'Öğrenci',
        gamerTag: (m['gamerTag'] as String?) ?? '',
        code: m['code'] as String,
        method: (m['method'] as String?) == 'cash' ? PaymentMethod.cash : PaymentMethod.iban,
        status: switch (m['status'] as String?) {
          'approved' => EntryStatus.approved,
          'rejected' => EntryStatus.rejected,
          _ => EntryStatus.pending,
        },
        markedPaid: (m['markedPaid'] as bool?) ?? false,
        createdAtIso: (m['createdAtIso'] as String?) ?? DateTime.now().toIso8601String(),
      );
}

class CompetitionWinner {
  const CompetitionWinner({
    required this.rank,
    required this.name,
    required this.dormName,
    required this.reward,
  });

  final int rank;
  final String name;
  final String dormName;
  final String reward;

  Map<String, dynamic> toJson() => {
        'rank': rank,
        'name': name,
        'dormName': dormName,
        'reward': reward,
      };

  factory CompetitionWinner.fromJson(Map<String, dynamic> m) => CompetitionWinner(
        rank: (m['rank'] as num?)?.toInt() ?? 1,
        name: (m['name'] as String?) ?? '',
        dormName: (m['dormName'] as String?) ?? '',
        reward: (m['reward'] as String?) ?? '',
      );
}

class CompetitionsState {
  const CompetitionsState({
    required this.activeEvent,
    required this.upcoming,
    required this.winners,
    required this.entries,
    required this.loaded,
  });

  final CompetitionEvent activeEvent;
  final List<UpcomingCompetition> upcoming;
  final List<CompetitionWinner> winners;
  final List<CompetitionEntry> entries;
  final bool loaded;

  CompetitionsState copyWith({
    CompetitionEvent? activeEvent,
    List<UpcomingCompetition>? upcoming,
    List<CompetitionWinner>? winners,
    List<CompetitionEntry>? entries,
    bool? loaded,
  }) =>
      CompetitionsState(
        activeEvent: activeEvent ?? this.activeEvent,
        upcoming: upcoming ?? this.upcoming,
        winners: winners ?? this.winners,
        entries: entries ?? this.entries,
        loaded: loaded ?? this.loaded,
      );
}

const defaultCompetitionEvent = CompetitionEvent(
  id: 'kahoot-donem-1',
  codePrefix: 'KHT',
  title: 'Kahoot Bilgi Yarışması',
  subtitle: '3 haftalık dönemin aktif etkinlik odası',
  isFree: true,
  requiresGamerTag: false,
  gamerTagLabel: 'Oyun Kullanıcı Adı',
  gamerTagHint: '',
  dateLabel: 'Yakında',
  timeLabel: '21:00',
  formatLabel: 'Canlı • 20 Saniye Tur',
  entryFeeLabel: 'Ücretsiz',
  prizeSummary: '1. 1.000 ₺  •  2. 500 ₺  •  3. 250 ₺',
  maxParticipants: 100,
  iban: 'TR12 0001 0000 0000 1234 5678 90',
  ibanHolder: 'cepteYURT Etkinlik Koordinasyon',
  roomCode: '849 210',
  roomCodeVisible: false,
  rules: [
    'Her 3 haftada yalnızca tek bir ana yarışma/turnuva odası açılır.',
    'Kahoot tamamen ücretsiz ve ödüllüdür; takma ad girmeden tek tıkla katılabilirsin.',
    'Saat geldiğinde Oda PIN’i doğrudan bu ekranda otomatik görünür.',
  ],
);

const defaultUpcomingCompetitions = [
  UpcomingCompetition(
    id: 'up-cr',
    title: 'Clash Royale Turnuvası',
    dateLabel: 'Yakında',
    detail: '1v1 Eleme Ağacı • Kontenjan: 32',
    isFree: false,
  ),
  UpcomingCompetition(
    id: 'up-chess',
    title: 'Yurtlar Arası Satranç',
    dateLabel: 'Yakında',
    detail: '5 Tur İsviçre Sistemi • Kontenjan: 48',
    isFree: false,
  ),
];

class CompetitionsNotifier extends Notifier<CompetitionsState> {
  @override
  CompetitionsState build() {
    _load();
    return const CompetitionsState(
      activeEvent: defaultCompetitionEvent,
      upcoming: defaultUpcomingCompetitions,
      winners: [],
      entries: [],
      loaded: false,
    );
  }

  SupabaseClient? get _supa => AppConfig.isConfigured ? Supabase.instance.client : null;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cfgRaw = prefs.getString(_kCompConfigKey);
      final entriesRaw = prefs.getString(_kCompEntriesKey);

      var event = defaultCompetitionEvent;
      var upcoming = defaultUpcomingCompetitions;
      var winners = <CompetitionWinner>[];
      var entries = <CompetitionEntry>[];

      if (cfgRaw != null && cfgRaw.isNotEmpty) {
        final decoded = jsonDecode(cfgRaw) as Map<String, dynamic>;
        if (decoded['active'] is Map<String, dynamic>) {
          event = CompetitionEvent.fromJson(decoded['active'] as Map<String, dynamic>);
        }
        if (decoded['upcoming'] is List) {
          upcoming = (decoded['upcoming'] as List)
              .cast<Map<String, dynamic>>()
              .map(UpcomingCompetition.fromJson)
              .map((u) => u.title == 'PES Mobile Turnuvası'
                  ? UpcomingCompetition(
                      id: u.id,
                      title: 'Clash Royale Turnuvası',
                      dateLabel: u.dateLabel,
                      detail: u.detail,
                      isFree: u.isFree,
                    )
                  : u)
              .toList();
        }
        if (decoded['winners'] is List) {
          winners = (decoded['winners'] as List)
              .cast<Map<String, dynamic>>()
              .map(CompetitionWinner.fromJson)
              .toList();
        }
      }

      if (entriesRaw != null && entriesRaw.isNotEmpty) {
        entries = (jsonDecode(entriesRaw) as List)
            .cast<Map<String, dynamic>>()
            .map(CompetitionEntry.fromJson)
            .toList();
      }

      // Canlı Supabase senkronizasyonu (tablo varsa gerçek veriyi çeker)
      final c = _supa;
      if (c != null) {
        try {
          final rows = await c
              .from('competitions')
              .select()
              .eq('is_active', true)
              .order('updated_at', ascending: false)
              .limit(1);
          if (rows.isNotEmpty) {
            final r = rows.first;
            event = CompetitionEvent(
              id: r['id'] as String,
              codePrefix: (r['code_prefix'] as String?) ?? 'KHT',
              title: r['title'] as String,
              subtitle: (r['subtitle'] as String?) ?? event.subtitle,
              isFree: (r['is_free'] as bool?) ?? true,
              requiresGamerTag: (r['requires_gamertag'] as bool?) ?? false,
              gamerTagLabel: (r['gamertag_label'] as String?) ?? 'Oyun Kullanıcı Adı',
              gamerTagHint: (r['gamertag_hint'] as String?) ?? '',
              dateLabel: (r['date_label'] as String?) ?? 'Yakında',
              timeLabel: (r['time_label'] as String?) ?? '21:00',
              formatLabel: (r['format_label'] as String?) ?? 'Canlı • 20 Saniye Tur',
              entryFeeLabel: (r['entry_fee_label'] as String?) ?? 'Ücretsiz',
              prizeSummary: (r['prize_summary'] as String?) ?? '',
              maxParticipants: (r['max_participants'] as num?)?.toInt() ?? 100,
              iban: (r['iban'] as String?) ?? '',
              ibanHolder: (r['iban_holder'] as String?) ?? '',
              roomCode: (r['room_code'] as String?) ?? '',
              roomCodeVisible: (r['room_code_visible'] as bool?) ?? false,
              rules: (r['rules'] as List?)?.cast<String>() ?? event.rules,
            );
          }
          final entryRows = await c
              .from('competition_entries')
              .select()
              .eq('competition_id', event.id)
              .order('created_at', ascending: false);
          if (entryRows.isNotEmpty) {
            entries = [
              for (final r in entryRows)
                CompetitionEntry(
                  id: r['id'] as String,
                  competitionId: r['competition_id'] as String,
                  userId: r['user_id'] as String,
                  userName: (r['user_name'] as String?) ?? 'Öğrenci',
                  gamerTag: (r['gamer_tag'] as String?) ?? '',
                  code: r['code'] as String,
                  method: (r['method'] as String?) == 'cash' ? PaymentMethod.cash : PaymentMethod.iban,
                  status: switch (r['status'] as String?) {
                    'approved' => EntryStatus.approved,
                    'rejected' => EntryStatus.rejected,
                    _ => EntryStatus.pending,
                  },
                  markedPaid: (r['marked_paid'] as bool?) ?? false,
                  createdAtIso: (r['created_at'] as String?) ?? DateTime.now().toIso8601String(),
                ),
            ];
          }
        } catch (_) {}
      }

      state = state.copyWith(
        activeEvent: event,
        upcoming: upcoming,
        winners: winners,
        entries: entries,
        loaded: true,
      );
    } catch (_) {
      state = state.copyWith(loaded: true);
    }
  }

  Future<void> _persistConfig(
    CompetitionEvent event,
    List<UpcomingCompetition> upcoming,
    List<CompetitionWinner> winners,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kCompConfigKey,
        jsonEncode({
          'active': event.toJson(),
          'upcoming': [for (final u in upcoming) u.toJson()],
          'winners': [for (final w in winners) w.toJson()],
        }),
      );
    } catch (_) {}
  }

  Future<void> _persistEntries(List<CompetitionEntry> entries) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kCompEntriesKey,
        jsonEncode([for (final e in entries) e.toJson()]),
      );
    } catch (_) {}
  }

  Future<void> updateEvent(CompetitionEvent event) async {
    state = state.copyWith(activeEvent: event);
    await _persistConfig(event, state.upcoming, state.winners);
    final c = _supa;
    if (c != null) {
      try {
        await c.from('competitions').update({'is_active': false}).neq('id', event.id);
        await c.from('competitions').upsert({
          'id': event.id,
          'code_prefix': event.codePrefix,
          'title': event.title,
          'subtitle': event.subtitle,
          'is_free': event.isFree,
          'requires_gamertag': event.requiresGamerTag,
          'gamertag_label': event.gamerTagLabel,
          'gamertag_hint': event.gamerTagHint,
          'date_label': event.dateLabel,
          'time_label': event.timeLabel,
          'format_label': event.formatLabel,
          'entry_fee_label': event.entryFeeLabel,
          'prize_summary': event.prizeSummary,
          'max_participants': event.maxParticipants,
          'iban': event.iban,
          'iban_holder': event.ibanHolder,
          'room_code': event.roomCode,
          'room_code_visible': event.roomCodeVisible,
          'rules': event.rules,
          'is_active': true,
        });
      } catch (_) {}
    }
  }

  Future<void> updateUpcoming(List<UpcomingCompetition> upcoming) async {
    state = state.copyWith(upcoming: upcoming);
    await _persistConfig(state.activeEvent, upcoming, state.winners);
  }

  Future<void> updateWinners(List<CompetitionWinner> winners) async {
    state = state.copyWith(winners: winners);
    await _persistConfig(state.activeEvent, state.upcoming, winners);
  }

  String _generateCode(String prefix) {
    final n = 1000 + math.Random().nextInt(9000);
    return '$prefix-$n';
  }

  Future<CompetitionEntry> register({
    required String userId,
    required String userName,
    String gamerTag = '',
    PaymentMethod method = PaymentMethod.iban,
  }) async {
    final ev = state.activeEvent;
    final entry = CompetitionEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      competitionId: ev.id,
      userId: userId,
      userName: userName.trim().isEmpty ? 'Öğrenci' : userName.trim(),
      gamerTag: gamerTag.trim(),
      code: _generateCode(ev.codePrefix),
      method: method,
      // Ücretsiz etkinlikler (Kahoot vb.) doğrudan onaylı başlar.
      status: ev.isFree ? EntryStatus.approved : EntryStatus.pending,
      markedPaid: ev.isFree,
      createdAtIso: DateTime.now().toIso8601String(),
    );
    final next = [
      for (final e in state.entries)
        if (!(e.competitionId == ev.id && e.userId == userId)) e,
      entry,
    ];
    state = state.copyWith(entries: next);
    await _persistEntries(next);
    final c = _supa;
    if (c != null) {
      try {
        await c.from('competition_entries').upsert({
          'id': entry.id,
          'competition_id': entry.competitionId,
          'user_id': entry.userId,
          'user_name': entry.userName,
          'gamer_tag': entry.gamerTag,
          'code': entry.code,
          'method': entry.method.name,
          'status': entry.status.name,
          'marked_paid': entry.markedPaid,
        });
      } catch (_) {}
    }
    return entry;
  }

  Future<void> markPaid(String entryId) async {
    final next = [
      for (final e in state.entries)
        if (e.id == entryId) e.copyWith(markedPaid: true) else e,
    ];
    state = state.copyWith(entries: next);
    await _persistEntries(next);
    final c = _supa;
    if (c != null) {
      try {
        await c.from('competition_entries').update({'marked_paid': true}).eq('id', entryId);
      } catch (_) {}
    }
  }

  Future<void> cancelEntry(String entryId) async {
    final next = state.entries.where((e) => e.id != entryId).toList();
    state = state.copyWith(entries: next);
    await _persistEntries(next);
    final c = _supa;
    if (c != null) {
      try {
        await c.from('competition_entries').delete().eq('id', entryId);
      } catch (_) {}
    }
  }

  Future<void> setEntryStatus(String entryId, EntryStatus status) async {
    final next = [
      for (final e in state.entries)
        if (e.id == entryId) e.copyWith(status: status) else e,
    ];
    state = state.copyWith(entries: next);
    await _persistEntries(next);
    final c = _supa;
    if (c != null) {
      try {
        await c.from('competition_entries').update({'status': status.name}).eq('id', entryId);
      } catch (_) {}
    }
  }
}

final competitionsProvider = NotifierProvider<CompetitionsNotifier, CompetitionsState>(
  CompetitionsNotifier.new,
);
