import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/demo_backend.dart' show ModerationReport;
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/competitions_store.dart';
import '../modules/contact_screen.dart';
import '../modules/notifications_screen.dart';
import 'admin_content_tab.dart';
import 'admin_trust_score_sheet.dart';

/// Sistem Yöneticisi (Admin) Paneli — Öğrenci platformu yönetimi.
/// 5 sekme: Genel Bakış, Yurtlar, İçerik, Kullanıcılar, Gelen Talepler.
class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  late int _index = widget.initialIndex.clamp(0, 4);

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final adminName = (me.fullName ?? '').trim().isEmpty ? 'Admin' : me.fullName!.trim();
    const titles = [
      'Genel Bakış & İstatistik',
      'Yurtlar & Kapasite',
      'Yurt Hizmetleri & İçerik',
      'Kullanıcı Yönetimi',
      'Gelen Talepler',
    ];

    return Scaffold(
      body: Column(children: [
        AuraHeader(
          style: AuraStyle.diagonalGlow,
          seedColor: seedColor,
          height: 112,
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(titles[_index], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17.5, color: Colors.white)),
                const SizedBox(height: 2),
                Text(
                  'Hoş Geldin, $adminName • cepteYURT Yönetim',
                  style: const TextStyle(fontSize: 11.5, color: Colors.white70),
                  overflow: TextOverflow.ellipsis,
                ),
              ]),
            ),
            IconButton(
              tooltip: 'Bildirimler',
              icon: const Icon(Icons.notifications_outlined, color: Colors.white),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
            ),
            IconButton(
              tooltip: 'Çıkış Yap',
              icon: const Icon(Icons.logout_rounded, color: Colors.white),
              onPressed: () async {
                if (!await confirm(context, 'Yönetici oturumu kapatılsın mı?', ok: 'Çıkış Yap')) return;
                if (ref.read(demoModeProvider)) {
                  ref.read(demoModeProvider.notifier).disable();
                } else {
                  await ref.read(coreRepoProvider).signOut();
                }
              },
            ),
          ]),
        ),
        Expanded(
          child: IndexedStack(index: _index, children: [
            _AdminOverviewTab(onNavigateTab: (i) => setState(() => _index = i)),
            const _AdminDormsTab(),
            const AdminContentTab(),
            const _AdminUsersTab(),
            const _AdminModerationTab(),
          ]),
        ),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart, color: AppColors.primary), label: 'Genel Bakış'),
          NavigationDestination(icon: Icon(Icons.apartment_outlined), selectedIcon: Icon(Icons.apartment, color: AppColors.primary), label: 'Yurtlar'),
          NavigationDestination(icon: Icon(Icons.tune_rounded), selectedIcon: Icon(Icons.tune_rounded, color: AppColors.primary), label: 'İçerik'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people, color: AppColors.primary), label: 'Kullanıcılar'),
          NavigationDestination(icon: Icon(Icons.inbox_outlined), selectedIcon: Icon(Icons.inbox, color: AppColors.primary), label: 'Talepler'),
        ],
      ),
    );
  }
}

