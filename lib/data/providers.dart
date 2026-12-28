import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/core.dart';
import '../core/duty_pharmacy_service.dart';
import '../core/gsb_wifi_service.dart';
import '../core/session_storage.dart';
import '../models/models.dart';
import 'demo_backend.dart';
import 'repos.dart';

const _kThemeModeKey = 'app_theme_mode_v1';
const _kSeedColorKey = 'app_seed_color_v1';
const _kTextScaleKey = 'app_text_scale_v1';
const _kUiStyleKey = 'app_ui_style_v1';
const _kLocaleKey = 'app_locale_v1';

class SavedAppearancePrefs {
  const SavedAppearancePrefs({
    required this.themeMode,
    required this.appearance,
    required this.locale,
  });

  final ThemeMode themeMode;
  final AppearanceState appearance;
  final Locale locale;
}

Future<SavedAppearancePrefs> loadSavedAppearancePrefs() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final modeStr = prefs.getString(_kThemeModeKey);
    final mode = switch (modeStr) {
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    final colorVal = prefs.getInt(_kSeedColorKey);
    final textScale = prefs.getDouble(_kTextScaleKey);
    final styleStr = prefs.getString(_kUiStyleKey);
    final uiStyle = switch (styleStr) {
      'rounded' => AppUiStyle.rounded,
      'crisp' => AppUiStyle.crisp,
      _ => AppUiStyle.soft,
    };
    final localeStr = prefs.getString(_kLocaleKey);
    final locale = localeStr == 'en' ? const Locale('en', 'US') : const Locale('tr', 'TR');

    return SavedAppearancePrefs(
      themeMode: mode,
      appearance: AppearanceState(
        seedColor: colorVal != null ? Color(colorVal) : AppColors.primary,
        textScale: textScale ?? 1.0,
        uiStyle: uiStyle,
      ),
      locale: locale,
    );
  } catch (_) {
    return const SavedAppearancePrefs(
      themeMode: ThemeMode.light,
      appearance: AppearanceState(),
      locale: Locale('tr', 'TR'),
    );
  }
}

class ThemeModeNotifier extends Notifier<ThemeMode> {
  ThemeModeNotifier({this.initial});
  final ThemeMode? initial;

  @override
  ThemeMode build() {
    if (initial == null) {
      _restore();
    }
    return initial ?? ThemeMode.light;
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString(_kThemeModeKey);
      if (v != null) {
        state = switch (v) {
          'dark' => ThemeMode.dark,
          'system' => ThemeMode.system,
          _ => ThemeMode.light,
        };
      }
    } catch (_) {}
  }

  Future<void> _save(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kThemeModeKey, mode.name);
    } catch (_) {}
  }

  void setMode(ThemeMode mode) {
    state = mode;
    _save(mode);
  }

  void toggle() => setMode(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Video 3 (Appearance) uyumlu canlı görünüm ayarları (renk, yazı boyutu, köşe stili).
class AppearanceState {
  const AppearanceState({
    this.seedColor = AppColors.primary,
    this.textScale = 1.0,
    this.uiStyle = AppUiStyle.soft,
  });

  final Color seedColor;
  final double textScale;
  final AppUiStyle uiStyle;

  AppearanceState copyWith({Color? seedColor, double? textScale, AppUiStyle? uiStyle}) =>
      AppearanceState(
        seedColor: seedColor ?? this.seedColor,
        textScale: textScale ?? this.textScale,
        uiStyle: uiStyle ?? this.uiStyle,
      );
}

class AppearanceNotifier extends Notifier<AppearanceState> {
  AppearanceNotifier({this.initial});
  final AppearanceState? initial;

  @override
  AppearanceState build() {
    if (initial == null) {
      _restore();
    }
    return initial ?? const AppearanceState();
  }

  Future<void> _restore() async {
    try {
      final saved = await loadSavedAppearancePrefs();
      state = saved.appearance;
    } catch (_) {}
  }

  Future<void> _save(AppearanceState s) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kSeedColorKey, s.seedColor.toARGB32());
      await prefs.setDouble(_kTextScaleKey, s.textScale);
      await prefs.setString(_kUiStyleKey, s.uiStyle.name);
    } catch (_) {}
  }

  void setSeedColor(Color color) {
    state = state.copyWith(seedColor: color);
    _save(state);
  }

  void setTextScale(double scale) {
    state = state.copyWith(textScale: scale);
    _save(state);
  }

  void setUiStyle(AppUiStyle style) {
    state = state.copyWith(uiStyle: style);
    _save(state);
  }

  void reset() {
    state = const AppearanceState();
    _save(state);
  }
}

