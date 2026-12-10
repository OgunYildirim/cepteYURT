import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/demo_backend.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// Sistem Yöneticisi (Admin) Sekmesi — Doküman 1.3 Yetki Matrisi:
/// 1) Tüm yurtlar için arıza & şikayet istatistikleri
/// 2) Yurt listesi, koordinat ve kapasite yönetimi + personel daveti
/// 3) Şikayet edilen becayiş/topluluk ilanlarını kaldırma & moderasyon
class StaffAdminTab extends ConsumerStatefulWidget {
  const StaffAdminTab({super.key});
  @override
  ConsumerState<StaffAdminTab> createState() => _StaffAdminTabState();
}

class _StaffAdminTabState extends ConsumerState<StaffAdminTab> {
  int _sub = 0;

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 0, label: Text('İstatistikler'), icon: Icon(Icons.bar_chart_outlined)),
              ButtonSegment(value: 1, label: Text('Yurtlar & Yetki'), icon: Icon(Icons.apartment_outlined)),
              ButtonSegment(value: 2, label: Text('Moderasyon'), icon: Icon(Icons.gavel_outlined)),
            ],
            selected: {_sub},
            onSelectionChanged: (s) => setState(() => _sub = s.first),
          ),
        ),
        Expanded(
          child: switch (_sub) {
            0 => const _AdminStatsView(),
            1 => const _AdminDormsView(),
            _ => const _AdminModerationView(),
          },
        ),
      ]);
}

class _AdminStatsView extends ConsumerWidget {
  const _AdminStatsView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(staffTicketsProvider);
    final dorms = ref.watch(dormsProvider).value ?? [];