// =====================================================================
// 1. Genel Bakış & Yurtlar Özeti
// =====================================================================
class _AdminOverviewTab extends ConsumerWidget {
  const _AdminOverviewTab({required this.onNavigateTab});
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dorms = ref.watch(dormsProvider).value ?? [];
    final users = ref.watch(adminProfilesProvider).value ?? [];
    final contactReqs = ref.watch(contactRequestsProvider);
    final comp = ref.watch(competitionsProvider);
    final openContacts = contactReqs.where((c) => !c.isResolved).length;
    final compEntries = comp.entries.where((e) => e.competitionId == comp.activeEvent.id).length;
    final totalUsers = users.length;
    final verifiedUsers = users.where((u) => u.isVerified).length;

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(dormsProvider);
        ref.invalidate(adminProfilesProvider);
      },
      child: ListView(padding: const EdgeInsets.all(16), children: [
        AuraCard(
          tint: AppColors.primary,
          variant: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Expanded(
                  child: Text('Canlı Platform Özeti', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                Pill('$verifiedUsers Doğrulanmış', color: AppColors.success),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                _MetricBox(label: 'Toplam Kullanıcı', value: '$totalUsers', color: AppColors.primary, onTap: () => onNavigateTab(3)),
                const SizedBox(width: 8),
                _MetricBox(label: 'Yurt Sayısı', value: '${dorms.length}', color: AppColors.info, onTap: () => onNavigateTab(1)),
                const SizedBox(width: 8),
                _MetricBox(label: 'Yarışma Kayıt', value: '$compEntries', color: AppColors.apricot, onTap: () => onNavigateTab(2)),
                const SizedBox(width: 8),
                _MetricBox(label: 'Gelen Talep', value: '$openContacts', color: AppColors.community, onTap: () => onNavigateTab(4)),
              ]),
            ]),
          ),
        ),
        const SectionTitle('Yurtlara Göre Kullanıcı Dağılımı', icon: Icons.apartment_outlined, padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
        AuraCard(
          tint: AppColors.info,
          variant: 1,
          child: Column(children: [
            for (var i = 0; i < dorms.length; i++) ...[
              if (i > 0) const Divider(height: 1),
              () {
                final d = dorms[i];
                final count = users.where((u) => u.dormitoryId == d.id).length;
                final ratio = totalUsers == 0 ? 0.0 : (count / totalUsers).clamp(0.0, 1.0);
                final tint = d.isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB);
                return Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: tint.withValues(alpha: 0.12),
                        child: Text(d.isFemale ? 'K' : 'E', style: TextStyle(fontWeight: FontWeight.w800, color: tint, fontSize: 12)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                          Text(
                            '${d.typeLabel} Yurdu',
                            style: TextStyle(fontSize: 11.5, color: mutedTextColor(context)),
                          ),
                        ]),
                      ),
                      Pill('$count kişi', color: tint),
                    ]),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 5,
                        backgroundColor: tint.withValues(alpha: 0.12),
                        valueColor: AlwaysStoppedAnimation<Color>(tint),
                      ),
                    ),
                  ]),
                );
              }(),
            ],
          ]),
        ),
      ]),
    );
  }
}

class _MetricBox extends StatelessWidget {
  const _MetricBox({required this.label, required this.value, required this.color, this.onTap});
  final String label, value;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
            child: Column(children: [
              Text(value, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color)),
              const SizedBox(height: 2),
              Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w700)),
            ]),
          ),
        ),
      );
}

// =====================================================================
// 2. Yurtlar, Koordinatlar ve Çamaşır/Kurutma Kapasitesi Yönetimi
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
    final dryerCount = TextEditingController(text: '${existing?.dryerCount ?? 8}');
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
              TextField(controller: phone, decoration: const InputDecoration(labelText: 'İletişim Numarası')),
              const SizedBox(height: 10),
              TextField(controller: stop, decoration: const InputDecoration(labelText: 'En Yakın Durak')),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: count, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Çamaşır Makinesi'))),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: dryerCount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kurutma Makinesi'))),
              ]),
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
                dryerCount: int.tryParse(dryerCount.text) ?? 8,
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
                dryerCount: int.tryParse(dryerCount.text) ?? existing.dryerCount,
              ),
              success: 'Yurt bilgileri güncellendi',
            );
      if (done) {
        ref.invalidate(dormsProvider);
        if (existing != null) ref.invalidate(machinesProvider(existing.id));
      }
    }
    name.dispose();
    addr.dispose();
    district.dispose();
    phone.dispose();
    stop.dispose();
    lat.dispose();
    lng.dispose();
    count.dispose();
    dryerCount.dispose();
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
              final tint = d.isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB);
              return AuraCard(
                tint: tint,
                variant: i,
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: tint.withValues(alpha: 0.12),
                      child: Icon(Icons.apartment, color: tint),
                    ),
                    title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    subtitle: Text('${d.typeLabel} • ${d.laundryCount} çamaşır, ${d.dryerCount} kurutma\n${d.fullAddress}'),
                    isThreeLine: true,
                    trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _dormDialog(context, ref, d)),
                  ),
                ),
              );
            },
          ),
        ),
      );
}

