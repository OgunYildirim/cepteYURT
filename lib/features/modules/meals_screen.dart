import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// Bugünden itibaren 7 günlük menü
final weekMealsProvider = FutureProvider.autoDispose.family<List<Meal>, String>((ref, dormId) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return ref.watch(coreRepoProvider).meals(dormId, today, today.add(const Duration(days: 6)));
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

/// 4.4 Yemek Menüsü, Oylama ve Menü Talep–İstek
class MealsScreen extends StatelessWidget {
  const MealsScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Yemek Menüsü & Talep'),
            bottom: const TabBar(tabs: [Tab(text: 'Menü & Puanlama'), Tab(text: 'Talep – İstek')]),
          ),
          body: const TabBarView(children: [_DailyMenuTab(), MealRequestsTab()]),
        ),
      );
}

class _DailyMenuTab extends ConsumerStatefulWidget {
  const _DailyMenuTab();
  @override
  ConsumerState<_DailyMenuTab> createState() => _DailyMenuTabState();
}

class _DailyMenuTabState extends ConsumerState<_DailyMenuTab> {
  int _day = 0;
  late String _kind = DateTime.now().hour < 10 ? 'kahvalti' : 'aksam';

  @override
  Widget build(BuildContext context) {
    final dormId = ref.watch(meProvider).dormitoryId!;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = today.add(Duration(days: _day));

    return AsyncView<List<Meal>>(
      value: ref.watch(weekMealsProvider(dormId)),
      onRetry: () => ref.invalidate(weekMealsProvider(dormId)),
      builder: (meals) {
        final meal = meals.where((m) => m.date == date && m.kind == _kind).firstOrNull;
        return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          SizedBox(
            height: 74,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              itemCount: 7,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = today.add(Duration(days: i));
                final sel = i == _day;
                return InkWell(
                  onTap: () => setState(() => _day = i),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 56,
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(i == 0 ? 'Bugün' : fmtWeekday(d), style: TextStyle(fontSize: 11, color: sel ? Colors.white70 : Colors.black54)),
                      Text('${d.day}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: sel ? Colors.white : null)),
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(meal.kindLabel, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const Spacer(),
                if (meal.calories != null) Pill('${meal.calories} kcal', color: AppColors.apricot, icon: Icons.local_fire_department_outlined),
              ]),
              const SizedBox(height: 10),
              for (final item in meal.items)
                Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Row(children: [const Icon(Icons.circle, size: 6, color: AppColors.primary), const SizedBox(width: 10), Expanded(child: Text(item, style: const TextStyle(fontSize: 15)))])),
              if (meal.note != null && meal.note!.isNotEmpty) ...[const SizedBox(height: 8), Text(meal.note!, style: const TextStyle(color: Colors.black54, fontStyle: FontStyle.italic))],
            ]),
          ),
        ),
        const SizedBox(height: 12),
        AsyncView<MealExtras>(
          value: extras,
          builder: (x) => Column(children: [
            // Puanlama — öğün başına tek oy
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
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
                        onPressed: x.myRating != null || !canVote
                            ? null
                            : () async {
                                if (await run(context, () => repo.rateMeal(meal.id, s), success: 'Oyun kaydedildi')) ref.invalidate(mealExtrasProvider(meal.id));
                              },
                        icon: Icon((x.myRating ?? 0) >= s ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.apricot),
                      ),
                  ]),
                  Text(x.myRating != null ? 'Bu öğüne ${x.myRating} yıldız verdin.' : canVote ? 'Her öğrenci öğün başına 1 kez oy kullanabilir.' : 'Puanlama yemek gününde açılır.', style: const TextStyle(color: Colors.black54, fontSize: 12)),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            // Tercih oylaması — canlı oran
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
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
                    return Card(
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
                    );
                  },
                ),
        ),
      ),
    ]);
  }
}
