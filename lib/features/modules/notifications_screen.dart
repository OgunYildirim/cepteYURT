import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../core/notification_service.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

const _kTimersKey = 'student_timers_v1';

class _StudentTimer {
  const _StudentTimer({
    required this.id,
    required this.title,
    required this.fireAtIso,
  });

  final int id;
  final String title;
  final String fireAtIso;

  DateTime get fireAt => DateTime.tryParse(fireAtIso) ?? DateTime.now();

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'fireAtIso': fireAtIso};

  factory _StudentTimer.fromJson(Map<String, dynamic> m) => _StudentTimer(
        id: (m['id'] as num).toInt(),
        title: (m['title'] as String?) ?? 'Hatırlatıcı',
        fireAtIso: (m['fireAtIso'] as String?) ?? DateTime.now().toIso8601String(),
      );
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _showTimers = false;
  List<_StudentTimer> _timers = [];
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _loadTimers();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _showTimers) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _loadTimers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kTimersKey);
      if (raw != null && raw.isNotEmpty) {
        final now = DateTime.now();
        final list = (jsonDecode(raw) as List)
            .cast<Map<String, dynamic>>()
            .map(_StudentTimer.fromJson)
            .where((t) => t.fireAt.isAfter(now))
            .toList();
        if (mounted) setState(() => _timers = list);
      }
    } catch (_) {}
  }

  Future<void> _saveTimers(List<_StudentTimer> next) async {
    setState(() => _timers = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kTimersKey, jsonEncode([for (final t in next) t.toJson()]));
    } catch (_) {}
  }

  Future<void> _addTimerDialog() async {
    final titleCtrl = TextEditingController(text: 'Yurt Giriş Saati Hatırlatıcısı');
    int? delayMins = 15;
    TimeOfDay? pickedTime;

    final created = await showModalBottomSheet<_StudentTimer>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) {
          final bottom = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Zamanlayıcı / Alarm Kur', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Hatırlatıcı Başlığı', prefixIcon: Icon(Icons.alarm_outlined)),
              ),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in [5, 15, 30, 60])
                  ChoiceChip(
                    label: Text(m == 60 ? '1 saat' : '$m dk'),
                    selected: pickedTime == null && delayMins == m,
                    onSelected: (_) => setSt(() {
                      delayMins = m;
                      pickedTime = null;
                    }),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.schedule, size: 16),
                  label: Text(pickedTime == null ? 'Saat Seç' : pickedTime!.format(ctx)),
                  onPressed: () async {
                    final t = await showTimePicker(context: ctx, initialTime: const TimeOfDay(hour: 22, minute: 45));
                    if (t != null) setSt(() => pickedTime = t);
                  },
                ),
              ]),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) return;
                  final now = DateTime.now();
                  late DateTime fireAt;
                  if (pickedTime != null) {
                    fireAt = DateTime(now.year, now.month, now.day, pickedTime!.hour, pickedTime!.minute);
                    if (!fireAt.isAfter(now)) fireAt = fireAt.add(const Duration(days: 1));
                  } else {
                    fireAt = now.add(Duration(minutes: delayMins ?? 15));
                  }
                  Navigator.pop(
                    ctx,
                    _StudentTimer(
                      id: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
                      title: title,
                      fireAtIso: fireAt.toIso8601String(),
                    ),
                  );
                },
                icon: const Icon(Icons.alarm_add_rounded),
                label: const Text('Alarmı Kur'),
              ),
            ]),
          );
        },
      ),
    );
    titleCtrl.dispose();
    if (created == null) return;
    await LocalNotificationService.schedule(
      id: created.id,
      title: '⏰ ${created.title}',
      body: 'Kurduğun zamanlayıcı çalıyor.',
      scheduledAt: created.fireAt,
      isAlarm: true,
    );
    await _saveTimers([created, ..._timers]);
    if (mounted) toast(context, 'Alarm kuruldu!');
  }

  IconData _icon(String type) => switch (type) {
        'announcement' || 'admin_broadcast' => Icons.campaign_outlined,
        'admin_reply' || 'ticket' || 'staff_ticket' => Icons.support_agent_rounded,
        'admin_report' => Icons.report_gmailerrorred_rounded,
        'swap' => Icons.swap_horiz_rounded,
        'laundry' => Icons.local_laundry_service_outlined,
        'meal' => Icons.restaurant_menu_rounded,
        'message' => Icons.chat_bubble_outline_rounded,
        'post' => Icons.groups_outlined,
        'forum' => Icons.forum_outlined,
        'competition' => Icons.emoji_events_outlined,
        'trust' => Icons.shield_outlined,
        'reminder' => Icons.alarm_outlined,
        _ => Icons.notifications_outlined,
      };

  Color _accentFor(String type) => switch (type) {
        'announcement' || 'admin_broadcast' => AppColors.primary,
        'admin_report' || 'trust' => AppColors.danger,
        'competition' => AppColors.apricot,
        'meal' || 'laundry' => AppColors.success,
        'forum' || 'message' || 'post' => AppColors.community,
        _ => AppColors.info,
      };

  String _typeLabel(String type) => switch (type) {
        'announcement' || 'admin_broadcast' => 'Duyuru',
        'admin_reply' || 'ticket' || 'staff_ticket' => 'Talep',
        'admin_report' => 'Şikayet',
        'swap' => 'Becayiş',
        'laundry' => 'Çamaşırhane',
        'meal' => 'Yemek Menüsü',
        'message' => 'Mesaj',
        'post' => 'Mezat / İlan',
        'forum' => 'Forum',
        'competition' => 'Yarışma',
        'trust' => 'Güven Skoru',
        'reminder' => 'Hatırlatıcı',
        _ => 'Bildirim',
      };

  Future<void> _openNotificationDetail(AppNotification n) async {
    if (!n.isRead) {
      await ref.read(coreRepoProvider).markNotificationRead(n.id);
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadProvider);
    }
    if (!mounted) return;
    final accent = _accentFor(n.type);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              CircleAvatar(
                backgroundColor: accent.withValues(alpha: 0.14),
                child: Icon(_icon(n.type), color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    _typeLabel(n.type).toUpperCase(),
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent, letterSpacing: 0.6),
                  ),
                  Text(
                    timeAgo(n.createdAt),
                    style: TextStyle(fontSize: 11.5, color: mutedTextColor(ctx)),
                  ),
                ]),
              ),
              IconButton(
                tooltip: 'Bildirimi Sil',
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _deleteSingle(n.id);
                },
              ),
            ]),
            const SizedBox(height: 14),
            Text(n.title, style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            if ((n.body ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(n.body!.trim(), style: const TextStyle(fontSize: 14, height: 1.45)),
            ],
            const SizedBox(height: 18),
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tamam'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSingle(String id) async {
    await ref.read(coreRepoProvider).deleteNotification(id);
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadProvider);
    if (mounted) toast(context, 'Bildirim silindi.');
  }

  Future<void> _markAllAsRead() async {
    await ref.read(coreRepoProvider).markAllRead();
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadProvider);
    if (mounted) toast(context, 'Tüm bildirimler okundu olarak işaretlendi.');
  }

  Future<void> _clearNotifications({required bool onlyRead}) async {
    final ok = await confirm(
      context,
      onlyRead
          ? 'Okunmuş tüm bildirimler silinsin mi?'
          : 'Tüm bildirimlerin kalıcı olarak silinsin mi?',
      ok: 'Sil',
    );
    if (!ok || !mounted) return;
    if (onlyRead) {
      await ref.read(coreRepoProvider).deleteReadNotifications();
    } else {
      await ref.read(coreRepoProvider).deleteAllNotifications();
    }
    ref.invalidate(notificationsProvider);
    ref.invalidate(unreadProvider);
    if (mounted) toast(context, onlyRead ? 'Okunan bildirimler temizlendi.' : 'Tüm bildirimler silindi.');
  }

  @override
  Widget build(BuildContext context) {
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final muted = mutedTextColor(context);
    final activeTimers = _timers.where((t) => t.fireAt.isAfter(DateTime.now())).toList();

    return Scaffold(
      floatingActionButton: _showTimers
          ? FloatingActionButton.extended(
              onPressed: _addTimerDialog,
              icon: const Icon(Icons.alarm_add_rounded),
              label: const Text('Alarm Kur'),
            )
          : null,
      body: Column(children: [
        AuraModuleHeader(
          title: 'Bildirimler & Alarmlar',
          style: AuraStyle.centerArch,
          seedColor: seedColor,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: SegmentedButton<bool>(
            segments: [
              const ButtonSegment(value: false, icon: Icon(Icons.notifications_outlined, size: 18), label: Text('Bildirimler')),
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.alarm_outlined, size: 18),
                label: Text('Zamanlayıcı (${activeTimers.length})'),
              ),
            ],
            selected: {_showTimers},
            onSelectionChanged: (s) => setState(() => _showTimers = s.first),
          ),
        ),
        Expanded(
          child: _showTimers
              ? (activeTimers.isEmpty
                  ? EmptyState(
                      message: 'Kurulu zamanlayıcı veya alarmın yok.\nÇamaşırhane, yemek veya yurt giriş saati için alarm kurabilirsin.',
                      icon: Icons.alarm_off_outlined,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 84),
                      itemCount: activeTimers.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final t = activeTimers[i];
                        final rem = t.fireAt.difference(DateTime.now());
                        return AuraCard(
                          tint: AppColors.apricot,
                          variant: i,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.apricot.withValues(alpha: 0.14),
                                child: const Icon(Icons.alarm_on_rounded, color: AppColors.apricot),
                              ),
                              title: Text(t.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                              subtitle: Text(
                                'Kalan: ${fmtDuration(rem.isNegative ? Duration.zero : rem)}',
                                style: TextStyle(color: muted, fontWeight: FontWeight.w600),
                              ),
                              trailing: IconButton(
                                tooltip: 'İptal Et',
                                icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                onPressed: () async {
                                  await LocalNotificationService.cancel(t.id);
                                  await _saveTimers(_timers.where((x) => x.id != t.id).toList());
                                },
                              ),
                            ),
                          ),
                        );
                      },
                    ))
              : AsyncView<List<AppNotification>>(
                  value: ref.watch(notificationsProvider),
                  onRetry: () => ref.invalidate(notificationsProvider),
                  builder: (list) {
                    if (list.isEmpty) {
                      return const EmptyState(message: 'Bildirimin yok.', icon: Icons.notifications_none);
                    }
                    final unreadCount = list.where((n) => !n.isRead).length;
                    final hasRead = list.any((n) => n.isRead);
                    return Column(children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 12, 6),
                        child: Row(children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (unreadCount > 0 ? seedColor : muted).withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              unreadCount > 0 ? '$unreadCount okunmamış' : 'Hepsi okundu',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: unreadCount > 0 ? seedColor : muted,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (unreadCount > 0)
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                              ),
                              onPressed: _markAllAsRead,
                              icon: const Icon(Icons.done_all_rounded, size: 17),
                              label: const Text('Tümünü Okundu', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                          PopupMenuButton<String>(
                            tooltip: 'Bildirimleri Temizle',
                            icon: const Icon(Icons.more_vert_rounded, size: 20),
                            onSelected: (v) {
                              if (v == 'read') _clearNotifications(onlyRead: true);
                              if (v == 'all') _clearNotifications(onlyRead: false);
                            },
                            itemBuilder: (_) => [
                              if (hasRead)
                                const PopupMenuItem(
                                  value: 'read',
                                  child: Row(children: [
                                    Icon(Icons.cleaning_services_outlined, size: 18),
                                    SizedBox(width: 8),
                                    Text('Okunanları Sil'),
                                  ]),
                                ),
                              const PopupMenuItem(
                                value: 'all',
                                child: Row(children: [
                                  Icon(Icons.delete_sweep_outlined, size: 18, color: AppColors.danger),
                                  SizedBox(width: 8),
                                  Text('Tümünü Sil', style: TextStyle(color: AppColors.danger)),
                                ]),
                              ),
                            ],
                          ),
                        ]),
                      ),
                      Expanded(
                        child: RefreshIndicator(
                          onRefresh: () async => ref.invalidate(notificationsProvider),
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: list.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (_, i) {
                              final n = list[i];
                              final accent = _accentFor(n.type);
                              return Dismissible(
                                key: ValueKey('notif-${n.id}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  decoration: BoxDecoration(
                                    color: AppColors.danger,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                                ),
                                onDismissed: (_) => _deleteSingle(n.id),
                                child: AuraCard(
                                  tint: n.isRead ? AppColors.neutral : accent,
                                  variant: i,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => _openNotificationDetail(n),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(12, 16, 8, 12),
                                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        CircleAvatar(
                                          radius: 20,
                                          backgroundColor: accent.withValues(alpha: n.isRead ? 0.10 : 0.16),
                                          child: Icon(_icon(n.type), color: accent, size: 20),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                            Row(children: [
                                              if (!n.isRead) ...[
                                                Container(
                                                  width: 7,
                                                  height: 7,
                                                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                                                ),
                                                const SizedBox(width: 6),
                                              ],
                                              Expanded(
                                                child: Text(
                                                  n.title,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: n.isRead ? FontWeight.w600 : FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                timeAgo(n.createdAt),
                                                style: TextStyle(fontSize: 11, color: muted),
                                              ),
                                            ]),
                                            if ((n.body ?? '').trim().isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                n.body!.trim(),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
                                              ),
                                            ],
                                          ]),
                                        ),
                                        IconButton(
                                          visualDensity: VisualDensity.compact,
                                          tooltip: 'Sil',
                                          icon: Icon(Icons.delete_outline_rounded, size: 18, color: muted),
                                          onPressed: () => _deleteSingle(n.id),
                                        ),
                                      ]),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ]);
                  },
                ),
        ),
      ]),
    );
  }
}