    return AsyncView<List<Ticket>>(
      value: tickets,
      onRetry: () => ref.invalidate(staffTicketsProvider),
      builder: (all) {
        final faultCount = all.where((t) => t.isFault).length;
        final complaintCount = all.length - faultCount;
        final solvedCount = all.where((t) => t.status == TicketStatus.cozuldu).length;
        final solveRate = all.isEmpty ? 0 : ((solvedCount / all.length) * 100).round();

        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Genel Rapor Özeti (${dorms.length} Yurt)', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 12),
                Row(children: [
                  _MetricBox(label: 'Toplam Kayıt', value: '${all.length}', color: AppColors.primary),
                  const SizedBox(width: 8),
                  _MetricBox(label: 'Arıza / Bakım', value: '$faultCount', color: AppColors.danger),
                  const SizedBox(width: 8),
                  _MetricBox(label: 'Şikayet / Öneri', value: '$complaintCount', color: AppColors.apricot),
                  const SizedBox(width: 8),
                  _MetricBox(label: 'Çözüm Oranı', value: '%$solveRate', color: AppColors.success),
                ]),
              ]),
            ),
          ),
          const SectionTitle('Durum Dağılımı', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
          Card(
            child: Column(children: [
              for (final s in TicketStatus.values)
                ListTile(
                  leading: CircleAvatar(radius: 6, backgroundColor: statusColor(s.db)),
                  title: Text(s.label),
                  trailing: Text('${all.where((t) => t.status == s).length} kayıt', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
            ]),
          ),
          const SectionTitle('Kategori Bazlı Yoğunluk', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
          Card(
            child: Column(children: [
              for (final cat in {...all.map((t) => t.category)})
                ListTile(
                  title: Text(cat),
                  trailing: Pill('${all.where((t) => t.category == cat).length} talep'),
                ),
            ]),
          ),
        ]);
      },
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({required this.label, required this.value, required this.color});
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

class _AdminDormsView extends ConsumerWidget {
  const _AdminDormsView();

  Future<void> _editDorm(BuildContext context, WidgetRef ref, Dormitory d) async {
    final name = TextEditingController(text: d.name);
    final addr = TextEditingController(text: d.address);
    final phone = TextEditingController(text: d.phone ?? '');
    final stop = TextEditingController(text: d.nearestStop ?? '');
    final lat = TextEditingController(text: d.lat?.toString() ?? '');
    final lng = TextEditingController(text: d.lng?.toString() ?? '');
    final count = TextEditingController(text: '${d.laundryCount}');

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('${d.name} — Düzenle'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Yurt Adı')),
            const SizedBox(height: 10),
            TextField(controller: addr, maxLines: 2, decoration: const InputDecoration(labelText: 'Açık Adres')),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: TextField(controller: lat, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Enlem (Lat)'))),
              const SizedBox(width: 8),
              Expanded(child: TextField(controller: lng, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Boylam (Lng)'))),
            ]),
            const SizedBox(height: 10),
            TextField(controller: phone, decoration: const InputDecoration(labelText: 'Danışma Telefonu')),
            const SizedBox(height: 10),
            TextField(controller: stop, decoration: const InputDecoration(labelText: 'En Yakın Durak')),
            const SizedBox(height: 10),
            TextField(controller: count, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Çamaşır Makinesi Sayısı (1–60)')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      if (await run(
        context,
        () => ref.read(coreRepoProvider).updateDormAdmin(
              d.id,
              name: name.text.trim(),
              address: addr.text.trim(),
              phone: phone.text.trim(),
              nearestStop: stop.text.trim(),
              lat: double.tryParse(lat.text.replaceAll(',', '.')),
              lng: double.tryParse(lng.text.replaceAll(',', '.')),
              laundryCount: int.tryParse(count.text) ?? d.laundryCount,
            ),
        success: 'Yurt bilgileri güncellendi',
      )) {
        ref.invalidate(dormsProvider);
      }
    }
    name.dispose();
    addr.dispose();
    phone.dispose();
    stop.dispose();
    lat.dispose();
    lng.dispose();
    count.dispose();
  }

  Future<void> _inviteStaff(BuildContext context, WidgetRef ref, List<Dormitory> dorms) async {
    final email = TextEditingController();
    final fullName = TextEditingController();
    String? dormId = dorms.firstOrNull?.id;
    String role = 'staff';

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: const Text('Personel / Yönetici Yetkilendir'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Kurumsal E-posta')),
              const SizedBox(height: 10),
              TextField(controller: fullName, decoration: const InputDecoration(labelText: 'Ad Soyad')),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Rol'),
                items: const [
                  DropdownMenuItem(value: 'staff', child: Text('Yurt Memuru')),
                  DropdownMenuItem(value: 'admin', child: Text('Sistem Yöneticisi')),
                ],
                onChanged: (v) => setSt(() => role = v ?? 'staff'),
              ),
              const SizedBox(height: 10),
              if (role == 'staff')
                DropdownButtonFormField<String>(
                  initialValue: dormId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Görevli Olduğu Yurt'),
                  items: [for (final d in dorms) DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis))],
                  onChanged: (v) => setSt(() => dormId = v),
                ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
            FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Yetkilendir')),
          ],
        ),
      ),
    );
    if (ok == true && email.text.trim().contains('@') && context.mounted) {
      await run(
        context,
        () => ref.read(coreRepoProvider).inviteStaff(
              email: email.text.trim().toLowerCase(),
              role: role,
              dormId: role == 'staff' ? dormId : null,
              fullName: fullName.text.trim(),
            ),
        success: 'Personel daveti tanımlandı',
      );
    }
    email.dispose();
    fullName.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dorms = ref.watch(dormsProvider);
    return AsyncView<List<Dormitory>>(
      value: dorms,
      onRetry: () => ref.invalidate(dormsProvider),
      builder: (list) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _inviteStaff(context, ref, list),
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text('Personel Tanımla'),
        ),
        body: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final d = list[i];
            return Card(
              child: ListTile(
                title: Text('${d.name} (${d.typeLabel})', style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text('${d.fullAddress}\nKoordinat: ${d.lat ?? '-'}, ${d.lng ?? '-'} • ${d.laundryCount} makine'),
                isThreeLine: true,
                trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editDorm(context, ref, d)),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AdminModerationView extends ConsumerWidget {
  const _AdminModerationView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(moderationReportsProvider);
    final repo = ref.read(communityRepoProvider);

    return AsyncView<List<ModerationReport>>(
      value: reports,
      onRetry: () => ref.invalidate(moderationReportsProvider),
      builder: (list) => list.isEmpty
          ? const EmptyState(message: 'İncelenecek şikayet / moderasyon kaydı yok.', icon: Icons.verified_user_outlined)
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final r = list[i];
                final open = r.status == 'open';
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Pill(r.targetLabel, color: AppColors.community),
                        const SizedBox(width: 6),
                        Pill(open ? 'Açık' : 'Çözüldü', color: open ? AppColors.apricot : AppColors.success),
                        const Spacer(),
                        Text(timeAgo(r.createdAt), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                      ]),
                      const SizedBox(height: 8),
                      Text('Şikayet nedeni: ${r.reason}', style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 10),
                      if (open)
                        Wrap(spacing: 8, runSpacing: 8, children: [
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(minimumSize: const Size(120, 36), foregroundColor: AppColors.danger),
                            onPressed: () async {
                              if (await run(context, () => repo.resolveReport(r, removeTarget: true), success: 'İçerik yayından kaldırıldı')) {
                                ref.invalidate(moderationReportsProvider);
                              }
                            },
                            icon: const Icon(Icons.delete_forever_outlined, size: 18),
                            label: const Text('İlanı Kaldır'),
                          ),
                          OutlinedButton(
                            style: OutlinedButton.styleFrom(minimumSize: const Size(110, 36)),
                            onPressed: () async {
                              if (await run(context, () => repo.resolveReport(r, removeTarget: false), success: 'Şikayet kapatıldı')) {
                                ref.invalidate(moderationReportsProvider);
                              }
                            },
                            child: const Text('Sorun Yok (Kapat)'),
                          ),
                        ]),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}