// =====================================================================
// 3. Öğrenci & Yönetici Hesap Yönetimi (Yurt Memuru olmadan)
// =====================================================================
class _AdminUsersTab extends ConsumerStatefulWidget {
  const _AdminUsersTab();
  @override
  ConsumerState<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends ConsumerState<_AdminUsersTab> {
  UserRole? _roleFilter;
  String? _dormFilter;
  String _query = '';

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
        success: 'Kullanıcı bilgileri güncellendi',
      )) {
        ref.invalidate(adminProfilesProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dorms = ref.watch(dormsProvider).value ?? [];
    final dormMap = {for (final d in dorms) d.id: d.name};
    final q = _query.trim().toLowerCase();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(
            hintText: 'Ad veya e-posta ile ara…',
            prefixIcon: Icon(Icons.search, size: 20),
            isDense: true,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DropdownButtonFormField<String?>(
          initialValue: _dormFilter,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Yurda Göre Filtrele', isDense: true),
          items: [
            const DropdownMenuItem<String?>(value: null, child: Text('Tüm Yurtlar')),
            for (final d in dorms) DropdownMenuItem<String?>(value: d.id, child: Text(d.name, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: (v) => setState(() => _dormFilter = v),
        ),
      ),
      const SizedBox(height: 8),
      ChipBar<UserRole?>(
        options: const [null, UserRole.student, UserRole.admin],
        selected: _roleFilter,
        onSelected: (v) => setState(() => _roleFilter = v),
        label: (r) => switch (r) {
          null => 'Tümü',
          UserRole.student => 'Öğrenci',
          UserRole.admin => 'Yönetici',
        },
      ),
      Expanded(
        child: AsyncView<List<Profile>>(
          value: ref.watch(adminProfilesProvider),
          onRetry: () => ref.invalidate(adminProfilesProvider),
          builder: (all) {
            final filtered = all.where((u) {
              if (_roleFilter != null && u.role != _roleFilter) return false;
              if (_dormFilter != null && u.dormitoryId != _dormFilter) return false;
              if (q.isNotEmpty) {
                final hay = '${u.fullName ?? ''} ${u.email} ${u.username ?? ''}'.toLowerCase();
                if (!hay.contains(q)) return false;
              }
              return true;
            }).toList();
            if (filtered.isEmpty) {
              return const EmptyState(message: 'Eşleşen kullanıcı bulunamadı.', icon: Icons.people_outline);
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              itemCount: filtered.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final u = filtered[i];
                final tint = u.isBlocked ? AppColors.danger : (u.role == UserRole.admin ? AppColors.apricot : AppColors.primary);
                return AuraCard(
                  tint: tint,
                  variant: i,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: tint.withValues(alpha: 0.12),
                        child: Icon(u.isBlocked ? Icons.block : Icons.person_outline, color: tint),
                      ),
                      title: Row(children: [
                        Flexible(child: Text(u.fullName ?? u.email, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700))),
                        const SizedBox(width: 6),
                        Pill(u.role == UserRole.admin ? 'Yönetici' : 'Öğrenci', color: tint),
                        if (u.isEduVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded, size: 15, color: AppColors.primary),
                        ],
                      ]),
                      subtitle: Text('${u.username?.isNotEmpty == true ? '@${u.username} • ' : ''}${u.email}\n${dormMap[u.dormitoryId] ?? 'Yurt atanmamış'} • Güven: ${u.trustScore}/100${u.registeredViaGsb ? ' • GSB' : ''}${u.isBlocked ? ' • ENGELLİ' : ''}'),
                      isThreeLine: true,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Liyakat Puanı Yönetimi',
                            icon: Icon(
                              Icons.verified_user_outlined,
                              color: u.trustScore <= 50 ? AppColors.danger : AppColors.primary,
                            ),
                            onPressed: () => showAdminTrustScoreSheet(
                              context,
                              ref,
                              userId: u.id,
                              userName: u.fullName ?? u.email,
                              currentScore: u.trustScore,
                            ),
                          ),
                          IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _editUserDialog(context, u, dorms)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

// =====================================================================
// 4. Gelen Talepler (İletişim Formu & E-posta)
// =====================================================================
class _AdminModerationTab extends ConsumerStatefulWidget {
  const _AdminModerationTab();

  @override
  ConsumerState<_AdminModerationTab> createState() => _AdminModerationTabState();
}

class _AdminModerationTabState extends ConsumerState<_AdminModerationTab> {
  String _tab = 'dorm'; // dorm | reports | contact
  String _dormFilter = 'pending'; // pending | approved | rejected | all
  String _reportFilter = 'open'; // open | resolved | all
  String _filter = 'all'; // all | open | resolved

  @override
  Widget build(BuildContext context) {
    final allReqs = ref.watch(contactRequestsProvider);
    final dormReqsAsync = ref.watch(adminDormChangeRequestsProvider);
    final dormReqs = dormReqsAsync.value ?? const <DormChangeRequest>[];
    final reportsAsync = ref.watch(moderationReportsProvider);
    final reports = reportsAsync.value ?? const <ModerationReport>[];
    final pendingDormCount = dormReqs.where((r) => r.isPending).length;
    final openReportCount = reports.where((r) => r.status == 'open').length;
    final openContactCount = allReqs.where((r) => !r.isResolved).length;
    final muted = mutedTextColor(context);

    final list = switch (_filter) {
      'open' => allReqs.where((r) => !r.isResolved).toList(),
      'resolved' => allReqs.where((r) => r.isResolved).toList(),
      _ => allReqs,
    };

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: SizedBox(
          width: double.infinity,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'dorm',
                icon: const Icon(Icons.apartment_rounded, size: 16),
                label: Text('Yurt ($pendingDormCount)', overflow: TextOverflow.ellipsis),
              ),
              ButtonSegment(
                value: 'reports',
                icon: const Icon(Icons.flag_rounded, size: 16),
                label: Text('Şikayet ($openReportCount)', overflow: TextOverflow.ellipsis),
              ),
              ButtonSegment(
                value: 'contact',
                icon: const Icon(Icons.mail_outline_rounded, size: 16),
                label: Text('İletişim ($openContactCount)', overflow: TextOverflow.ellipsis),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (s) => setState(() => _tab = s.first),
          ),
        ),
      ),
      if (_tab == 'dorm') ...[
        const SizedBox(height: 6),
        ChipBar<String>(
          options: const ['pending', 'approved', 'rejected', 'all'],
          selected: _dormFilter,
          onSelected: (v) => setState(() => _dormFilter = v),
          label: (v) => switch (v) {
            'pending' => 'Bekleyen ($pendingDormCount)',
            'approved' => 'Onaylanan (${dormReqs.where((r) => r.isApproved).length})',
            'rejected' => 'Reddedilen (${dormReqs.where((r) => r.isRejected).length})',
            _ => 'Tümü (${dormReqs.length})',
          },
        ),
        Expanded(
          child: AsyncView<List<DormChangeRequest>>(
            value: dormReqsAsync,
            onRetry: () => ref.invalidate(adminDormChangeRequestsProvider),
            builder: (reqs) {
              final filtered = switch (_dormFilter) {
                'pending' => reqs.where((r) => r.isPending).toList(),
                'approved' => reqs.where((r) => r.isApproved).toList(),
                'rejected' => reqs.where((r) => r.isRejected).toList(),
                _ => reqs,
              };
              if (filtered.isEmpty) {
                return const EmptyState(
                  message: 'Bu filtrede yurt değişikliği talebi yok.',
                  icon: Icons.swap_horiz_rounded,
                );
              }
              final dormMap = ref.watch(dormMapProvider);
              final profiles = ref.watch(adminProfilesProvider).value ?? const <Profile>[];
              final profileMap = {for (final p in profiles) p.id: p};
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(adminDormChangeRequestsProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final r = filtered[i];
                    final student = profileMap[r.userId];
                    final curDorm = dormMap[r.currentDormId];
                    final reqDorm = dormMap[r.requestedDormId];
                    final statusColor = r.isApproved
                        ? AppColors.success
                        : (r.isRejected ? AppColors.danger : AppColors.apricot);
                    final statusText = r.isApproved
                        ? 'Onaylandı'
                        : (r.isRejected ? 'Reddedildi' : 'Beklemede');
                    return AuraCard(
                      tint: statusColor,
                      variant: i,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Text(
                                student?.fullName ?? 'Öğrenci',
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                              ),
                            ),
                            Pill(statusText, color: statusColor),
                          ]),
                          const SizedBox(height: 6),
                          Text(
                            '${curDorm?.name ?? 'Mevcut Yurt'} → ${reqDorm?.name ?? 'Hedef Yurt'}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                          ),
                          const SizedBox(height: 6),
                          Text(r.reason, style: const TextStyle(fontSize: 13, height: 1.35)),
                          if ((r.adminNote ?? '').isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text('Yönetici Notu: ${r.adminNote}', style: TextStyle(fontSize: 12, color: muted)),
                          ],
                          const SizedBox(height: 6),
                          Text(timeAgo(r.createdAt), style: TextStyle(fontSize: 11, color: muted)),
                          if (r.isPending) ...[
                            const SizedBox(height: 10),
                            Row(children: [
                              Expanded(
                                child: FilledButton.icon(
                                  style: FilledButton.styleFrom(backgroundColor: AppColors.success),
                                  onPressed: () async {
                                    if (await run(
                                      context,
                                      () => ref.read(coreRepoProvider).resolveDormChangeRequest(
                                            requestId: r.id,
                                            approve: true,
                                          ),
                                      success: 'Talep onaylandı ve öğrencinin yurdu güncellendi.',
                                    )) {
                                      ref.invalidate(adminDormChangeRequestsProvider);
                                      ref.invalidate(adminProfilesProvider);
                                    }
                                  },
                                  icon: const Icon(Icons.check_rounded, size: 17),
                                  label: const Text('Onayla'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                                  onPressed: () async {
                                    final noteCtrl = TextEditingController();
                                    final ok = await showDialog<bool>(
                                      context: context,
                                      builder: (d) => AlertDialog(
                                        title: const Text('Talebi Reddet'),
                                        content: TextField(
                                          controller: noteCtrl,
                                          maxLines: 2,
                                          decoration: const InputDecoration(
                                            labelText: 'Red Sebebi (isteğe bağlı)',
                                          ),
                                        ),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Vazgeç')),
                                          FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Reddet')),
                                        ],
                                      ),
                                    );
                                    final note = noteCtrl.text.trim();
                                    noteCtrl.dispose();
                                    if (ok != true || !context.mounted) return;
                                    if (await run(
                                      context,
                                      () => ref.read(coreRepoProvider).resolveDormChangeRequest(
                                            requestId: r.id,
                                            approve: false,
                                            adminNote: note,
                                          ),
                                      success: 'Talep reddedildi.',
                                    )) {
                                      ref.invalidate(adminDormChangeRequestsProvider);
                                    }
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 17),
                                  label: const Text('Reddet'),
                                ),
                              ),
                            ]),
                          ],
                        ]),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ] else if (_tab == 'reports') ...[
        const SizedBox(height: 6),
        ChipBar<String>(
          options: const ['open', 'resolved', 'all'],
          selected: _reportFilter,
          onSelected: (v) => setState(() => _reportFilter = v),
          label: (v) => switch (v) {
            'open' => 'Açık ($openReportCount)',
            'resolved' => 'Çözülen (${reports.where((r) => r.status != 'open').length})',
            _ => 'Tümü (${reports.length})',
          },
        ),
        Expanded(
          child: AsyncView<List<ModerationReport>>(
            value: reportsAsync,
            onRetry: () => ref.invalidate(moderationReportsProvider),
            builder: (allReports) {
              final filtered = switch (_reportFilter) {
                'open' => allReports.where((r) => r.status == 'open').toList(),
                'resolved' => allReports.where((r) => r.status != 'open').toList(),
                _ => allReports,
              };
              if (filtered.isEmpty) {
                return const EmptyState(
                  message: 'Bu filtrede bekleyen içerik şikayeti yok.',
                  icon: Icons.flag_outlined,
                );
              }
              final profiles = ref.watch(adminProfilesProvider).value ?? const <Profile>[];
              final profileMap = {for (final p in profiles) p.id: p};
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(moderationReportsProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final rep = filtered[i];
                    final reporter = rep.reporterId != null ? profileMap[rep.reporterId!] : null;
                    final reported = rep.reportedUserId != null ? profileMap[rep.reportedUserId!] : null;
                    final isOpen = rep.status == 'open';
                    final statusColor = isOpen
                        ? AppColors.danger
                        : (rep.status == 'resolved' ? AppColors.success : muted);
                    final statusText = isOpen
                        ? 'Açık'
                        : (rep.status == 'resolved' ? 'Kaldırıldı' : 'Kapatıldı');
                    return AuraCard(
                      tint: statusColor,
                      variant: i,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Pill(rep.targetLabel, color: Theme.of(context).colorScheme.primary),
                            const Spacer(),
                            Pill(statusText, color: statusColor),
                          ]),
                          const SizedBox(height: 8),
                          Text(
                            'Şikayet Eden: ${reporter?.fullName ?? rep.reporterId ?? 'Bilinmiyor'}${reporter != null ? ' (${reporter.trustScore}/100)' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Şikayet Edilen: ${reported?.fullName ?? rep.reportedUserId ?? 'Bilinmiyor / Silinmiş'}${reported != null ? ' (${reported.trustScore}/100)' : ''}',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                          const SizedBox(height: 6),
                          Text(rep.reason, style: const TextStyle(fontSize: 13, height: 1.35)),
                          if ((rep.screenshotUrl ?? '').isNotEmpty && !rep.screenshotUrl!.startsWith('demo://')) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                rep.screenshotUrl!,
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(timeAgo(rep.createdAt), style: TextStyle(fontSize: 11, color: muted)),
                          if (isOpen) ...[
                            const SizedBox(height: 10),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              FilledButton.icon(
                                style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                                onPressed: () async {
                                  if (await run(
                                    context,
                                    () => ref.read(communityRepoProvider).resolveReport(rep, removeTarget: true),
                                    success: 'İçerik kaldırıldı ve şikayet çözüldü.',
                                  )) {
                                    ref.invalidate(moderationReportsProvider);
                                    ref.invalidate(placesProvider);
                                    ref.invalidate(forumTopicsProvider);
                                    ref.invalidate(mezatItemsProvider);
                                  }
                                },
                                icon: const Icon(Icons.delete_outline, size: 16),
                                label: const Text('İçeriği Kaldır'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  if (await run(
                                    context,
                                    () => ref.read(communityRepoProvider).resolveReport(rep, removeTarget: false),
                                    success: 'Şikayet kapatıldı.',
                                  )) {
                                    ref.invalidate(moderationReportsProvider);
                                  }
                                },
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: const Text('Şikayeti Kapat'),
                              ),
                              if (reported != null)
                                OutlinedButton.icon(
                                  onPressed: () => showAdminTrustScoreSheet(
                                    context,
                                    ref,
                                    userId: reported.id,
                                    userName: reported.fullName ?? 'Şikayet Edilen',
                                    currentScore: reported.trustScore,
                                    sourceType: 'report',
                                    sourceId: rep.id,
                                    defaultReason: '${rep.targetLabel} şikayeti: ${rep.reason}',
                                  ),
                                  icon: const Icon(Icons.shield_outlined, size: 16),
                                  label: const Text('Puan: Şikayet Edilen'),
                                ),
                              if (reporter != null)
                                OutlinedButton.icon(
                                  onPressed: () => showAdminTrustScoreSheet(
                                    context,
                                    ref,
                                    userId: reporter.id,
                                    userName: reporter.fullName ?? 'Şikayet Eden',
                                    currentScore: reporter.trustScore,
                                    sourceType: 'report',
                                    sourceId: rep.id,
                                    defaultReason: 'Asılsız ${rep.targetLabel} şikayeti',
                                  ),
                                  icon: const Icon(Icons.gpp_bad_outlined, size: 16),
                                  label: const Text('Puan: Asılsız Şikayetçi'),
                                ),
                            ]),
                          ],
                        ]),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ] else ...[
        const SizedBox(height: 6),
        ChipBar<String>(
          options: const ['all', 'open', 'resolved'],
          selected: _filter,
          onSelected: (v) => setState(() => _filter = v),
          label: (v) => switch (v) {
            'open' => 'Açık (${allReqs.where((r) => !r.isResolved).length})',
            'resolved' => 'Çözüldü (${allReqs.where((r) => r.isResolved).length})',
            _ => 'Tümü (${allReqs.length})',
          },
        ),
        Expanded(
        child: list.isEmpty
            ? const EmptyState(
                message: 'Henüz iletişim formu veya e-posta üzerinden gelen talep yok.',
                icon: Icons.inbox_outlined,
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final req = list[i];
                  final isEmail = req.channel == 'email';
                  return AuraCard(
                    tint: req.isResolved ? AppColors.success : AppColors.info,
                    variant: i,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Pill(isEmail ? 'E-posta' : 'Form', color: isEmail ? AppColors.apricot : AppColors.info),
                          const SizedBox(width: 6),
                          Pill(req.subject, color: AppColors.primary),
                          const Spacer(),
                          Pill(req.isResolved ? 'Çözüldü' : 'Açık', color: req.isResolved ? AppColors.success : AppColors.apricot),
                        ]),
                        const SizedBox(height: 8),
                        Text(
                          '${req.userName}${req.dormName.isEmpty ? '' : ' • ${req.dormName}'}',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                        if (req.contactInfo.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text('İletişim: ${req.contactInfo}', style: TextStyle(fontSize: 11.5, color: muted)),
                        ],
                        const SizedBox(height: 6),
                        Text(req.message, style: const TextStyle(fontSize: 13, height: 1.35)),
                        if (req.adminReply.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text('Yönetici Yanıtı: ${req.adminReply}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(minimumSize: const Size(140, 36)),
                            onPressed: () async {
                              final replyCtrl = TextEditingController(text: req.adminReply);
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (c) => AlertDialog(
                                  title: Text(req.isResolved ? 'Yanıtı Düzenle' : 'Talebi Yanıtla & Çöz'),
                                  content: TextField(
                                    controller: replyCtrl,
                                    maxLines: 3,
                                    decoration: const InputDecoration(
                                      labelText: 'Öğrenciye Gönderilecek Yanıt',
                                      hintText: 'Örn. Talebin incelendi ve çözüme kavuşturuldu.',
                                    ),
                                  ),
                                  actions: [
                                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(c, true),
                                      child: Text(req.isResolved ? 'Yanıtı Güncelle' : 'Gönder & Çöz'),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true && context.mounted) {
                                final reply = replyCtrl.text.trim();
                                await ref.read(contactRequestsProvider.notifier).resolve(req.id, reply: reply);
                                if (req.userId.isNotEmpty) {
                                  await ref.read(coreRepoProvider).sendAdminNotification(
                                        userId: req.userId,
                                        title: req.isResolved
                                            ? 'Talep Yanıtı Güncellendi (${req.subject})'
                                            : 'Talebiniz Yanıtlandı (${req.subject})',
                                        body: reply.isEmpty ? 'İletişim talebiniz yönetici tarafından çözüldü olarak işaretlendi.' : reply,
                                      );
                                  ref.invalidate(adminSentNotificationsProvider);
                                }
                                if (context.mounted) {
                                  toast(context, req.isResolved ? 'Yanıt güncellendi.' : 'Talep çözüldü ve öğrenciye bildirim gönderildi.');
                                }
                              }
                              replyCtrl.dispose();
                            },
                            icon: Icon(req.isResolved ? Icons.edit_outlined : Icons.reply_rounded, size: 17),
                            label: Text(req.isResolved ? 'Yanıtı Düzenle' : 'Yanıtla & Çöz'),
                          ),
                        ),
                      ]),
                    ),
                  );
                },
              ),
      ),
      ],
    ]);
  }
}
