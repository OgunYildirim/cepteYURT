import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/demo_backend.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/notifications_screen.dart';
import '../modules/tickets_screens.dart';

/// Sistem Yöneticisi (Admin) Paneli — Öğrenci ve Yurt Memuru arayüzlerinden tamamen ayrıdır.
/// 4 sekme: Genel Bakış, Yurtlar, Kullanıcı & Yetki, Moderasyon.
class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  static const _adminBg = Color(0xFF1C1917);
  late int _index = widget.initialIndex.clamp(0, 3);

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    const titles = ['Genel Bakış & İstatistik', 'Yurtlar & Kapasite', 'Kullanıcı & Rol Yönetimi', 'Moderasyon & Raporlar'];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _adminBg,
        foregroundColor: Colors.white,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titles[_index], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Colors.white)),
          Text('cepteYURT Sistem Yöneticisi • ${me.email}', style: const TextStyle(fontSize: 11, color: Colors.white70), overflow: TextOverflow.ellipsis),
        ]),
        actions: [
          IconButton(
            tooltip: 'Bildirimler',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          ),
          IconButton(
            tooltip: 'Çıkış Yap',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              if (!await confirm(context, 'Yönetici oturumu kapatılsın mı?', ok: 'Çıkış Yap')) return;
              if (ref.read(demoModeProvider)) {
                ref.read(demoModeProvider.notifier).disable();
              } else {
                await ref.read(coreRepoProvider).signOut();
              }
            },
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: const [
        _AdminOverviewTab(),
        _AdminDormsTab(),
        _AdminUsersTab(),
        _AdminModerationTab(),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart, color: AppColors.apricot), label: 'Genel Bakış'),
          NavigationDestination(icon: Icon(Icons.apartment_outlined), selectedIcon: Icon(Icons.apartment, color: AppColors.apricot), label: 'Yurtlar'),
          NavigationDestination(icon: Icon(Icons.manage_accounts_outlined), selectedIcon: Icon(Icons.manage_accounts, color: AppColors.apricot), label: 'Yetki & Rol'),
          NavigationDestination(icon: Icon(Icons.gavel_outlined), selectedIcon: Icon(Icons.gavel, color: AppColors.apricot), label: 'Moderasyon'),
        ],
      ),
    );
  }
}

// =====================================================================
// 1. Genel Bakış & Yurtlar Arası Raporlama
// =====================================================================
class _AdminOverviewTab extends ConsumerWidget {
  const _AdminOverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tickets = ref.watch(staffTicketsProvider);
    final dorms = ref.watch(dormsProvider).value ?? [];
    final reports = ref.watch(moderationReportsProvider).value ?? [];
    final users = ref.watch(adminProfilesProvider).value ?? [];
    final openReports = reports.where((r) => r.status == 'open').length;

