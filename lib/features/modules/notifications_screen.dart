import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Ekran açılınca okundu işaretle (liste ilk yüklemesi okunmamış durumunu gösterir)
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) ref.read(coreRepoProvider).markAllRead();
    });
  }

  IconData _icon(String type) => switch (type) {
        'announcement' => Icons.campaign_outlined,
        'ticket' || 'staff_ticket' => Icons.build_circle_outlined,
        'swap' => Icons.swap_horiz_rounded,
        'laundry' => Icons.local_laundry_service_outlined,
        'post' => Icons.groups_outlined,
        _ => Icons.notifications_outlined,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Column(children: [
          AuraModuleHeader(
            title: 'Bildirimler',
            style: AuraStyle.centerArch,
            seedColor: ref.watch(appearanceProvider).seedColor,
          ),
          Expanded(
            child: AsyncView<List<AppNotification>>(
          value: ref.watch(notificationsProvider),
          onRetry: () => ref.invalidate(notificationsProvider),
          builder: (list) => list.isEmpty
              ? const EmptyState(message: 'Bildirimin yok.', icon: Icons.notifications_none)
              : RefreshIndicator(
                  onRefresh: () async => ref.invalidate(notificationsProvider),
                  child: ListView.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final n = list[i];
                      return ListTile(
                        tileColor: n.isRead ? null : AppColors.primary.withValues(alpha: 0.06),
                        leading: CircleAvatar(backgroundColor: AppColors.primary.withValues(alpha: 0.12), child: Icon(_icon(n.type), color: AppColors.primary)),
                        title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w800)),
                        subtitle: n.body == null ? null : Text(n.body!, maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: Text(timeAgo(n.createdAt), style: const TextStyle(fontSize: 11, color: Colors.black54)),
                      );
                    },
                  ),
                ),
        ),
          ),
        ]),
      );
}
