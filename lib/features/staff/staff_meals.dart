import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/canteen_screen.dart';
import '../modules/meals_screen.dart';
import 'staff_shell.dart';

/// 3. Yemek Menüsü & Kantin Bilgi
class StaffMealsTab extends ConsumerStatefulWidget {
  const StaffMealsTab({super.key, required this.dormId});
  final String dormId;
  @override
  ConsumerState<StaffMealsTab> createState() => _StaffMealsTabState();
}

class _StaffMealsTabState extends ConsumerState<StaffMealsTab> {
  int _section = 0;

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<int>(
            segments: const [ButtonSegment(value: 0, label: Text('Menü')), ButtonSegment(value: 1, label: Text('Rapor & Talepler')), ButtonSegment(value: 2, label: Text('Kantin'))],
            selected: {_section},
            onSelectionChanged: (s) => setState(() => _section = s.first),
          ),
        ),
        Expanded(
          child: switch (_section) {
            0 => _MenuAdmin(dormId: widget.dormId),
            1 => _ReportAndRequests(dormId: widget.dormId),
            _ => _CanteenAdmin(dormId: widget.dormId),
          },
        ),
      ]);
}

class _MenuAdmin extends ConsumerWidget {
  const _MenuAdmin({required this.dormId});
  final String dormId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => MealFormScreen(dormId: dormId)));
            ref.invalidate(recentMealsProvider(dormId));
            ref.invalidate(weekMealsProvider(dormId));
          },
          icon: const Icon(Icons.add),
          label: const Text('Menü Gir'),
        ),
        body: AsyncView<List<Meal>>(
          value: ref.watch(recentMealsProvider(dormId)),
          onRetry: () => ref.invalidate(recentMealsProvider(dormId)),
          builder: (all) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            final upcoming = all.where((m) => !m.date.isBefore(today)).toList();
            return upcoming.isEmpty
                ? const EmptyState(message: 'Önümüzdeki günler için menü girilmemiş.', icon: Icons.restaurant_menu)
                : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 96), children: [
                    for (final m in upcoming)
                      Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text('${fmtDate(m.date)} • ${m.kindLabel}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(m.items.join(', ')),
                          onTap: () async {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => MealFormScreen(dormId: dormId, existing: m)));
                            ref.invalidate(recentMealsProvider(dormId));
                            ref.invalidate(weekMealsProvider(dormId));
                          },
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () async {
                              if (!await confirm(context, 'Menü silinsin mi?', ok: 'Sil')) return;
                              if (!context.mounted) return;
                              if (await run(context, () => ref.read(coreRepoProvider).deleteMeal(m.id))) {
                                ref.invalidate(recentMealsProvider(dormId));
                                ref.invalidate(weekMealsProvider(dormId));
                              }
                            },
                          ),
                        ),
                      ),
                  ]);
          },
        ),
      );
}

class MealFormScreen extends ConsumerStatefulWidget {
  const MealFormScreen({super.key, required this.dormId, this.existing});
  final String dormId;
  final Meal? existing;
  @override
  ConsumerState<MealFormScreen> createState() => _MealFormScreenState();
}

class _MealFormScreenState extends ConsumerState<MealFormScreen> {
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  late String _kind = widget.existing?.kind ?? 'aksam';
  late final TextEditingController _items = TextEditingController(text: widget.existing?.items.join('\n'));
  late final TextEditingController _cal = TextEditingController(text: widget.existing?.calories?.toString());
  late final TextEditingController _note = TextEditingController(text: widget.existing?.note);
  bool _busy = false;

  @override
  void dispose() {
    _items.dispose();
    _cal.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.existing == null ? 'Menü Gir' : 'Menüyü Düzenle')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          OutlinedButton.icon(
            onPressed: widget.existing != null
                ? null
                : () async {
                    final d = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime.now().subtract(const Duration(days: 30)), lastDate: DateTime.now().add(const Duration(days: 90)), locale: const Locale('tr', 'TR'));
                    if (d != null) setState(() => _date = d);
                  },
            icon: const Icon(Icons.event),
            label: Text(fmtDate(_date)),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'kahvalti', label: Text('Kahvaltı')), ButtonSegment(value: 'aksam', label: Text('Akşam Yemeği'))],
            selected: {_kind},
            onSelectionChanged: widget.existing != null ? null : (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 12),
          TextField(controller: _items, maxLines: 7, decoration: const InputDecoration(labelText: 'Menü (her satıra bir çeşit)', alignLabelWithHint: true)),
          const SizedBox(height: 12),
          TextField(controller: _cal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kalori (kcal, isteğe bağlı)')),
          const SizedBox(height: 12),
          TextField(controller: _note, decoration: const InputDecoration(labelText: 'Not (alerjen vb., isteğe bağlı)')),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy
                ? null
                : () async {
                    final items = _items.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                    if (items.isEmpty) return toast(context, 'En az bir yemek çeşidi girin.', error: true);
                    setState(() => _busy = true);
                    final ok = await run(context, () => ref.read(coreRepoProvider).saveMeal(dormId: widget.dormId, date: _date, kind: _kind, items: items, calories: int.tryParse(_cal.text), note: _note.text.trim().isEmpty ? null : _note.text.trim()), success: 'Menü kaydedildi');
                    if (!context.mounted) return;
                    setState(() => _busy = false);
                    if (ok) Navigator.pop(context);
                  },
            child: const Text('Kaydet'),
          ),
        ]),
      );
}

