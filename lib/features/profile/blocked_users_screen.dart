import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../modules/shared.dart';

/// Sol Drawer menüsünden açılan **Engellenen Kullanıcılar** ekranı:
/// Engellenen kişiyi görme, kanıt/SS ile **Şikayet Et** ve **Engeli Kaldır** aksiyonları.
class BlockedUsersScreen extends ConsumerWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedAsync = ref.watch(blockedUserIdsProvider);
    final blocked = blockedAsync.value ?? const <String>{};
    final ids = blocked.toList();
    final names = ref.watch(profilesByIdsProvider(idsKey(ids))).value ?? const {};
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final muted = mutedTextColor(context);

    return Scaffold(
      body: Column(
        children: [
          AuraModuleHeader(
            title: AppI18n.t(context, 'Engellenen Kullanıcılar', 'Blocked Users'),
            subtitle: AppI18n.t(
              context,
              'Engellediğin kişiler seninle iletişime geçemez',
              'Blocked users cannot contact you',
            ),
            style: AuraStyle.leftSweep,
            seedColor: seedColor,
          ),
          Expanded(
            child: blockedAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(errorMessage(e), textAlign: TextAlign.center),
                ),
              ),
              data: (_) {
                if (ids.isEmpty) {
                  return EmptyState(
                    icon: Icons.verified_user_outlined,
                    message: AppI18n.t(
                      context,
                      'Engellenen kullanıcı yok. Sohbet veya ilanlardan engellediğin kişiler burada listelenir.',
                      'No blocked users. Users you block from chats or listings appear here.',
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: ids.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    final id = ids[i];
                    final name = names[id]?.name ?? AppI18n.t(context, 'Öğrenci', 'Student');
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.danger.withValues(alpha: 0.12),
                              child: const Icon(Icons.person_off_outlined, size: 20, color: AppColors.danger),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                                  const SizedBox(height: 2),
                                  Text(
                                    AppI18n.t(context, 'Engelli kullanıcı', 'Blocked user'),
                                    style: TextStyle(fontSize: 12, color: muted),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: AppI18n.t(context, 'Şikayet Et', 'Report'),
                              icon: const Icon(Icons.flag_outlined, color: AppColors.danger),
                              onPressed: () => reportDialog(ctx, ref, 'user', id),
                            ),
                            TextButton.icon(
                              onPressed: () async {
                                if (await run(
                                  ctx,
                                  () => ref.read(communityRepoProvider).unblockUser(id),
                                  success: AppI18n.t(context, 'Engel kaldırıldı', 'User unblocked'),
                                )) {
                                  ref.invalidate(blockedUserIdsProvider);
                                }
                              },
                              icon: const Icon(Icons.lock_open_rounded, size: 17),
                              label: Text(AppI18n.t(context, 'Engeli Kaldır', 'Unblock')),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