    return AsyncView<List<Ticket>>(
      value: tickets,
      onRetry: () => ref.invalidate(staffTicketsProvider),
      builder: (all) {
        final faultCount = all.where((t) => t.isFault).length;
        final complaintCount = all.length - faultCount;
        final solvedCount = all.where((t) => t.status == TicketStatus.cozuldu).length;
        final solveRate = all.isEmpty ? 0 : ((solvedCount / all.length) * 100).round();

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(staffTicketsProvider);
            ref.invalidate(dormsProvider);
            ref.invalidate(adminProfilesProvider);
            ref.invalidate(moderationReportsProvider);
          },
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Sistem Özeti (${dorms.length} Yurt)', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 12),
                  Row(children: [
                    _MetricBox(label: 'Toplam Talep', value: '${all.length}', color: AppColors.primary),
                    const SizedBox(width: 8),
                    _MetricBox(label: 'Arıza', value: '$faultCount', color: AppColors.danger),
                    const SizedBox(width: 8),
                    _MetricBox(label: 'Şikayet', value: '$complaintCount', color: AppColors.apricot),
                    const SizedBox(width: 8),
                    _MetricBox(label: 'Çözüm %', value: '%$solveRate', color: AppColors.success),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    _MetricBox(label: 'Yurt Sayısı', value: '${dorms.length}', color: const Color(0xFF1C1917)),
                    const SizedBox(width: 8),
                    _MetricBox(label: 'Kayıtlı Kişi', value: '${users.length}', color: const Color(0xFF1E3A5F)),
                    const SizedBox(width: 8),
                    _MetricBox(label: 'Açık Rapor', value: '$openReports', color: AppColors.community),
                  ]),
                ]),
              ),
            ),
            const SectionTitle('Yurt Bazlı Talep Dağılımı', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
            Card(
              child: Column(children: [
                for (var i = 0; i < dorms.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: (dorms[i].isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB)).withValues(alpha: 0.12),
                      child: Text(dorms[i].isFemale ? 'K' : 'E', style: TextStyle(fontWeight: FontWeight.w800, color: dorms[i].isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB))),
                    ),
                    title: Text(dorms[i].name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text('${dorms[i].laundryCount} makine • ${dorms[i].typeLabel}'),
                    trailing: Pill('${all.where((t) => t.dormitoryId == dorms[i].id).length} kayıt'),
                  ),
                ],
              ]),
            ),
            const SectionTitle('Son Gelen Talepler (Tüm Yurtlar)', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
            if (all.isEmpty)
              const Padding(padding: EdgeInsets.all(16), child: Text('Henüz talep yok.', style: TextStyle(color: Colors.black54)))
            else
              for (final t in all.take(5))
                TicketTile(
                  t: t,
                  showRequester: true,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TicketDetailScreen(ticket: t, staffView: true))),
                ),
          ]),
        );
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
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
          child: Column(children: [
            Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

// =====================================================================
// 2. Yurtlar, Koordinatlar ve Kapasite Yönetimi
// =====================================================================
class _AdminDormsTab extends ConsumerWidget {
  const _AdminDormsTab();

  Future<void> _dormDialog(BuildContext context, WidgetRef ref, [Dormitory? existing]) async {
    final name = TextEditingController(text: existing?.name);
    final addr = TextEditingController(text: existing?.address);
    final district = TextEditingController(text: existing?.district ?? 'Battalgazi / Malatya');
    final phone = TextEditingController(text: existing?.phone ?? '');
    final stop = TextEditingController(text: existing?.nearestStop ?? '');
    final lat = TextEditingController(text: existing?.lat?.toString() ?? '');
    final lng = TextEditingController(text: existing?.lng?.toString() ?? '');
    final count = TextEditingController(text: '${existing?.laundryCount ?? 17}');
    String type = existing?.type ?? 'kiz';

    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(existing == null ? 'Yeni Yurt Ekle' : '${existing.name} — Düzenle'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Yurt Adı')),
              const SizedBox(height: 10),
              if (existing == null) ...[
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Yurt Tipi'),
                  items: const [
                    DropdownMenuItem(value: 'kiz', child: Text('Kız Öğrenci Yurdu')),
                    DropdownMenuItem(value: 'erkek', child: Text('Erkek Öğrenci Yurdu')),
                  ],
                  onChanged: (v) => setSt(() => type = v ?? 'kiz'),
                ),
                const SizedBox(height: 10),
              ],
              TextField(controller: addr, maxLines: 2, decoration: const InputDecoration(labelText: 'Açık Adres')),
              const SizedBox(height: 10),
              if (existing == null) ...[
                TextField(controller: district, decoration: const InputDecoration(labelText: 'İlçe / Şehir')),
                const SizedBox(height: 10),
              ],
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
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty && addr.text.trim().isNotEmpty && context.mounted) {
      final repo = ref.read(coreRepoProvider);
      final done = existing == null
          ? await run(
              context,
              () => repo.createDorm(
                name: name.text.trim(),
                type: type,
                address: addr.text.trim(),
                district: district.text.trim().isEmpty ? 'Battalgazi / Malatya' : district.text.trim(),
                phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
                nearestStop: stop.text.trim().isEmpty ? null : stop.text.trim(),
                lat: double.tryParse(lat.text.replaceAll(',', '.')),
                lng: double.tryParse(lng.text.replaceAll(',', '.')),
                laundryCount: int.tryParse(count.text) ?? 17,
              ),
              success: 'Yeni yurt eklendi',
            )
          : await run(
              context,
              () => repo.updateDormAdmin(
                existing.id,
                name: name.text.trim(),
                address: addr.text.trim(),
                phone: phone.text.trim().isEmpty ? null : phone.text.trim(),
                nearestStop: stop.text.trim().isEmpty ? null : stop.text.trim(),
                lat: double.tryParse(lat.text.replaceAll(',', '.')),
                lng: double.tryParse(lng.text.replaceAll(',', '.')),
                laundryCount: int.tryParse(count.text) ?? existing.laundryCount,
              ),
              success: 'Yurt bilgileri güncellendi',
            );
      if (done) ref.invalidate(dormsProvider);
    }
    name.dispose();
    addr.dispose();
    district.dispose();
    phone.dispose();
    stop.dispose();
    lat.dispose();
    lng.dispose();
    count.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView<List<Dormitory>>(
        value: ref.watch(dormsProvider),
        onRetry: () => ref.invalidate(dormsProvider),
        builder: (list) => Scaffold(
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _dormDialog(context, ref),
            icon: const Icon(Icons.add_business_outlined),
            label: const Text('Yeni Yurt'),
          ),
          body: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final d = list[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (d.isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB)).withValues(alpha: 0.12),
                    child: Icon(Icons.apartment, color: d.isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB)),
                  ),
                  title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  subtitle: Text('${d.typeLabel} • ${d.laundryCount} makine\n${d.fullAddress}'),
                  isThreeLine: true,
                  trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _dormDialog(context, ref, d)),
                ),
              );
            },
          ),
        ),
      );
}

