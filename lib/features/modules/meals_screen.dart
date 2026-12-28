import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'shared.dart';

/// İçinde bulunulan ayın tüm günlük menüleri (1. günden ay sonuna kadar)
final weekMealsProvider = FutureProvider.autoDispose.family<List<Meal>, String>((ref, dormId) {
  final now = ref.watch(mealClockProvider)();
  final first = DateTime(now.year, now.month, 1);
  final last = DateTime(now.year, now.month + 1, 0);
  return ref.watch(coreRepoProvider).meals(dormId, first, last);
});

class MealExtras {
  MealExtras(this.stats, this.myRating, this.myAttendance);
  final MealStats stats;
  final int? myRating;
  final bool? myAttendance;
}

final mealExtrasProvider = FutureProvider.autoDispose.family<MealExtras, String>((ref, mealId) async {
  final repo = ref.watch(coreRepoProvider);
  final r = await Future.wait([repo.mealStats([mealId]), repo.myRatings([mealId]), repo.myAttendance([mealId])]);
  return MealExtras((r[0] as Map<String, MealStats>)[mealId] ?? MealStats(), (r[1] as Map<String, int>)[mealId], (r[2] as Map<String, bool>)[mealId]);
});

/// 4.4 Yemek Menüsü ve Puanlama
class MealsScreen extends ConsumerWidget {
  const MealsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Column(children: [
          AuraModuleHeader(
            title: 'Yemek Menüsü',
            style: AuraStyle.rightSwoop,
            seedColor: ref.watch(appearanceProvider).seedColor,
          ),
          const Expanded(child: _DailyMenuTab()),
        ]),
      );
}

class _DailyMenuTab extends ConsumerStatefulWidget {
  const _DailyMenuTab();
  @override
  ConsumerState<_DailyMenuTab> createState() => _DailyMenuTabState();
}

class _DailyMenuTabState extends ConsumerState<_DailyMenuTab> {
  late int _day;
  late String _kind;
  late final ScrollController _dayScroll;

  @override
  void initState() {
    super.initState();
    final now = ref.read(mealClockProvider)();
    _day = now.day - 1;
    _kind = (now.hour >= 16 && now.hour < 23) ? 'aksam' : 'kahvalti';
    _dayScroll = ScrollController(initialScrollOffset: (_day - 1).clamp(0, 30) * 64.0);
  }

  @override
  void dispose() {
    _dayScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final dormId = me.dormitoryId!;
    final now = ref.watch(mealClockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final firstOfMonth = DateTime(now.year, now.month, 1);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final selectedIndex = _day.clamp(0, daysInMonth - 1);
    final date = firstOfMonth.add(Duration(days: selectedIndex));

    return AsyncView<List<Meal>>(
      value: ref.watch(weekMealsProvider(dormId)),
      onRetry: () => ref.invalidate(weekMealsProvider(dormId)),
      builder: (meals) {
        final meal = meals.where((m) => m.date == date && m.kind == _kind).firstOrNull;
        return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          SizedBox(
            height: 84,
            child: ListView.separated(
              controller: _dayScroll,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            itemCount: daysInMonth,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = firstOfMonth.add(Duration(days: i));
              final sel = i == selectedIndex;
              final isToday = d == today;
              final scheme = Theme.of(context).colorScheme;
              final isDark = Theme.of(context).brightness == Brightness.dark;
              final muted = mutedTextColor(context);
              final bgColor = sel
                  ? scheme.primary
                  : (isDark ? scheme.surfaceContainerHigh : scheme.surface);
              final borderColor = sel
                  ? scheme.primary
                  : isToday
                      ? scheme.primary
                      : scheme.outlineVariant.withValues(alpha: isDark ? 0.45 : 0.7);
              return InkWell(
                onTap: () => setState(() => _day = i),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 56,
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: borderColor,
                      width: isToday && !sel ? 1.5 : 1,
                    ),
                  ),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text(
                      isToday ? 'Bugün' : fmtWeekday(d),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: (sel || isToday) ? FontWeight.w700 : FontWeight.w500,
                        color: sel
                            ? scheme.onPrimary.withValues(alpha: 0.85)
                            : (isToday ? scheme.primary : muted),
                      ),
                    ),
                    Text(
                      '${d.day}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: sel ? scheme.onPrimary : scheme.onSurface,
                      ),
                    ),
                  ]),
                ),
              );
            },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'kahvalti', label: Text('Kahvaltı'), icon: Icon(Icons.free_breakfast_outlined)),
                ButtonSegment(value: 'aksam', label: Text('Akşam Yemeği'), icon: Icon(Icons.dinner_dining)),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
          ),
          if (meal == null)
            const Padding(padding: EdgeInsets.all(32), child: EmptyState(message: 'Bu öğün için menü henüz girilmedi.', icon: Icons.no_meals_outlined))
          else
            _MealCard(meal: meal, canVote: !date.isAfter(today)),
          if (!me.isStaff) ...[
            const SizedBox(height: 16),
            _MealCommentsSection(
              dormId: dormId,
              date: date,
              kind: _kind,
              mealId: meal?.id,
            ),
          ],
        ]);
      },
    );
  }
}

