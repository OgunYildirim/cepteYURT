import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:malatya_yurt/core/core.dart';
import 'package:malatya_yurt/data/demo_backend.dart';
import 'package:malatya_yurt/data/repos.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('100-200 Eşzamanlı Kullanıcı Tutarlılık ve Performans Testleri', () {
    late DemoBackend demo;
    late CoreRepo coreRepo;
    late CommunityRepo communityRepo;

    setUp(() {
      demo = DemoBackend.instance;
      demo.blockedByUser.clear();
      coreRepo = CoreRepo(null, demo);
      communityRepo = CommunityRepo(null, demo);
    });

    test('200 eşzamanlı kullanıcı aynı çamaşır makinesini başlatmaya çalışınca yalnızca 1 kişi başarılı olur', () async {
      final dormId = demo.dorms.first.id;
      final machine = demo.machinesByDorm[dormId]!.first;
      expect(machine.status, 'bos');

      int success = 0;
      int rejected = 0;

      await Future.wait(
        List.generate(200, (i) async {
          try {
            await coreRepo.startLaundry(machine.id, 45);
            success++;
          } catch (e) {
            final msg = errorMessage(e);
            expect(msg.toLowerCase(), isNot(contains('exception')));
            rejected++;
          }
        }),
      );

      expect(success, 1);
      expect(rejected, 199);
      final updated = demo.machinesByDorm[dormId]!.firstWhere((m) => m.id == machine.id);
      expect(updated.status, 'dolu');
    });

    test('150 eşzamanlı mesaj gönderiminde mesajlar üstten alta (eskiden yeniye) sıralanır', () async {
      final convId = demo.ensureConversation(kind: 'mezat', refId: 'm-conc', title: 'Test İlanı');

      await Future.wait(
        List.generate(150, (i) async {
          demo.addSystemOrUserMessage(convId, 'user-${i % 5}', 'Mesaj #$i');
        }),
      );

      final list = await communityRepo.messages(convId).first;
      expect(list.length, greaterThanOrEqualTo(150));
      for (var i = 1; i < list.length; i++) {
        expect(
          list[i].createdAt.isBefore(list[i - 1].createdAt),
          isFalse,
          reason: 'Mesajlar kronolojik olarak eskiden yeniye (üstten alta) sıralanmalıdır.',
        );
      }
    });

    test('120 eşzamanlı yemek yorumu eklenince saat penceresi açıkken tümü tutarlı kaydedilir', () async {
      final dormId = demo.dorms.first.id;
      final lunchTime = DateTime(2026, 12, 23, 12, 30);

      await Future.wait(
        List.generate(120, (i) async {
          await coreRepo.addMealComment(
            dormId: dormId,
            kind: 'kahvalti',
            body: 'Eşzamanlı yorum $i',
            now: lunchTime,
          );
        }),
      );

      final comments = await coreRepo.mealComments(
        dormId: dormId,
        date: lunchTime,
        kind: 'kahvalti',
        now: lunchTime,
      );
      expect(comments.length, greaterThanOrEqualTo(120));
    });
  });

  group('UGC Denetimi, Engelleme, Otomatik Moderasyon ve Hesap Silme', () {
    late DemoBackend demo;
    late CoreRepo coreRepo;
    late CommunityRepo communityRepo;

    setUp(() {
      demo = DemoBackend.instance;
      demo.blockedByUser.clear();
      coreRepo = CoreRepo(null, demo);
      communityRepo = CommunityRepo(null, demo);
    });

    test('Kullanıcı engelleme 1-1 mesajlaşmayı durdurur ve engel kaldırılınca açılır', () async {
      final convId = demo.ensureConversation(kind: 'mezat', refId: 'm-blk', title: 'Kitap');
      demo.addSystemOrUserMessage(convId, 'other-student', 'Merhaba, ilan güncel mi?');

      await communityRepo.blockUser('other-student');
      final blocked = await communityRepo.blockedUserIds();
      expect(blocked, contains('other-student'));

      expect(
        () => communityRepo.sendMessage(convId, 'Merhaba'),
        throwsA(isA<Exception>()),
      );

      await communityRepo.unblockUser('other-student');
      final afterUnblock = await communityRepo.blockedUserIds();
      expect(afterUnblock, isNot(contains('other-student')));
    });

    test('3 şikayet alan içerik otomatik moderasyonla yayından kaldırılır', () async {
      final targetId = demo.mezatItems.first.id;
      await communityRepo.report('mezat_item', targetId, 'Spam 1');
      await communityRepo.report('mezat_item', targetId, 'Spam 2');
      expect(demo.mezatItems.any((m) => m.id == targetId), isTrue);

      await communityRepo.report('mezat_item', targetId, 'Spam 3');
      expect(demo.mezatItems.any((m) => m.id == targetId), isFalse);
    });

    test('Uygulama içi hesap silme kullanıcının profil ve içeriklerini kalıcı olarak temizler', () async {
      final savedUser = demo.studentProfile;
      final myId = savedUser.id;
      await communityRepo.addNote('Silinecek kişisel not');
      expect(demo.notes, isNotEmpty);

      await coreRepo.deleteAccount();

      expect(demo.managedUsers.any((u) => u.id == myId), isFalse);
      expect(demo.notes, isEmpty);
      expect(demo.forumTopics.any((t) => t.userId == myId), isFalse);
      expect(demo.mezatItems.any((m) => m.userId == myId), isFalse);

      if (!demo.managedUsers.any((u) => u.id == savedUser.id)) {
        demo.managedUsers.add(savedUser);
      }
    });
  });

  group('Canlıya Hazır Hata Mesajları (Terminal/SQL sızıntısı yok)', () {
    test('Teknik istisnalar kullanıcı dostu Türkçe mesajlara dönüştürülür', () {
      final cases = <Object>[
        const SocketException('Failed host lookup: example.supabase.co'),
        TimeoutException('Connection timed out'),
        const PostgrestException(message: 'new row violates row-level security policy for table "profiles"'),
        const PostgrestException(message: 'invalid input syntax for type uuid: "abc"'),
        const StorageException('Payload too large'),
        Exception('SocketException: errno = 111 uri=https://x.y stacktrace'),
      ];

      for (final err in cases) {
        final msg = errorMessage(err);
        final lower = msg.toLowerCase();
        expect(lower, isNot(contains('socketexception')));
        expect(lower, isNot(contains('errno =')));
        expect(lower, isNot(contains('row-level security')));
        expect(lower, isNot(contains('invalid input syntax')));
        expect(lower, isNot(contains('stacktrace')));
        expect(msg.trim(), isNotEmpty);
      }
    });
  });
}