final appearanceProvider = NotifierProvider<AppearanceNotifier, AppearanceState>(AppearanceNotifier.new);

/// Uygulama dili (`tr` / `en`).
class LocaleNotifier extends Notifier<Locale> {
  LocaleNotifier({this.initial});
  final Locale? initial;

  @override
  Locale build() {
    if (initial == null) {
      _restore();
    }
    return initial ?? const Locale('tr', 'TR');
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_kLocaleKey);
      if (code != null) {
        state = code == 'en' ? const Locale('en', 'US') : const Locale('tr', 'TR');
      }
    } catch (_) {}
  }

  Future<void> _save(String code) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kLocaleKey, code);
    } catch (_) {}
  }

  void setLanguage(String code) {
    state = code == 'en' ? const Locale('en', 'US') : const Locale('tr', 'TR');
    _save(code == 'en' ? 'en' : 'tr');
  }

  void toggle() => setLanguage(state.languageCode == 'en' ? 'tr' : 'en');
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

class LaundryAlertsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => <String>{};
  bool toggle(String machineId) {
    final next = {...state};
    final added = !next.remove(machineId);
    if (added) next.add(machineId);
    state = next;
    return added;
  }
}

final laundryAlertsProvider = NotifierProvider<LaundryAlertsNotifier, Set<String>>(LaundryAlertsNotifier.new);

/// Oturum durumu: kullanıcı giriş/kayıt yaptıktan sonra uygulama yeniden açılsa da
/// çıkış yapılana kadar doğrudan ana sayfasında kalır.
class DemoModeNotifier extends Notifier<bool> {
  DemoModeNotifier({this.initialActive = false});
  final bool initialActive;

  @override
  bool build() => initialActive;

  void enable([UserRole role = UserRole.student]) {
    DemoBackend.instance.currentRole = role;
    state = true;
    unawaited(SessionStorage.save(DemoBackend.instance.currentProfile));
  }

  void disable() {
    state = false;
    unawaited(SessionStorage.clear());
  }
}

final demoModeProvider = NotifierProvider<DemoModeNotifier, bool>(DemoModeNotifier.new);

/// Canlı Supabase şifreli giriş sonrasında 6 haneli e-posta OTP doğrulaması beklenirken
/// `AuthGate`in ana sayfaya erken geçmesini engeller.
class PendingLoginOtpNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool value) => state = value;
}

final pendingLoginOtpProvider = NotifierProvider<PendingLoginOtpNotifier, bool>(PendingLoginOtpNotifier.new);

class DemoRoleNotifier extends Notifier<UserRole> {
  DemoRoleNotifier({this.initialRole});
  final UserRole? initialRole;

  @override
  UserRole build() => initialRole ?? DemoBackend.instance.currentRole;

  void setRole(UserRole role) {
    DemoBackend.instance.currentRole = role;
    state = role;
    if (ref.read(demoModeProvider)) {
      unawaited(SessionStorage.save(DemoBackend.instance.currentProfile));
    }
  }
}

final demoRoleProvider = NotifierProvider<DemoRoleNotifier, UserRole>(DemoRoleNotifier.new);

final gsbAllowedSsidsProvider = FutureProvider<List<String>>(
  (ref) => ref.watch(coreRepoProvider).gsbAllowedSsids(),
);