class _MealCard extends ConsumerWidget {
  const _MealCard({required this.meal, required this.canVote});
  final Meal meal;
  final bool canVote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final extras = ref.watch(mealExtrasProvider(meal.id));
    final repo = ref.read(coreRepoProvider);

    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        AuraCard(
          tint: scheme.primary,
          variant: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(meal.kindLabel, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const Spacer(),
                if (meal.calories != null) Pill('${meal.calories} kcal', color: AppColors.apricot, icon: Icons.local_fire_department_outlined),
              ]),
              const SizedBox(height: 10),
              for (final item in meal.items)
                Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [Icon(Icons.circle, size: 6, color: scheme.primary), const SizedBox(width: 10), Expanded(child: Text(item, style: const TextStyle(fontSize: 15)))])),
              if (meal.note != null && meal.note!.isNotEmpty) ...[const SizedBox(height: 8), Text(meal.note!, style: TextStyle(color: muted, fontStyle: FontStyle.italic))],
            ]),
          ),
        ),
        const SizedBox(height: 12),
        AsyncView<MealExtras>(
          value: extras,
          builder: (x) => Column(children: [
            // Puanlama — öğün başına tek oy
            AuraCard(
              tint: scheme.primary,
              variant: 1,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                child: Column(children: [
                  Row(children: [
                    const Text('Puanla', style: TextStyle(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Icon(Icons.star_rounded, color: AppColors.apricot, size: 20),
                    Text(' ${x.stats.avg.toStringAsFixed(1)} (${x.stats.count} oy)'),
                  ]),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    for (var s = 1; s <= 5; s++)
                      IconButton(
                        iconSize: 36,
                        onPressed: !canVote
                            ? null
                            : () async {
                                final me = ref.read(meProvider);
                                if (!guardTrustAction(context, me.trustScore, actionLabel: 'Yemek puanlama')) return;
                                final prev = x.myRating;
                                if (prev == s) return;
                                final msg = prev == null ? 'Oyun kaydedildi' : 'Puanın $s yıldız olarak güncellendi';
                                if (await run(context, () => repo.rateMeal(meal.id, s), success: msg)) {
                                  ref.invalidate(mealExtrasProvider(meal.id));
                                }
                              },
                        icon: Icon((x.myRating ?? 0) >= s ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.apricot),
                      ),
                  ]),
                  if (x.myRating != null || !canVote)
                    Text(
                      x.myRating != null
                          ? 'Bu öğüne ${x.myRating} yıldız verdin.'
                          : 'Puanlama yemek gününde açılır.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            // Tercih oylaması — canlı oran
            AuraCard(
              tint: scheme.primary,
              variant: 2,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Nerede yedin?', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _AttendBtn(label: 'Yemekhaneden Yedim', icon: Icons.restaurant, selected: x.myAttendance == true, onTap: canVote ? () => _attend(context, ref, true) : null)),
                    const SizedBox(width: 8),
                    Expanded(child: _AttendBtn(label: 'Dışarıdan Yedim', icon: Icons.storefront, selected: x.myAttendance == false, onTap: canVote ? () => _attend(context, ref, false) : null)),
                  ]),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(value: x.stats.total == 0 ? 0 : x.stats.inPct, minHeight: 10, backgroundColor: AppColors.apricot.withValues(alpha: 0.3)),
                  ),
                  const SizedBox(height: 6),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Yemekhane %${(x.stats.inPct * 100).round()} (${x.stats.ateIn})', style: const TextStyle(fontSize: 12)),
                    Text('Dışarıda %${x.stats.total == 0 ? 0 : 100 - (x.stats.inPct * 100).round()} (${x.stats.ateOut})', style: const TextStyle(fontSize: 12)),
                  ]),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  Future<void> _attend(BuildContext context, WidgetRef ref, bool inCafeteria) async {
    if (await run(context, () => ref.read(coreRepoProvider).setAttendance(meal.id, inCafeteria))) {
      ref.invalidate(mealExtrasProvider(meal.id));
    }
  }
}

class _MealCommentsSection extends ConsumerStatefulWidget {
  const _MealCommentsSection({
    required this.dormId,
    required this.date,
    required this.kind,
    this.mealId,
  });

  final String dormId, kind;
  final String? mealId;
  final DateTime date;

  @override
  ConsumerState<_MealCommentsSection> createState() => _MealCommentsSectionState();
}

class _MealCommentsSectionState extends ConsumerState<_MealCommentsSection> {
  final _ctrl = TextEditingController();
  Timer? _timer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(mealClockProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(widget.date.year, widget.date.month, widget.date.day);
    final isToday = selectedDay == today;
    final activeKind = activeMealCommentKind(now);
    final isOpen = isToday && activeKind == widget.kind;
    final kindLabel = widget.kind == 'kahvalti' ? 'Kahvaltı' : 'Akşam Yemeği';
    final windowLabel = mealCommentWindowLabel(widget.kind);
    final queryKey = (dormId: widget.dormId, date: selectedDay, kind: widget.kind);
    final myId = ref.watch(meProvider).id;

    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AuraCard(
        tint: scheme.primary,
        variant: 3,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(Icons.forum_outlined, size: 19, color: scheme.primary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Günlük Yemekhane Yorumları', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              ),
              Pill(
                isOpen ? 'Açık • $windowLabel' : 'Kapalı',
                color: isOpen ? AppColors.success : AppColors.danger,
              ),
            ]),
            const SizedBox(height: 6),
            Text(
              'Sabah kahvaltısı: 06:00–16:00 • Akşam yemeği: 16:00–23:00',
              style: TextStyle(fontSize: 11.5, color: muted),
            ),
            const SizedBox(height: 10),
            if (!isOpen)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.schedule_outlined, size: 18, color: mutedTextColor(context)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      !isToday
                          ? 'Günlük yorumlar yalnızca bugünün aktif öğünü için görüntülenir ve yazılabilir.'
                          : activeKind == null
                              ? 'Yemekhane yorumları şu anda kapalı. Yorumlar ertesi gün 06:00’da kahvaltı için yeniden açılacaktır.'
                              : '$kindLabel yorum saati ($windowLabel) kapalı. Şu anda yalnızca bugünkü ${activeKind == 'kahvalti' ? 'Kahvaltı (06:00–16:00)' : 'Akşam Yemeği (16:00–23:00)'} yorumları açıktır.',
                      style: TextStyle(fontSize: 12.5, color: Theme.of(context).colorScheme.onSurface, height: 1.35),
                    ),
                  ),
                ]),
              )
            else ...[
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    maxLength: 400,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'Bugünkü $kindLabel hakkında yorumunu yaz...',
                      counterText: '',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _sending
                      ? null
                      : () async {
                          final me = ref.read(meProvider);
                          if (!guardTrustAction(context, me.trustScore, actionLabel: 'Yemek yorumu yazma')) return;
                          final txt = _ctrl.text.trim();
                          if (txt.length < 2) {
                            return toast(context, 'Yorum en az 2 karakter olmalıdır.', error: true);
                          }
                          setState(() => _sending = true);
                          final ok = await run(
                            context,
                            () => ref.read(coreRepoProvider).addMealComment(
                                  dormId: widget.dormId,
                                  mealId: widget.mealId,
                                  kind: widget.kind,
                                  body: txt,
                                  now: ref.read(mealClockProvider)(),
                                ),
                            success: 'Yorumun paylaşıldı',
                          );
                          if (mounted) setState(() => _sending = false);
                          if (ok) {
                            _ctrl.clear();
                            ref.invalidate(mealCommentsProvider(queryKey));
                          }
                        },
                  icon: const Icon(Icons.send),
                ),
              ]),
              const SizedBox(height: 12),
              AsyncView<List<MealComment>>(
                value: ref.watch(mealCommentsProvider(queryKey)),
                onRetry: () => ref.invalidate(mealCommentsProvider(queryKey)),
                builder: (rawList) {
                  final blocked = ref.watch(blockedUserIdsProvider).value ?? const <String>{};
                  final list = rawList.where((c) => c.userId == myId || !blocked.contains(c.userId)).toList();
                  if (list.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Bu öğün için henüz yorum yapılmadı. İlk yorumu sen yaz!',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12.5, color: mutedTextColor(context)),
                      ),
                    );
                  }
                  final names = ref.watch(profilesByIdsProvider(idsKey(list.map((e) => e.userId)))).value ?? {};
                  final preview = list.take(5).toList();
                  return Column(children: [
                    for (var i = 0; i < preview.length; i++) ...[
                      if (i > 0) const Divider(height: 12),
                      _MealCommentTile(
                        comment: preview[i],
                        author: names[preview[i].userId]?.name ?? 'Öğrenci',
                        mine: preview[i].userId == myId,
                        onDeleted: () => ref.invalidate(mealCommentsProvider(queryKey)),
                      ),
                    ],
                    if (list.length > 5) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () => showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            showDragHandle: true,
                            builder: (_) => DraggableScrollableSheet(
                              expand: false,
                              initialChildSize: 0.7,
                              minChildSize: 0.45,
                              maxChildSize: 0.92,
                              builder: (ctx, scrollCtrl) => Column(children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                  child: Row(children: [
                                    const Icon(Icons.forum_outlined, size: 20, color: AppColors.primary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Tüm Yorumlar (${list.length})',
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ]),
                                ),
                                const Divider(height: 1),
                                Expanded(
                                  child: ListView.separated(
                                    controller: scrollCtrl,
                                    padding: const EdgeInsets.all(16),
                                    itemCount: list.length,
                                    separatorBuilder: (_, _) => const Divider(height: 16),
                                    itemBuilder: (_, idx) {
                                      final cm = list[idx];
                                      return _MealCommentTile(
                                        comment: cm,
                                        author: names[cm.userId]?.name ?? 'Öğrenci',
                                        mine: cm.userId == myId,
                                        onDeleted: () {
                                          ref.invalidate(mealCommentsProvider(queryKey));
                                          if (ctx.mounted) Navigator.pop(ctx);
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ]),
                            ),
                          ),
                          icon: const Icon(Icons.expand_more_rounded, size: 18),
                          label: Text('Tümünü Gör (${list.length})'),
                        ),
                      ),
                    ],
                  ]);
                },
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