// =====================================================================
// 3. Merkezi Kullanıcı, Rol ve Personel Davet Yönetimi
// =====================================================================
class _AdminUsersTab extends ConsumerStatefulWidget {
  const _AdminUsersTab();
  @override
  ConsumerState<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<_AdminUsersTab> {
  bool _showInvites = false;
  UserRole? _roleFilter;

  Future<void> _inviteDialog(BuildContext context, List<Dormitory> dorms) async {
    final email = TextEditingController();
    final username = TextEditingController();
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
              TextField(controller: username, decoration: const InputDecoration(labelText: 'Kullanıcı Adı (ör. memur.battalgazi)')),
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
      if (await run(
        context,
        () => ref.read(coreRepoProvider).inviteStaff(
              email: email.text.trim().toLowerCase(),
              username: username.text.trim(),
              role: role,
              dormId: role == 'staff' ? dormId : null,
              fullName: fullName.text.trim(),
            ),
        success: 'Personel daveti kaydedildi',
      )) {
        ref.invalidate(staffInvitesProvider);
      }
    }
    email.dispose();
    username.dispose();
    fullName.dispose();
  }

  Future<void> _editUserDialog(BuildContext context, Profile u, List<Dormitory> dorms) async {
    UserRole role = u.role;
    bool blocked = u.isBlocked;
    String? dormId = u.dormitoryId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: Text(u.fullName ?? u.email),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              DropdownButtonFormField<UserRole>(
                initialValue: role,
                decoration: const InputDecoration(labelText: 'Rol'),
                items: const [
                  DropdownMenuItem(value: UserRole.student, child: Text('Öğrenci')),
                  DropdownMenuItem(value: UserRole.staff, child: Text('Yurt Memuru')),
                  DropdownMenuItem(value: UserRole.admin, child: Text('Sistem Yöneticisi')),
                ],
                onChanged: (v) => setSt(() => role = v ?? role),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: dorms.any((d) => d.id == dormId) ? dormId : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Bağlı Olduğu Yurt'),
                items: [for (final d in dorms) DropdownMenuItem(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setSt(() => dormId = v),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Hesabı Engelle'),
                value: blocked,
                onChanged: (v) => setSt(() => blocked = v),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
            FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Güncelle')),
          ],
        ),
      ),
    );
    if (ok == true && context.mounted) {
      if (await run(
        context,
        () => ref.read(coreRepoProvider).adminUpdateUser(userId: u.id, role: role, isBlocked: blocked, dormitoryId: dormId),
        success: 'Kullanıcı yetkileri güncellendi',
      )) {
        ref.invalidate(adminProfilesProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dorms = ref.watch(dormsProvider).value ?? [];
    final dormMap = {for (final d in dorms) d.id: d.name};

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _inviteDialog(context, dorms),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Personel Davet Et'),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Kullanıcılar & Roller'), icon: Icon(Icons.people_outline)),
              ButtonSegment(value: true, label: Text('Personel Davetleri'), icon: Icon(Icons.mail_lock_outlined)),
            ],
            selected: {_showInvites},
            onSelectionChanged: (s) => setState(() => _showInvites = s.first),
          ),
        ),
        if (!_showInvites) ...[
          ChipBar<UserRole?>(
            options: const [null, UserRole.student, UserRole.staff, UserRole.admin],
            selected: _roleFilter,
            onSelected: (v) => setState(() => _roleFilter = v),
            label: (r) => switch (r) {
              null => 'Tümü',
              UserRole.student => 'Öğrenci',
              UserRole.staff => 'Yurt Memuru',
              UserRole.admin => 'Yönetici',
            },
          ),
          Expanded(
            child: AsyncView<List<Profile>>(
              value: ref.watch(adminProfilesProvider),
              onRetry: () => ref.invalidate(adminProfilesProvider),
              builder: (all) {
                final list = _roleFilter == null ? all : all.where((u) => u.role == _roleFilter).toList();
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final u = list[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: (u.isBlocked ? AppColors.danger : AppColors.primary).withValues(alpha: 0.12),
                          child: Icon(u.isBlocked ? Icons.block : Icons.person_outline, color: u.isBlocked ? AppColors.danger : AppColors.primary),
                        ),
                        title: Row(children: [
                          Flexible(child: Text(u.fullName ?? u.email, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                          const SizedBox(width: 6),
                          Pill(u.roleLabel, color: switch (u.role) { UserRole.admin => AppColors.apricot, UserRole.staff => const Color(0xFF1E3A5F), UserRole.student => AppColors.primary }),
                        ]),
                        subtitle: Text('${u.username?.isNotEmpty == true ? '@${u.username} • ' : ''}${u.email}\n${dormMap[u.dormitoryId] ?? 'Yurt atanmamış'}${u.isBlocked ? ' • ENGELLİ' : ''}'),
                        isThreeLine: true,
                        trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editUserDialog(context, u, dorms)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ] else
          Expanded(
            child: AsyncView<List<StaffInvite>>(
              value: ref.watch(staffInvitesProvider),
              onRetry: () => ref.invalidate(staffInvitesProvider),
              builder: (list) => list.isEmpty
                  ? const EmptyState(message: 'Henüz personel daveti yok.', icon: Icons.mail_lock_outlined)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final inv = list[i];
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(backgroundColor: Color(0x1F1E3A5F), child: Icon(Icons.badge_outlined, color: Color(0xFF1E3A5F))),
                            title: Text(inv.fullName?.isNotEmpty == true ? inv.fullName! : inv.email, style: const TextStyle(fontWeight: FontWeight.w700)),
                            subtitle: Text('${inv.username?.isNotEmpty == true ? '@${inv.username} • ' : ''}${inv.email}\n${inv.role == UserRole.admin ? 'Sistem Yöneticisi' : 'Yurt Memuru • ${dormMap[inv.dormitoryId] ?? '-'}'}'),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                              onPressed: () async {
                                if (!await confirm(context, 'Davet silinsin mi?', body: inv.email, ok: 'Sil')) return;
                                if (!context.mounted) return;
                                if (await run(context, () => ref.read(coreRepoProvider).deleteStaffInvite(inv.email), success: 'Davet kaldırıldı')) {
                                  ref.invalidate(staffInvitesProvider);
                                }
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
      ]),
    );
  }
}

// =====================================================================
// 4. İçerik Moderasyonu & Şikayet Raporları
// =====================================================================
class _AdminModerationTab extends ConsumerWidget {
  const _AdminModerationTab();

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
                        Pill(open ? 'Açık' : 'Kapatıldı', color: open ? AppColors.apricot : AppColors.success),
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