final gsbWifiStatusProvider = FutureProvider.autoDispose<GsbWifiStatus>((ref) async {
  final patterns = await ref.watch(gsbAllowedSsidsProvider.future).catchError((_) => defaultGsbSsidPatterns);
  return GsbWifiService.check(patterns: patterns);
});

final supabaseProvider = Provider<SupabaseClient?>((ref) {
  if (!AppConfig.isConfigured) return null;
  return Supabase.instance.client;
});

bool _isDemoActive(Ref ref) =>
    ref.watch(demoModeProvider) || (Uri.base.queryParameters['screen']?.isNotEmpty ?? false);

final coreRepoProvider = Provider<CoreRepo>((ref) {
  final isDemo = _isDemoActive(ref);
  ref.watch(demoRoleProvider);
  if (isDemo) return CoreRepo(null, DemoBackend.instance);
  return CoreRepo(ref.watch(supabaseProvider));
});

final communityRepoProvider = Provider<CommunityRepo>((ref) {
  final isDemo = _isDemoActive(ref);
  ref.watch(demoRoleProvider);
  if (isDemo) return CommunityRepo(null, DemoBackend.instance);
  return CommunityRepo(ref.watch(supabaseProvider));
});

/// Oturum açmış kullanıcının kimliği (çıkış yapılınca null)
final userIdProvider = StreamProvider<String?>((ref) async* {
  final isDemo = _isDemoActive(ref);
  final demoRole = ref.watch(demoRoleProvider);
  if (isDemo) {
    yield DemoBackend.instance.currentProfile.id;
    return;
  }
  final c = ref.watch(supabaseProvider);
  if (c == null) {
    yield null;
    return;
  }
  // demoRole okundu
  assert(demoRole.name.isNotEmpty);
  yield c.auth.currentUser?.id;
  await for (final s in c.auth.onAuthStateChange) {
    yield s.session?.user.id;
  }
});

final profileProvider = FutureProvider<Profile?>((ref) async {
  final id = ref.watch(userIdProvider.select((v) => v.value));
  if (id == null) return null;
  final profile = await ref.watch(coreRepoProvider).fetchProfile();
  if (profile != null && _isDemoActive(ref)) {
    unawaited(SessionStorage.save(profile));
  }
  return profile;
});

/// Oturum açıkken en son doğrulanmış profili `ProviderScope` içinde saklar;
/// çıkış anındaki tek karelik unmount geçişinde `meProvider`'ın çökmesini önler.
class _MeCacheNotifier extends Notifier<Profile?> {
  @override
  Profile? build() {
    ref.listen<AsyncValue<Profile?>>(profileProvider, (_, next) {
      final nextProfile = next.value;
      if (nextProfile != null) {
        Future.microtask(() {
          if (ref.mounted) state = nextProfile;
        });
      }
    });
    return ref.read(profileProvider).value;
  }
}

final _meCacheProvider = NotifierProvider<_MeCacheNotifier, Profile?>(_MeCacheNotifier.new);

/// Giriş yapmış kullanıcı için profil (null olamaz; AuthGate yalnızca profil hazırken çizer).
final meProvider = Provider<Profile>((ref) {
  final cached = ref.watch(_meCacheProvider);
  final current = ref.watch(profileProvider.select((v) => v.value));
  if (current != null) return current;
  if (cached != null) return cached;
  return ref.watch(profileProvider).requireValue!;
});

final dormsProvider = FutureProvider<List<Dormitory>>((ref) => ref.watch(coreRepoProvider).dorms());
final dormMapProvider = Provider<Map<String, Dormitory>>(
    (ref) => {for (final d in ref.watch(dormsProvider).value ?? <Dormitory>[]) d.id: d});

final blocksProvider = FutureProvider.family<List<DormBlock>, String>(
    (ref, dormId) => ref.watch(coreRepoProvider).blocks(dormId));

final announcementsProvider = FutureProvider.family<List<Announcement>, String>(
    (ref, dormId) => ref.watch(coreRepoProvider).announcements(dormId));

final unreadProvider = StreamProvider<int>((ref) {
  ref.watch(userIdProvider);
  return ref.watch(coreRepoProvider).unreadCount();
});

