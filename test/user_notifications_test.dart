import 'package:flutter_test/flutter_test.dart';

import 'package:malatya_yurt/core/core.dart';
import 'package:malatya_yurt/core/notification_service.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/repos.dart';
import 'package:malatya_yurt/models/models.dart';

void main() {
  test('Bildirim tipleri doğru başlık ön ekiyle biçimlenir', () {
    final cases = <String, String>{
      'announcement': '📣 Duyuru',
      'admin_broadcast': '📣 Duyuru',
      'admin_reply': '💬 Talep Yanıtı',
      'admin_report': '🚨 Yeni Şikayet',
      'ticket': '🛠️ Talep Güncellemesi',
      'swap': '🔄 Becayiş',
      'laundry': '🧺 Çamaşırhane',
      'meal': '🍽️ Yemek Menüsü',
      'message': '💬 Yeni Mesaj',
      'post': '📌 Topluluk İlanı',
      'forum': '💬 Forum',
      'trust': '🛡️ Güven Skoru',
      'competition': '🏆 Yarışma Odası',
    };

    for (final entry in cases.entries) {
      final n = AppNotification(
        id: 'n-${entry.key}',
        type: entry.key,
        title: 'Test Başlık',
        body: 'Test içerik',
        data: const {},
        isRead: false,
        createdAt: DateTime(2026, 12, 26),
      );
      final formatted = LocalNotificationService.formatAppNotification(n);
      expect(formatted.title, '${entry.value} • Test Başlık');
      expect(formatted.body, 'Test içerik');
    }
  });

  test('Forum yorumu beğeni ekleme ve geri alma doğru çalışır', () async {
    final db = DemoBackend.instance;
    db.currentRole = UserRole.student;
    final repo = CommunityRepo(null, db);
    final topics = await repo.forumTopics();
    expect(topics, isNotEmpty);
    final topic = topics.first;

    final before = await repo.forumComments(topic.id);
    expect(before, isNotEmpty);
    final target = before.first;
    final initialCount = target.likeCount;

    final liked = await repo.toggleForumCommentLike(target.id);
    expect(liked, true);
    final afterLike = (await repo.forumComments(topic.id)).firstWhere((c) => c.id == target.id);
    expect(afterLike.likedByMe, true);
    expect(afterLike.likeCount, initialCount + 1);

    final unliked = await repo.toggleForumCommentLike(target.id);
    expect(unliked, false);
    final afterUnlike = (await repo.forumComments(topic.id)).firstWhere((c) => c.id == target.id);
    expect(afterUnlike.likedByMe, false);
    expect(afterUnlike.likeCount, initialCount);
  });

  test('Bildirim tekil okundu, tümünü okundu ve tekil/toplu silme çalışır', () async {
    final db = DemoBackend.instance;
    db.currentRole = UserRole.student;
    final core = CoreRepo(null, db);

    final initial = await core.notifications();
    expect(initial.length, greaterThanOrEqualTo(2));
    final firstId = initial.first.id;

    await core.markNotificationRead(firstId);
    final afterSingleRead = await core.notifications();
    expect(afterSingleRead.firstWhere((n) => n.id == firstId).isRead, true);

    await core.markAllRead();
    final afterAllRead = await core.notifications();
    expect(afterAllRead.every((n) => n.isRead), true);

    await core.deleteNotification(firstId);
    final afterSingleDelete = await core.notifications();
    expect(afterSingleDelete.any((n) => n.id == firstId), false);

    await core.deleteAllNotifications();
    expect(await core.notifications(), isEmpty);
  });

  test('Yurt değişikliği talebi aynı cinsiyet kuralını korur ve admin onayıyla yurdu günceller', () async {
    final db = DemoBackend.instance;
    db.currentRole = UserRole.student;
    db.dormChangeRequests.clear();
    final core = CoreRepo(null, db);

    final myDorm = db.dorms.firstWhere((d) => d.id == db.currentProfile.dormitoryId);
    final oppositeDorm = db.dorms.firstWhere((d) => d.type != myDorm.type);
    final sameTypeDorm = db.dorms.firstWhere((d) => d.type == myDorm.type && d.id != myDorm.id);

    // Karşı cinsiyet yurduna talep reddedilmeli
    await expectLater(
      core.submitDormChangeRequest(requestedDormId: oppositeDorm.id, reason: 'Karşı yurt denemesi'),
      throwsException,
    );

    // Aynı tür yurda talep açılabilmeli
    await core.submitDormChangeRequest(requestedDormId: sameTypeDorm.id, reason: 'Nakil nedeniyle yurt değişimi');
    final mine = await core.myDormChangeRequests();
    expect(mine.length, 1);
    expect(mine.first.isPending, true);

    // Bekleyen talep varken ikinci talep engellenmeli
    await expectLater(
      core.submitDormChangeRequest(requestedDormId: sameTypeDorm.id, reason: 'Tekrar talep'),
      throwsException,
    );

    // Admin onaylayınca öğrencinin yurdu güncellenmeli
    await core.resolveDormChangeRequest(requestId: mine.first.id, approve: true);
    expect(db.currentProfile.dormitoryId, sameTypeDorm.id);
    final after = await core.myDormChangeRequests();
    expect(after.first.isApproved, true);
  });

  test('Liyakat puanı admin kararıyla dinamik düşer, <=50 okuyucu moduna geçer ve hata geri alınabilir', () async {
    final db = DemoBackend.instance;
    final core = CoreRepo(null, db);
    final uid = db.currentProfile.id;

    expect(db.currentProfile.trustScore, 100);
    expect(isTrustRestricted(db.currentProfile.trustScore), isFalse);

    // Admin kararıyla -50 düşüş -> 50 (Okuyucu Modu)
    final s1 = await core.adminAdjustTrustScore(
      userId: uid,
      delta: -50,
      reason: 'Asılsız eFootball şikayeti',
      sourceType: 'efootball_false_report',
    );
    expect(s1, 50);
    expect(db.currentProfile.trustScore, 50);
    expect(isTrustRestricted(db.currentProfile.trustScore), isTrue);

    final logs = await core.trustScoreLogs(userId: uid);
    expect(logs.first.delta, -50);
    expect(logs.first.reason, 'Asılsız eFootball şikayeti');

    // Admin yanlış kararı geri alınca puan tekrar 100'e döner
    final s2 = await core.adminRevertTrustScoreLog(logs.first.id);
    expect(s2, 100);
    expect(db.currentProfile.trustScore, 100);
    expect(isTrustRestricted(db.currentProfile.trustScore), isFalse);
  });
}
