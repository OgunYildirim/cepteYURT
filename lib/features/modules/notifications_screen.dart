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
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) ref.read(coreRepoProvider).markAllRead();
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
        'admin_reply' || 'ticket' || 'staff_ticket' => Icons.reply_rounded,
        'swap' => Icons.swap_horiz_rounded,
        'laundry' => Icons.local_laundry_service_outlined,
        'post' => Icons.groups_outlined,
        'reminder' => Icons.alarm_outlined,
        _ => Icons.notifications_outlined,
      };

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
                                leading: CircleAvatar(
                                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                                  child: Icon(_icon(n.type), color: AppColors.primary),
                                ),
                                title: Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w800)),
                                subtitle: n.body == null ? null : Text(n.body!, maxLines: 2, overflow: TextOverflow.ellipsis),
                                trailing: Text(timeAgo(n.createdAt), style: TextStyle(fontSize: 11, color: muted)),
                              );
                            },
                          ),
                        ),
                ),
        ),
      ]),
    );
  }
}