final notificationsProvider = FutureProvider.autoDispose<List<AppNotification>>(
    (ref) => ref.watch(coreRepoProvider).notifications());

final adminSentNotificationsProvider = FutureProvider.autoDispose<List<AppNotification>>(
    (ref) => ref.watch(coreRepoProvider).adminSentNotifications());

final myTicketsProvider = FutureProvider.autoDispose<List<Ticket>>((ref) => ref.watch(coreRepoProvider).myTickets());
final staffTicketsProvider = FutureProvider.autoDispose<List<Ticket>>((ref) => ref.watch(coreRepoProvider).staffTickets());

final machinesProvider = StreamProvider.autoDispose.family<List<LaundryMachine>, String>(
    (ref, dormId) => ref.watch(coreRepoProvider).machinesStream(dormId));

final canteenProvider = FutureProvider.autoDispose.family<List<CanteenItem>, String>(
    (ref, dormId) => ref.watch(coreRepoProvider).canteen(dormId));

final routesProvider = FutureProvider.autoDispose.family<List<TransportRoute>, String>(
    (ref, dormId) => ref.watch(coreRepoProvider).routes(dormId));

final mealRequestsProvider = FutureProvider.autoDispose<List<MealRequest>>(
    (ref) => ref.watch(coreRepoProvider).mealRequests());

/// Günlük yemekhane yorum saat penceresi kontrolü için saat sağlayıcısı (testlerde override edilebilir).
final mealClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final mealCommentsProvider = FutureProvider.autoDispose.family<List<MealComment>, ({String dormId, DateTime date, String kind})>(
  (ref, arg) => ref.watch(coreRepoProvider).mealComments(
        dormId: arg.dormId,
        date: arg.date,
        kind: arg.kind,
        now: ref.watch(mealClockProvider)(),
      ),
);

// ---- Topluluk
final swapListingsProvider = FutureProvider.autoDispose<List<SwapListing>>(
    (ref) => ref.watch(communityRepoProvider).swapListings());
final mySwapProvider = FutureProvider.autoDispose<SwapListing?>(
    (ref) => ref.watch(communityRepoProvider).myActiveSwap());
final swapRequestsProvider = FutureProvider.autoDispose<List<SwapRequest>>(
    (ref) => ref.watch(communityRepoProvider).swapRequests());

final postsProvider = FutureProvider.autoDispose.family<List<Post>, PostKind>(
    (ref, kind) => ref.watch(communityRepoProvider).posts(kind));
final recentPostsProvider = FutureProvider.autoDispose<List<Post>>(
    (ref) => ref.watch(communityRepoProvider).recentPosts());
final myPostsProvider = FutureProvider.autoDispose<List<Post>>(
    (ref) => ref.watch(communityRepoProvider).myPosts());

final conversationsProvider = FutureProvider.autoDispose<List<Conversation>>(
    (ref) => ref.watch(communityRepoProvider).conversations());

class ChatReadNotifier extends Notifier<Map<String, DateTime>> {
  String? _loadedUid;

  @override
  Map<String, DateTime> build() {
    final uid = ref.watch(userIdProvider).value;
    if (uid != null && uid != _loadedUid) {
      _loadedUid = uid;
      Future.microtask(() => _load(uid));
    }
    return {};
  }

  String _key(String uid) => 'chat_last_read_v1_$uid';

  Future<void> _load(String uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(uid));
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = <String, DateTime>{};
      for (final e in decoded.entries) {
        final dt = DateTime.tryParse(e.value.toString());
        if (dt != null) parsed[e.key] = dt.toUtc();
      }
      if (_loadedUid == uid) {
        state = {...parsed, ...state};
      }
    } catch (_) {}
  }

  Future<void> markRead(String conversationId) async {
    final now = DateTime.now().toUtc();
    state = {...state, conversationId: now};
    final uid = ref.read(userIdProvider).value;
    if (uid == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode({
        for (final e in state.entries) e.key: e.value.toUtc().toIso8601String(),
      });
      await prefs.setString(_key(uid), encoded);
    } catch (_) {}
  }
}

