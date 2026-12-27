import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'chat_screens.dart';

/// Kişi satırı: ad, bölüm/sınıf, doğrulanmış işareti
class PersonRow extends StatelessWidget {
  const PersonRow({super.key, required this.profile, this.dense = false});
  final PublicProfile? profile;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    return Row(children: [
      CircleAvatar(
        radius: dense ? 14 : 18,
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        child: Text((p?.name ?? '?')[0].toUpperCase(), style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800)),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(child: Text(p?.name ?? 'Öğrenci', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
            if (p?.isVerified == true) ...[const SizedBox(width: 4), const VerifiedBadge()],
          ]),
          if ((p?.subtitle ?? '').isNotEmpty) Text(p!.subtitle, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: mutedTextColor(context))),
        ]),
      ),
    ]);
  }
}

String dormName(Map<String, Dormitory> m, String id) => m[id]?.name ?? '—';

/// Sohbeti bul (kind + ref) ve aç
Future<void> openChatByRef(BuildContext context, WidgetRef ref, String kind, String refId) async {
  try {
    final id = await ref.read(communityRepoProvider).conversationByRef(kind, refId);
    if (!context.mounted) return;
    if (id == null) return toast(context, 'Sohbet henüz açılmadı.', error: true);
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: id)));
  } catch (e) {
    if (context.mounted) toast(context, errorMessage(e), error: true);
  }
}

void openChat(BuildContext context, String conversationId, {String? title}) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conversationId: conversationId, title: title)));

/// İlan / kullanıcı şikayeti
Future<void> reportDialog(BuildContext context, WidgetRef ref, String targetType, String targetId) async {
  final c = TextEditingController();
  final reason = await showDialog<String>(
    context: context,
    builder: (d) => AlertDialog(
      title: const Text('Şikayet et'),
      content: TextField(controller: c, maxLines: 3, decoration: const InputDecoration(hintText: 'Sebebi kısaca yazın')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('Vazgeç')),
        FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Gönder')),
      ],
    ),
  );
  c.dispose();
  if (reason == null || reason.isEmpty || !context.mounted) return;
  await run(context, () => ref.read(communityRepoProvider).report(targetType, targetId, reason), success: 'Şikayetin moderatöre iletildi');
}

/// Kullanıcıyı engelleme onayı ve işlemi
Future<bool> blockUserDialog(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  String? displayName,
}) async {
  final who = (displayName ?? '').trim().isNotEmpty ? displayName!.trim() : 'Bu kullanıcıyı';
  final ok = await confirm(
    context,
    '$who engellemek istiyor musun?',
    body: 'Engellediğin kişinin mesajları, ilanları ve yorumları artık sana gösterilmeyecek ve sana mesaj atamayacak.',
    ok: 'Engelle',
  );
  if (!ok || !context.mounted) return false;
  final done = await run(
    context,
    () => ref.read(communityRepoProvider).blockUser(userId),
    success: 'Kullanıcı engellendi',
  );
  if (done) ref.invalidate(blockedUserIdsProvider);
  return done;
}
