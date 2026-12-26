import 'package:flutter_test/flutter_test.dart';

import 'package:malatya_yurt/core/notification_service.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/repos.dart';
import 'package:malatya_yurt/models/models.dart';

void main() {
  test('Bildirim tipleri doğru başlık ön ekiyle biçimlenir', () {
    final cases = <String, String>{
      'announcement': '📣 Yönetim Duyurusu',
      'admin_broadcast': '📣 Yönetim Duyurusu',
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
}
