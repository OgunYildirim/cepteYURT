import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:malatya_yurt/core/core.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/providers.dart';
import 'package:malatya_yurt/features/admin/admin_efootball_panel.dart';
import 'package:malatya_yurt/features/modules/competitions_hub.dart';
import 'package:malatya_yurt/features/modules/efootball_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

EfTournament _full(int n, {int capacity = 8}) {
  final t = EfTournament(
    id: 't',
    title: 'T',
    subtitle: '',
    prizeSummary: '',
    isFree: true,
    entryFeeLabel: 'Ücretsiz',
    capacity: capacity,
  );
  for (var i = 1; i <= n; i++) {
    t.players.add(EfPlayer(userId: 'u$i', name: 'Oyuncu $i', gamerTag: 'Tag$i'));
  }
  return t;
}

/// Sabit "şimdi": eşleşme oluşturulduktan sonra 1. tur günü 2027-01-02.
final _created = DateTime(2027, 1, 1, 12);

EfTournament _started(int n, {int capacity = 8}) {
  final t = _full(n, capacity: capacity)..startBracket(now: _created, random: math.Random(1));
  return t;
}

void main() {
  group('Başvuru', () {
    test('kontenjan dolunca eşleşmeler otomatik başlar, aynı kullanıcı adı reddedilir', () {
      final t = EfTournament(id: 't', title: 'T', subtitle: '', prizeSummary: '', isFree: true, entryFeeLabel: '', capacity: 4);
      expect(t.register(userId: 'a', name: 'A', gamerTag: 'ab'), contains('en az 3'));
      expect(t.register(userId: 'a', name: 'A', gamerTag: 'Alpha', now: _created), isNull);
      expect(t.register(userId: 'b', name: 'B', gamerTag: 'alpha'), contains('başka bir oyuncuya'));
      expect(t.register(userId: 'a', name: 'A', gamerTag: 'Another'), contains('zaten'));
      expect(t.register(userId: 'b', name: 'B', gamerTag: 'Beta', now: _created), isNull);
      expect(t.register(userId: 'c', name: 'C', gamerTag: 'Gamma', now: _created), isNull);
      expect(t.started, isFalse);
      expect(t.register(userId: 'd', name: 'D', gamerTag: 'Delta', now: _created), isNull);
      expect(t.started, isTrue);
      expect(t.rounds.length, 2);
      expect(t.register(userId: 'e', name: 'E', gamerTag: 'Eps'), contains('kapandı'));
    });
  });

  group('Eleme ağacı', () {
    test('64 kişide 6 tur, 32 ilk tur maçı oluşur', () {
      final t = _started(64, capacity: 64);
      expect(t.rounds.length, 6);
      expect(t.rounds.first.length, 32);
      expect(t.roundName(5), 'FİNAL');
      expect(t.roundName(0), 'SON 64');
    });

    test('5 oyunculu turnuvada bay geçenler otomatik üst tura çıkar', () {
      final t = _started(5);
      expect(t.rounds.first.length, 4);
      final byeMatches = t.rounds.first.where((m) => m.homeId == kEfBye || m.awayId == kEfBye);
      expect(byeMatches.length, 3);
      expect(byeMatches.every((m) => m.decided), isTrue);
      // Üç bay + ilk turda oynanacak tek gerçek maç
      expect(t.rounds.first.where((m) => m.isPlayable).length, 1);
    });
  });

  group('Maç saati', () {
    test('3 saat önerisi, tek karşı teklif hakkı ve kabul', () {
      final t = _started(2, capacity: 2);
      final m = t.rounds.first.first;
      final a = m.homeId!, b = m.awayId!;
      final slots = t.slotsFor(0);
      expect(slots.first.hour, 20);
      expect(slots.last.hour, 23);
      expect(slots.last.minute, 30);

      expect(t.proposeTimes(m.id, a, slots.take(2).toList(), now: _created), contains('3'));
      expect(t.proposeTimes(m.id, a, [DateTime(2027, 1, 2, 19), slots[1], slots[2]], now: _created), contains('20:00'));
      expect(t.proposeTimes(m.id, a, slots.take(3).toList(), now: _created), isNull);

      // Öneren kişi kendi teklifini kabul edemez
      expect(t.acceptTime(m.id, a, slots.first, now: _created), contains('sende değil'));
      // Rakip karşı teklif verir (1 hak)
      expect(t.counterPropose(m.id, b, [slots[5]], now: _created), isNull);
      expect(t.counterPropose(m.id, b, [slots[6]], now: _created), contains('hakkını'));
      // Karşı teklifi öneren kabul eder
      expect(t.acceptTime(m.id, b, slots[5], now: _created), contains('sende değil'));
      expect(t.acceptTime(m.id, a, slots[5], now: _created), isNull);
      expect(m.agreedAt, slots[5]);
    });

    test('22:00\'ye kadar anlaşılamazsa maç otomatik 23:30\'a atanır', () {
      final t = _started(2, capacity: 2);
      final m = t.rounds.first.first;
      t.tick(DateTime(2027, 1, 2, 21, 59));
      expect(m.agreedAt, isNull);
      t.tick(DateTime(2027, 1, 2, 22, 0));
      expect(m.agreedAt, DateTime(2027, 1, 2, 23, 30));
      expect(m.autoScheduled, isTrue);
    });
  });

  group('Oda ve hükmen', () {
    test('ev sahibi odayı kurmazsa misafir 10 dk sonra hükmen galip olur', () {
      final t = _started(2, capacity: 2);
      final m = t.rounds.first.first;
      final home = m.homeId!, away = m.awayId!;
      m.agreedAt = DateTime(2027, 1, 2, 21, 0);

      expect(t.setRoomCode(m.id, away, 'ABC1', now: DateTime(2027, 1, 2, 21, 1)), contains('Ev Sahibi'));
      expect(t.claimForfeit(m.id, home, now: DateTime(2027, 1, 2, 21, 30)), contains('Misafir'));
      expect(t.claimForfeit(m.id, away, now: DateTime(2027, 1, 2, 21, 9)), contains('10 dakika'));
      expect(t.claimForfeit(m.id, away, now: DateTime(2027, 1, 2, 21, 10)), isNull);
      expect(m.winnerId, away);
      expect(t.championId, away);
    });

    test('oda kodu maç saatinden önce girilemez ve 8 haneli sayı olmalıdır; girilirse hükmen istenemez', () {
      final t = _started(2, capacity: 2);
      final m = t.rounds.first.first;
      m.agreedAt = DateTime(2027, 1, 2, 21, 0);
      expect(t.setRoomCode(m.id, m.homeId!, '12345678', now: DateTime(2027, 1, 2, 20, 59)), contains('maç saatinde'));
      expect(t.setRoomCode(m.id, m.homeId!, 'XYZ9', now: DateTime(2027, 1, 2, 21, 2)), contains('8 haneli sayı'));
      expect(t.setRoomCode(m.id, m.homeId!, '1234567', now: DateTime(2027, 1, 2, 21, 2)), contains('8 haneli sayı'));
      expect(t.setRoomCode(m.id, m.homeId!, '12345678', now: DateTime(2027, 1, 2, 21, 2)), isNull);
      expect(t.claimForfeit(m.id, m.awayId!, now: DateTime(2027, 1, 2, 21, 30)), contains('oda kodunu girdi'));
    });

    test('bağlantı kopmasında karşılıklı onayla en fazla 1 kez tekrar maç açılır ve oylama +10 dk uzar', () {
      final t = _started(2, capacity: 2);
      final m = t.rounds.first.first;
      final t0 = DateTime(2027, 1, 2, 21, 0);
      m.agreedAt = t0;
      expect(t.setRoomCode(m.id, m.homeId!, '12345678', now: t0.add(const Duration(minutes: 1))), isNull);
      expect(t.requestRematch(m.id, m.homeId!, now: t0.add(const Duration(minutes: 5))), isNull);
      final rematchAt = t0.add(const Duration(minutes: 6));
      expect(t.respondRematch(m.id, m.awayId!, true, now: rematchAt), isNull);
      expect(m.firstAgreedAt, t0);
      expect(m.roomCode, isEmpty);
      expect(m.rematchCount, 1);
      expect(t.voteOpenAt(m), rematchAt.add(const Duration(minutes: 20)));
      expect(t.voteCloseAt(m), rematchAt.add(const Duration(minutes: 50)));
      expect(t.setRoomCode(m.id, m.homeId!, '87654321', now: t0.add(const Duration(minutes: 7))), isNull);
      expect(t.requestRematch(m.id, m.awayId!, now: t0.add(const Duration(minutes: 8))), contains('en fazla 1 kez'));
    });
  });

  group('Oylama', () {
    test('panel maçtan 10 dk sonra açılır, 40 dk sonra kapanır; aynı sonuç maçı bitirir', () {
      final t = _started(2, capacity: 2);
      final m = t.rounds.first.first;
      final a = m.homeId!, b = m.awayId!;
      m.agreedAt = DateTime(2027, 1, 2, 21, 0);

      expect(t.vote(m.id, a, a, now: DateTime(2027, 1, 2, 21, 9)), contains('21:10'));
      expect(t.vote(m.id, a, a, now: DateTime(2027, 1, 2, 21, 10)), isNull);
      expect(t.vote(m.id, a, a, now: DateTime(2027, 1, 2, 21, 11)), contains('zaten'));
      expect(t.vote(m.id, b, a, now: DateTime(2027, 1, 2, 21, 20)), isNull);
      expect(m.winnerId, a);
    });

    test('çelişen seçimler itiraza gider; yönetici karar verir', () {
      final t = _started(2, capacity: 2);
      final m = t.rounds.first.first;
      final a = m.homeId!, b = m.awayId!;
      m.agreedAt = DateTime(2027, 1, 2, 21, 0);
      expect(t.vote(m.id, a, a, now: DateTime(2027, 1, 2, 21, 15)), isNull);
      expect(t.vote(m.id, b, b, now: DateTime(2027, 1, 2, 21, 16)), isNull);
      expect(m.dispute, isTrue);
      expect(m.decided, isFalse);
      // Panel kapansa da itiraz otomatik karara bağlanmaz
      t.tick(DateTime(2027, 1, 2, 22, 0));
      expect(m.decided, isFalse);
      expect(t.uploadEvidence(m.id, a), isNull);
      expect(t.staffResolve(m.id, b), isNull);
      expect(m.winnerId, b);
      expect(m.dispute, isFalse);
    });

    test('tek taraflı seçim süre sonunda kabul edilir; hiç seçim yoksa iki oyuncu da elenir', () {
      final one = _started(2, capacity: 2);
      final m1 = one.rounds.first.first;
      m1.agreedAt = DateTime(2027, 1, 2, 21, 0);
      expect(one.vote(m1.id, m1.homeId!, m1.awayId!, now: DateTime(2027, 1, 2, 21, 12)), isNull);
      one.tick(DateTime(2027, 1, 2, 21, 39));
      expect(m1.decided, isFalse);
      one.tick(DateTime(2027, 1, 2, 21, 40));
      expect(m1.winnerId, m1.awayId);

      // 4 kişi: ilk maçta kimse oy vermez -> ikisi de elenir, diğer yarı finalist bay ile finale çıkar
      final t = _started(4, capacity: 4);
      final first = t.rounds.first[0];
      first.agreedAt = DateTime(2027, 1, 2, 21, 0);
      t.tick(DateTime(2027, 1, 2, 21, 40));
      expect(first.winnerId, kEfBye);
      expect(t.isEliminated(first.homeId!), isTrue);
      expect(t.isEliminated(first.awayId!), isTrue);
      final other = t.rounds.first[1];
      other.agreedAt = DateTime(2027, 1, 2, 21, 0);
      other.votes = {other.homeId!: other.homeId!, other.awayId!: other.homeId!};
      other.winnerId = other.homeId;
      t.settle();
      // Final: bir taraf BAY → diğer oyuncu şampiyon sayılır
      expect(t.rounds.last.first.winnerId, other.homeId);
      expect(t.championId, other.homeId);
    });
  });

  group('Saklama', () {
    test('JSON gidiş dönüş durumu korur', () {
      final t = _started(4, capacity: 4);
      final m = t.rounds.first.first;
      t.proposeTimes(m.id, m.homeId!, t.slotsFor(0).take(3).toList(), now: _created);
      final copy = t.clone();
      expect(copy.players.length, 4);
      expect(copy.rounds.length, 2);
      expect(copy.matchById(m.id)!.proposed.length, 3);
      expect(copy.matchById(m.id)!.proposerId, m.homeId);
    });
  });

  test('Tema, renk, yazı ölçeği, köşe stili ve dil tercihleri yeniden başlatmada korunur', () async {
    SharedPreferences.setMockInitialValues({});
    final c1 = ProviderContainer();
    c1.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
    c1.read(appearanceProvider.notifier).setSeedColor(const Color(0xFF4B547D));
    c1.read(appearanceProvider.notifier).setTextScale(1.15);
    c1.read(appearanceProvider.notifier).setUiStyle(AppUiStyle.rounded);
    c1.read(localeProvider.notifier).setLanguage('en');
    await Future<void>.delayed(const Duration(milliseconds: 50));
    c1.dispose();

    final loaded = await loadSavedAppearancePrefs();
    expect(loaded.themeMode, ThemeMode.dark);
    expect(loaded.appearance.seedColor.toARGB32(), const Color(0xFF4B547D).toARGB32());
    expect(loaded.appearance.textScale, 1.15);
    expect(loaded.appearance.uiStyle, AppUiStyle.rounded);
    expect(loaded.locale.languageCode, 'en');
  });

  testWidgets('Yarışma Arenası eFootball kartını kontenjan ve ödül bilgisiyle gösterir, kurallar açılır', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(ProviderScope(
      overrides: [meProvider.overrideWithValue(DemoBackend.instance.studentProfile)],
      child: const MaterialApp(home: CompetitionsScreen()),
    ));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('YARIŞMA ARENASI'), findsOneWidget);
    expect(find.text('eFootball Mobile Turnuvası'), findsOneWidget);
    expect(find.text('Kahoot Bilgi Yarışması'), findsNothing);
    expect(find.text('Clash Royale Turnuvası'), findsOneWidget);
    expect(find.text('PES Mobile Turnuvası'), findsNothing);
    expect(find.textContaining('🥇 2.000 ₺'), findsOneWidget);
    expect(find.text('ÜCRETSİZ'), findsWidgets);
    expect(find.textContaining('/ 64'), findsOneWidget);
    expect(find.text('Kontenjan dolunca eşleşmeler başlayacaktır.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.info_outline_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('TURNUVA KURALLARI'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Turnuva detayına gir: yıldırım ikonu ve çift BAŞVUR yok, tek BAŞVUR ile kayıt olup geri dönülür
    await tester.tap(find.text('eFootball Mobile Turnuvası'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bolt_rounded), findsNothing);
    expect(find.text('BAŞVUR'), findsOneWidget);

    await tester.tap(find.text('BAŞVUR'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'EfPlayer44');
    final check = find.text('Kuralları okudum ve kabul ediyorum');
    final sheetScroll = find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).last;
    await tester.scrollUntilVisible(check, 220, scrollable: sheetScroll);
    await tester.pumpAndSettle();
    await tester.tap(check);
    await tester.pumpAndSettle();
    final submitApply = find.text('BAŞVUR').last;
    await tester.ensureVisible(submitApply);
    await tester.pumpAndSettle();
    await tester.tap(submitApply);
    await tester.pumpAndSettle();

    expect(find.text('BAŞVURUN ALINDI'), findsOneWidget);
    expect(find.textContaining('EfPlayer44'), findsOneWidget);

    // Öğrenci ekranında test butonları yer almaz; canlı akışta eşleşme beklenir
    expect(find.textContaining('Test:'), findsNothing);
    await tester.tap(find.text('MAÇIM'));
    await tester.pumpAndSettle();
    expect(find.text('Eşleşmeni bekliyorsun'), findsOneWidget);
    expect(find.textContaining('Test:'), findsNothing);

    await tester.tap(find.byTooltip('Geri'));
    await tester.pumpAndSettle();
    expect(find.text('BAŞVURDUN'), findsOneWidget);
  });

  testWidgets('Admin eFootball paneli ayarlar, katılımcılar, zıt sonuçlar ve şikayetleri yönetir', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer(
      overrides: [meProvider.overrideWithValue(DemoBackend.instance.adminProfile)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(efootballProvider.notifier);
    notifier.register(userId: 'u1', name: 'Ali Yılmaz', gamerTag: 'AliPes44');
    notifier.register(userId: 'u2', name: 'Veli Demir', gamerTag: 'VeliEF01');
    notifier.startBracket();
    final t0 = container.read(efootballProvider);
    final m = t0.rounds.first.first;
    final agreed = DateTime.now().subtract(const Duration(minutes: 15));
    notifier.debugSetAgreed(m.id, agreed);
    notifier.vote(m.id, 'u1', 'u1');
    notifier.vote(m.id, 'u2', 'u2');
    notifier.report(m.id, 'u1', reason: 'Farklı kullanıcı adı', note: 'Rakip başka hesapla girdi.');

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: AdminEfootballScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Ayarlar sekmesi: İlk 2 ödül ve kontenjan güncelleme
    expect(find.text('eFootball Turnuva Yönetimi'), findsOneWidget);
    await tester.ensureVisible(find.text('32 Kişi'));
    await tester.tap(find.text('32 Kişi'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('İlk 2'));
    await tester.tap(find.text('İlk 2'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ayarları Kaydet'));
    await tester.tap(find.text('Ayarları Kaydet'));
    await tester.pumpAndSettle();
    expect(container.read(efootballProvider).prizePlaces, 2);
    expect(container.read(efootballProvider).capacity, 32);

    // Katılımcılar sekmesi: normal ad ve eFootball kullanıcı adı
    await tester.tap(find.text('Katılımcılar (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Ali Yılmaz'), findsOneWidget);
    expect(find.text('eFootball: AliPes44'), findsOneWidget);
    expect(find.text('Veli Demir'), findsOneWidget);

    // Zıt Sonuçlar sekmesi
    await tester.tap(find.text('Zıt Sonuçlar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ali Yılmaz (@AliPes44)'), findsOneWidget);
    expect(find.textContaining('Veli Demir (@VeliEF01)'), findsOneWidget);

    // Şikayetler sekmesi
    await tester.tap(find.text('Şikayetler'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Şikayet Eden: Ali Yılmaz (@AliPes44)'), findsOneWidget);
    expect(find.textContaining('Şikayet Edilen: Veli Demir (@VeliEF01)'), findsOneWidget);
    expect(find.textContaining('Farklı kullanıcı adı'), findsOneWidget);
  });

  test('Maçtan çekilince rakip hükmen kazanır ve üst tura çıkar', () {
    final t = _started(4, capacity: 4);
    final m = t.rounds.first.first;
    final home = m.homeId!;
    final away = m.awayId!;
    expect(t.withdrawFromMatch(m.id, home), isNull);
    expect(m.winnerId, away);
    expect(t.isEliminated(home), isTrue);
    expect(t.rounds[1].first.involves(away), isTrue);
  });

  test('Sonraki tur önceki tur bitmeden başlatılamaz, bitince aynı gün başlar', () {
    final t = _started(4, capacity: 4);
    expect(t.matchDay(0), DateTime.parse(t.startDayIso));
    expect(t.isRoundStarted(0), isTrue);
    expect(t.isRoundStarted(1), isFalse);
    expect(t.canStartRound(1), isFalse);
    expect(t.startNextRound(1), isNotNull);

    // 1. tur maçlarını sonuçlandır
    for (final m in t.rounds[0]) {
      expect(t.staffResolve(m.id, m.homeId!), isNull);
    }
    expect(t.canStartRound(1), isTrue);
    final round2Now = DateTime(2026, 12, 30, 0, 25);
    expect(t.startNextRound(1, now: round2Now), isNull);
    expect(t.isRoundStarted(1), isTrue);
    expect(t.matchDay(1), DateTime(2026, 12, 30));
  });

  test('Geçersiz oda kodu itirazı SS zorunlu kılar ve maçı itiraza düşürür', () {
    final t = _started(4, capacity: 4);
    final m = t.rounds[0][0];
    final agreed = t.slotsFor(0)[0];
    expect(t.proposeTimes(m.id, m.homeId!, [t.slotsFor(0)[0], t.slotsFor(0)[1], t.slotsFor(0)[2]]), isNull);
    expect(t.acceptTime(m.id, m.awayId!, agreed), isNull);
    expect(t.setRoomCode(m.id, m.homeId!, '12345678', now: agreed), isNull);

    expect(t.disputeInvalidRoom(m.id, m.awayId!, screenshotUrl: ''), isNotNull);
    expect(t.disputeInvalidRoom(m.id, m.awayId!, screenshotUrl: 'https://example.com/ss.png'), isNull);
    expect(m.dispute, isTrue);
    expect(m.invalidRoomBy, m.awayId);
    expect(m.invalidRoomProofUrl, 'https://example.com/ss.png');
  });
}
