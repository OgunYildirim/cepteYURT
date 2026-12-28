import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../data/repos.dart';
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

/// İlan / kullanıcı şikayeti (sebep + isteğe bağlı ekran görüntüsü)
Future<void> reportDialog(BuildContext context, WidgetRef ref, String targetType, String targetId) async {
  final c = TextEditingController();
  PickedImage? screenshot;
  bool busy = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) {
        final bottom = MediaQuery.of(ctx).viewInsets.bottom;
        final scheme = Theme.of(ctx).colorScheme;
        final muted = mutedTextColor(ctx);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const Icon(Icons.flag_rounded, color: AppColors.danger, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    AppI18n.t(ctx, 'Şikayet Et', 'Report'),
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ]),
                const SizedBox(height: 12),
                TextField(
                  controller: c,
                  maxLines: 3,
                  minLines: 2,
                  maxLength: 300,
                  decoration: InputDecoration(
                    labelText: AppI18n.t(ctx, 'Şikayet Sebebi', 'Reason'),
                    hintText: AppI18n.t(ctx, 'Sebebi kısaca yazın...', 'Briefly describe the reason...'),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 10),
                if (screenshot != null) ...[
                  Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.memory(
                          screenshot!.bytes,
                          height: 140,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: CircleAvatar(
                          radius: 15,
                          backgroundColor: Colors.black.withValues(alpha: 0.65),
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            iconSize: 16,
                            icon: const Icon(Icons.close_rounded, color: Colors.white),
                            onPressed: () => setSt(() => screenshot = null),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ] else
                  OutlinedButton.icon(
                    onPressed: busy
                        ? null
                        : () async {
                            final picked = await pickImages(max: 1);
                            if (picked.isNotEmpty) {
                              setSt(() => screenshot = picked.first);
                            }
                          },
                    icon: const Icon(Icons.add_photo_alternate_outlined, size: 19),
                    label: Text(AppI18n.t(ctx, 'Ekran Görüntüsü (SS) Ekle (İsteğe Bağlı)', 'Add Screenshot (Optional)')),
                  ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, size: 15, color: scheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        AppI18n.t(
                          ctx,
                          'Şikayetinizin daha hızlı sonuçlanabilmesi için ekran görüntüsü (SS) yüklemeniz önerilir.',
                          'Uploading a screenshot is recommended for faster review.',
                        ),
                        style: TextStyle(fontSize: 11.5, color: muted, height: 1.35),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.apricot.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.apricot.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 16, color: AppColors.apricot),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          AppI18n.t(
                            ctx,
                            'Bilgilendirme: Asılsız veya kötü niyetli şikayetler güven skorunu düşürür.',
                            'Notice: False or abusive reports will lower your trust score.',
                          ),
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.apricot, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => Navigator.pop(ctx),
                      child: Text(AppI18n.t(ctx, 'Vazgeç', 'Cancel')),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                      onPressed: busy
                          ? null
                          : () async {
                              final reason = c.text.trim();
                              if (reason.isEmpty) {
                                toast(ctx, AppI18n.t(ctx, 'Lütfen şikayet sebebini yazın.', 'Please enter a reason.'), error: true);
                                return;
                              }
                              setSt(() => busy = true);
                              final ok = await run(
                                ctx,
                                () => ref.read(communityRepoProvider).report(
                                      targetType,
                                      targetId,
                                      reason,
                                      screenshot: screenshot,
                                    ),
                                success: AppI18n.t(ctx, 'Şikayetin moderatöre iletildi', 'Your report was submitted'),
                              );
                              if (!ctx.mounted) return;
                              setSt(() => busy = false);
                              if (ok) Navigator.pop(ctx);
                            },
                      child: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Text(AppI18n.t(ctx, 'Gönder', 'Submit')),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        );
      },
    ),
  );
  c.dispose();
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

/// Meydan ve modül ekranları için kompakt, alt barla çakışmayan aksiyon butonu
class CompactActionFab extends StatelessWidget {
  const CompactActionFab({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.add_rounded,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primary,
      elevation: 3,
      shadowColor: scheme.primary.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 17, color: scheme.onPrimary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: scheme.onPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Meydan ilan/içerik oluşturma ekranlarında gösterilen güven skoru uyarısı
class TrustScoreWarningBanner extends StatelessWidget {
  const TrustScoreWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.shield_outlined, color: AppColors.danger, size: 19),
        SizedBox(width: 10),
        Expanded(
          child: Text(
            'Güven skorunu korumaya dikkat et! Kurallara aykırı paylaşımlar puanını düşürür ve paylaşım yetkini kısıtlar.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              fontWeight: FontWeight.w700,
              color: AppColors.danger,
            ),
          ),
        ),
      ]),
    );
  }
}