class _AttendBtn extends StatelessWidget {
  const _AttendBtn({required this.label, required this.icon, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => selected
      ? FilledButton.icon(onPressed: onTap, icon: Icon(icon, size: 18), label: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)), style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52), padding: const EdgeInsets.symmetric(horizontal: 8)))
      : OutlinedButton.icon(onPressed: onTap, icon: Icon(icon, size: 18), label: Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), padding: const EdgeInsets.symmetric(horizontal: 8)));
}

class MealRequestsTab extends ConsumerStatefulWidget {
  const MealRequestsTab({super.key, this.staff = false});
  final bool staff;
  @override
  ConsumerState<MealRequestsTab> createState() => _MealRequestsTabState();
}

class _MealRequestsTabState extends ConsumerState<MealRequestsTab> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(coreRepoProvider);
    final me = ref.watch(meProvider);
    return Column(children: [
      if (!widget.staff)
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(child: TextField(controller: _text, maxLength: 280, decoration: const InputDecoration(hintText: 'Örn. “Haftada bir mantı çıksın”', counterText: ''))),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: () async {
                final t = _text.text.trim();
                if (t.length < 3) return;
                if (await run(context, () => repo.addMealRequest(me.dormitoryId!, t), success: 'Talebin eklendi')) {
                  _text.clear();
                  ref.invalidate(mealRequestsProvider);
                }
              },
              icon: const Icon(Icons.send),
            ),
          ]),
        ),
      Expanded(
        child: AsyncView<List<MealRequest>>(
          value: ref.watch(mealRequestsProvider),
          onRetry: () => ref.invalidate(mealRequestsProvider),
          builder: (list) => list.isEmpty
              ? const EmptyState(message: 'Henüz talep yok. İlk isteği sen yaz!', icon: Icons.lightbulb_outline)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final r = list[i];
                    return AuraCard(
                      tint: Theme.of(context).colorScheme.primary,
                      variant: i,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: ListTile(
                        title: Text(r.body),
                        subtitle: Text(timeAgo(r.createdAt)),
                        trailing: widget.staff
                            ? Pill('+${r.supportCount}', color: AppColors.apricot, icon: Icons.thumb_up_alt_outlined)
                            : Row(mainAxisSize: MainAxisSize.min, children: [
                                if (r.isMine)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () async {
                                      if (await run(context, () => repo.deleteMealRequest(r.id))) ref.invalidate(mealRequestsProvider);
                                    },
                                  ),
                                FilledButton.tonalIcon(
                                  style: FilledButton.styleFrom(minimumSize: const Size(64, 36), backgroundColor: r.supportedByMe ? AppColors.primary.withValues(alpha: 0.2) : null),
                                  onPressed: () async {
                                    if (await run(context, () => repo.toggleSupport(r.id, r.supportedByMe))) ref.invalidate(mealRequestsProvider);
                                  },
                                  icon: Icon(r.supportedByMe ? Icons.thumb_up : Icons.thumb_up_alt_outlined, size: 16),
                                  label: Text('${r.supportCount}'),
                                ),
                              ]),
                      ),
                    ),
                    );
                  },
                ),
        ),
      ),
    ]);
  }
}

