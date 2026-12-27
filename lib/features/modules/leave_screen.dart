import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// 18. İzin Sayacı & Notlarım — yalnızca kullanıcı görür
class LeaveScreen extends StatelessWidget {
  const LeaveScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(title: const Text('İzin Sayacı & Notlarım'), bottom: const TabBar(tabs: [Tab(text: 'İzin Sayacı'), Tab(text: 'Notlarım')])),
          body: const TabBarView(children: [_LeaveTab(), _NotesTab()]),
        ),
      );
}

class _LeaveTab extends ConsumerWidget {
  const _LeaveTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final repo = ref.read(communityRepoProvider);
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final r = await showDateRangePicker(context: context, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 365)), locale: const Locale('tr', 'TR'));
          if (r == null || !context.mounted) return;
          if (await run(context, () => repo.addLeave(r.start, r.end, null), success: 'İzin eklendi')) ref.invalidate(leaveProvider);
        },
        icon: const Icon(Icons.add),
        label: const Text('İzin ekle'),
      ),
      body: AsyncView<List<LeaveEntry>>(
        value: ref.watch(leaveProvider),
        onRetry: () => ref.invalidate(leaveProvider),
        builder: (list) {
          final year = DateTime.now().year;
          final used = list.where((e) => e.start.year == year).fold<int>(0, (s, e) => s + e.days);
          final quota = me.leaveQuota;
          final left = (quota - used).clamp(0, quota);
          return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), children: [
            AuraCard(
              tint: Theme.of(context).colorScheme.primary,
              variant: 0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Column(children: [
                  Text('$year yılı kalan izin', style: TextStyle(color: mutedTextColor(context))),
                  Text('$left gün', style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w900, color: left == 0 ? AppColors.danger : AppColors.primary)),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(value: quota == 0 ? 0 : (used / quota).clamp(0, 1), minHeight: 10, borderRadius: BorderRadius.circular(5)),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Kullanılan: $used gün'),
                    InkWell(
                      onTap: () async {
                        final c = TextEditingController(text: '$quota');
                        final v = await showDialog<int>(
                          context: context,
                          builder: (d) => AlertDialog(
                            title: const Text('Yıllık izin hakkı (gün)'),
                            content: TextField(controller: c, keyboardType: TextInputType.number),
                            actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Vazgeç')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(d, int.tryParse(c.text)), child: const Text('Kaydet'))],
                          ),
                        );
                        if (v != null && context.mounted && await run(context, () => ref.read(coreRepoProvider).updateProfile({'leave_quota_days': v}))) ref.invalidate(profileProvider);
                      },
                      child: Text('Hak: $quota gün ✎', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ]),
              ),
            ),
            const SizedBox(height: 12),
            AuraCard(
              tint: Theme.of(context).colorScheme.primary,
              variant: 1,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0x1F0F766E),
                  child: Icon(Icons.access_time_filled, color: AppColors.primary),
                ),
                title: const Text('Yurt Son Giriş Saati Hatırlatıcısı', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  me.curfewReminder == null || me.curfewReminder!.isEmpty
                      ? 'Henüz saat seçilmedi (dokunarak ayarla)'
                      : 'Her akşam ${me.curfewReminder} öncesi giriş hatırlatması aktif',
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final parts = (me.curfewReminder ?? '23:00').split(':');
                    final init = TimeOfDay(
                      hour: int.tryParse(parts.firstOrNull ?? '') ?? 23,
                      minute: int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0,
                    );
                    final picked = await showTimePicker(context: context, initialTime: init);
                    if (picked == null || !context.mounted) return;
                    final formatted = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                    if (await run(context, () => ref.read(coreRepoProvider).updateProfile({'curfew_reminder': formatted}), success: 'Giriş saati hatırlatıcısı $formatted olarak ayarlandı')) {
                      ref.invalidate(profileProvider);
                    }
                  },
                  child: Text(me.curfewReminder ?? 'Ayarla'),
                ),
                ),
              ),
            ),
            const SectionTitle('Kullandığım izinler'),
            if (list.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text('Henüz izin kaydı yok.', textAlign: TextAlign.center, style: TextStyle(color: mutedTextColor(context)))),
            for (final e in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AuraCard(
                  tint: Theme.of(context).colorScheme.primary,
                  variant: e.id.hashCode.abs(),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ListTile(
                      leading: const Icon(Icons.event_available_outlined),
                      title: Text('${fmtShortDate(e.start)} – ${fmtShortDate(e.end)}'),
                      subtitle: Text('${e.days} gün${e.note == null ? '' : ' • ${e.note}'}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          if (await run(context, () => repo.deleteLeave(e.id))) ref.invalidate(leaveProvider);
                        },
                      ),
                    ),
                  ),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class _NotesTab extends ConsumerStatefulWidget {
  const _NotesTab();
  @override
  ConsumerState<_NotesTab> createState() => _NotesTabState();
}

class _NotesTabState extends ConsumerState<_NotesTab> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(communityRepoProvider);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: TextField(controller: _c, decoration: const InputDecoration(hintText: 'Not ekle (giriş saati, hatırlatma…)'))),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: () async {
              final t = _c.text.trim();
              if (t.isEmpty) return;
              if (await run(context, () => repo.addNote(t))) {
                _c.clear();
                ref.invalidate(notesProvider);
              }
            },
            icon: const Icon(Icons.add),
          ),
        ]),
      ),
      Expanded(
        child: AsyncView<List<PersonalNote>>(
          value: ref.watch(notesProvider),
          onRetry: () => ref.invalidate(notesProvider),
          builder: (list) => list.isEmpty
              ? const EmptyState(message: 'Notun yok.', icon: Icons.sticky_note_2_outlined)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => AuraCard(
                    tint: Theme.of(context).colorScheme.primary,
                    variant: i,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: ListTile(
                        title: Text(list[i].body),
                        subtitle: Text(timeAgo(list[i].createdAt)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await run(context, () => repo.deleteNote(list[i].id))) ref.invalidate(notesProvider);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      ),
    ]);
  }
}