final chatReadMapProvider = NotifierProvider<ChatReadNotifier, Map<String, DateTime>>(ChatReadNotifier.new);

final chatMessageEventsProvider = StreamProvider.autoDispose<void>(
  (ref) => ref.watch(communityRepoProvider).watchMessageEvents(),
);

final chatSummariesProvider = FutureProvider.autoDispose<Map<String, ChatSummary>>((ref) async {
  ref.watch(chatMessageEventsProvider);
  final convs = await ref.watch(conversationsProvider.future);
  final readMap = ref.watch(chatReadMapProvider);
  return ref.read(communityRepoProvider).chatSummaries(convs, readMap);
});

final unreadChatCountProvider = Provider.autoDispose<int>((ref) {
  final map = ref.watch(chatSummariesProvider).value;
  if (map == null) return 0;
  return map.values.fold<int>(0, (sum, s) => sum + s.unreadCount);
});

final placesProvider = FutureProvider.autoDispose<List<Place>>(
    (ref) => ref.watch(communityRepoProvider).places());

final forumTopicsProvider = FutureProvider.autoDispose<List<ForumTopic>>(
    (ref) => ref.watch(communityRepoProvider).forumTopics());

final forumCommentsProvider = FutureProvider.autoDispose.family<List<ForumComment>, String>(
    (ref, topicId) => ref.watch(communityRepoProvider).forumComments(topicId));

final mezatItemsProvider = FutureProvider.autoDispose<List<MezatItem>>(
    (ref) => ref.watch(communityRepoProvider).mezatItems());

/// Canlı Malatya nöbetçi eczane listesi (sahte/demo veri kullanmaz).
final dutyPharmaciesProvider = FutureProvider.autoDispose<DutyPharmacyResult>(
    (ref) => DutyPharmacyService.fetchLive());

final leaveProvider = FutureProvider.autoDispose<List<LeaveEntry>>(
    (ref) => ref.watch(communityRepoProvider).leaveEntries());
final notesProvider = FutureProvider.autoDispose<List<PersonalNote>>(
    (ref) => ref.watch(communityRepoProvider).notes());

final moderationReportsProvider = FutureProvider.autoDispose<List<ModerationReport>>(
    (ref) => ref.watch(communityRepoProvider).moderationReports());

final blockedUserIdsProvider = FutureProvider.autoDispose<Set<String>>(
    (ref) => ref.watch(communityRepoProvider).blockedUserIds());

final adminProfilesProvider = FutureProvider.autoDispose<List<Profile>>(
    (ref) => ref.watch(coreRepoProvider).adminProfiles());

final myDormChangeRequestsProvider = FutureProvider.autoDispose<List<DormChangeRequest>>(
    (ref) => ref.watch(coreRepoProvider).myDormChangeRequests());

final adminDormChangeRequestsProvider = FutureProvider.autoDispose<List<DormChangeRequest>>(
    (ref) => ref.watch(coreRepoProvider).adminDormChangeRequests());

final myTrustScoreLogsProvider = FutureProvider.autoDispose<List<TrustScoreLog>>((ref) {
  ref.watch(userIdProvider);
  return ref.watch(coreRepoProvider).trustScoreLogs();
});

final userTrustScoreLogsProvider = FutureProvider.autoDispose.family<List<TrustScoreLog>, String>(
    (ref, userId) => ref.watch(coreRepoProvider).trustScoreLogs(userId: userId));

/// Anahtar: virgülle birleştirilmiş kullanıcı kimlikleri (bkz. [idsKey]).
final profilesByIdsProvider = FutureProvider.autoDispose.family<Map<String, PublicProfile>, String>(
    (ref, key) => ref.watch(coreRepoProvider).profilesByIds(key.isEmpty ? <String>[] : key.split(',')));

String idsKey(Iterable<String> ids) => (ids.toSet().toList()..sort()).join(',');