class _ReportAndRequests extends ConsumerWidget {
  const _ReportAndRequests({required this.dormId});
  final String dormId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(recentMealsProvider(dormId)).value ?? [];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final past = meals.where((m) => !m.date.isAfter(today)).toList().reversed.take(8).toList();

    return ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
      const SectionTitle('Son öğünler — puan ve katılım', padding: EdgeInsets.only(bottom: 8)),
      if (past.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('Rapor için geçmiş öğün yok.', style: TextStyle(color: Colors.black54))),
      for (final m in past) _MealReportTile(meal: m),
      const SectionTitle('En çok destek alan menü talepleri', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
      SizedBox(height: 420, child: const MealRequestsTab(staff: true)),
    ]);
  }
}

class _MealReportTile extends ConsumerWidget {
  const _MealReportTile({required this.meal});
  final Meal meal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final x = ref.watch(mealExtrasProvider(meal.id)).value;
    final s = x?.stats ?? MealStats();
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${fmtShortDate(meal.date)} • ${meal.kindLabel}', style: const TextStyle(fontWeight: FontWeight.w700))),
            const Icon(Icons.star_rounded, color: AppColors.apricot, size: 18),
            Text(' ${s.avg.toStringAsFixed(1)} (${s.count})'),
          ]),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: s.total == 0 ? 0 : s.inPct, minHeight: 8, backgroundColor: AppColors.apricot.withValues(alpha: 0.3))),
          const SizedBox(height: 4),
          Text('Yemekhaneden: ${s.ateIn} (%${(s.inPct * 100).round()})  •  Dışarıdan: ${s.ateOut}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
      ),
    );
  }
}

class _CanteenAdmin extends ConsumerWidget {
  const _CanteenAdmin({required this.dormId});
  final String dormId;

  Future<void> _edit(BuildContext context, WidgetRef ref, [CanteenItem? item]) async {
    final cat = TextEditingController(text: item?.category);
    final name = TextEditingController(text: item?.name);
    final price = TextEditingController(text: item?.price.toStringAsFixed(0));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(item == null ? 'Ürün ekle' : 'Ürünü düzenle'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: cat, decoration: const InputDecoration(labelText: 'Kategori (örn. Tost & Sandviç)')),
          const SizedBox(height: 12),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'Ürün adı')),
          const SizedBox(height: 12),
          TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fiyat (₺)')),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet'))],
      ),
    );
    final p = double.tryParse(price.text.replaceAll(',', '.'));
    if (ok == true && p != null && cat.text.trim().isNotEmpty && name.text.trim().isNotEmpty && context.mounted) {
      if (await run(context, () => ref.read(coreRepoProvider).saveCanteenItem(id: item?.id, dormId: dormId, category: cat.text.trim(), name: name.text.trim(), price: p), success: 'Kaydedildi')) {
        ref.invalidate(canteenProvider(dormId));
      }
    }
    cat.dispose();
    name.dispose();
    price.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(onPressed: () => _edit(context, ref), icon: const Icon(Icons.add), label: const Text('Ürün Ekle')),
        body: AsyncView<List<CanteenItem>>(
          value: ref.watch(canteenProvider(dormId)),
          onRetry: () => ref.invalidate(canteenProvider(dormId)),
          builder: (items) => CanteenList(
            items: items,
            itemTrailing: (i) => PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'edit') {
                  await _edit(context, ref, i);
                } else if (await confirm(context, 'Ürün silinsin mi?', ok: 'Sil')) {
                  if (!context.mounted) return;
                  if (await run(context, () => ref.read(coreRepoProvider).deleteCanteenItem(i.id))) ref.invalidate(canteenProvider(dormId));
                }
              },
              itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Düzenle')), PopupMenuItem(value: 'delete', child: Text('Sil'))],
            ),
          ),
        ),
      );
}