class _MealCommentTile extends ConsumerWidget {
  const _MealCommentTile({
    required this.comment,
    required this.author,
    required this.mine,
    required this.onDeleted,
  });

  final MealComment comment;
  final String author;
  final bool mine;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(
        radius: 15,
        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
        child: Text(
          author.isEmpty ? 'Ö' : author[0].toUpperCase(),
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.primary),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(
              child: Text(author, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
            ),
            const SizedBox(width: 6),
            Text(fmtTime(comment.createdAt), style: TextStyle(fontSize: 11, color: mutedTextColor(context))),
          ]),
          const SizedBox(height: 2),
          Text(comment.body, style: const TextStyle(fontSize: 13.5, height: 1.3)),
        ]),
      ),
      if (mine)
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: 'Yorumu sil',
          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
          onPressed: () async {
            if (!await confirm(context, 'Yorumun silinsin mi?', ok: 'Sil')) return;
            if (!context.mounted) return;
            if (await run(context, () => ref.read(coreRepoProvider).deleteMealComment(comment.id), success: 'Yorum silindi')) {
              onDeleted();
            }
          },
        )
      else
        PopupMenuButton<String>(
          padding: EdgeInsets.zero,
          iconSize: 18,
          tooltip: 'Seçenekler',
          onSelected: (v) async {
            if (v == 'report') {
              await reportDialog(context, ref, 'meal_comment', comment.id);
            } else if (v == 'block') {
              await blockUserDialog(context, ref, userId: comment.userId, displayName: author);
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'report',
              child: Row(children: [Icon(Icons.flag_outlined, size: 18), SizedBox(width: 8), Text('Yorumu Şikayet Et')]),
            ),
            PopupMenuItem(
              value: 'block',
              child: Row(children: [
                Icon(Icons.block_outlined, size: 18, color: AppColors.danger),
                SizedBox(width: 8),
                Text('Kullanıcıyı Engelle', style: TextStyle(color: AppColors.danger)),
              ]),
            ),
          ],
        ),
    ]);
  }
}
