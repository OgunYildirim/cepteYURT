import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/meals_screen.dart';
import '../modules/notifications_screen.dart';
import 'staff_admin.dart';
import 'staff_announcements.dart';
import 'staff_meals.dart';
import 'staff_tickets.dart';

/// Memurun (veya yöneticinin) çalıştığı yurt. Yönetici için seçilebilir.
class StaffDormNotifier extends Notifier<String?> {
  @override
  String? build() => ref.watch(profileProvider.select((p) => p.value?.dormitoryId));
  void set(String? id) => state = id;
}

final staffDormProvider = NotifierProvider<StaffDormNotifier, String?>(StaffDormNotifier.new);

/// Personel Yönetim Paneli — 3 sekme (öğrenci sosyal alanları görünmez)
class StaffShell extends ConsumerStatefulWidget {
  const StaffShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  ConsumerState<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends ConsumerState<StaffShell> {
  late int _index = widget.initialIndex;

  Future<void> _editContact(Dormitory d) async {
    final phone = TextEditingController(text: d.phone ?? '');
    final address = TextEditingController(text: d.address);
    final stop = TextEditingController(text: d.nearestStop ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Yurt iletişim bilgileri'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Danışma telefonu')),
            const SizedBox(height: 12),
            TextField(controller: address, maxLines: 2, decoration: const InputDecoration(labelText: 'Açık adres')),
            const SizedBox(height: 12),
            TextField(controller: stop, decoration: const InputDecoration(labelText: 'En yakın durak')),
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet'))],
      ),
    );
    if (ok == true && mounted) {
      if (await run(context, () => ref.read(coreRepoProvider).updateDormContact(d.id, phone: phone.text.trim(), address: address.text.trim(), nearestStop: stop.text.trim()), success: 'Güncellendi')) {
        ref.invalidate(dormsProvider);
      }
    }
    phone.dispose();
    address.dispose();
    stop.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final dorms = ref.watch(dormsProvider).value ?? [];
    final dormId = ref.watch(staffDormProvider);
    final dorm = dorms.where((d) => d.id == dormId).firstOrNull;
    final isAdmin = me.role == UserRole.admin;
    final titles = [
      'Gelen Talepler',
      'Duyuru & Tesis',
      'Yemek & Kantin',
      if (isAdmin) 'Yönetim & Moderasyon',
    ];
    final safeIndex = _index >= titles.length ? 0 : _index;

    Widget body;
    if (dormId == null) {
      body = EmptyState(message: isAdmin ? 'Yönetmek için üstten bir yurt seçin.' : 'Hesabınıza henüz bir yurt atanmamış. Sistem yöneticisiyle iletişime geçin.', icon: Icons.apartment_outlined);
    } else {
      body = IndexedStack(index: safeIndex, children: [
        StaffTicketsTab(isAdmin: isAdmin),
        StaffAnnouncementsTab(dormId: dormId),
        StaffMealsTab(dormId: dormId),
        if (isAdmin) const StaffAdminTab(),
      ]);
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titles[safeIndex], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          Text(isAdmin ? 'Sistem Yöneticisi • ${dorm?.name ?? ''}' : (dorm?.name ?? 'Yurt Memuru'), style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ]),
        actions: [
          if (isAdmin)
            PopupMenuButton<String>(
              icon: const Icon(Icons.apartment),
              tooltip: 'Yurt seç',
              onSelected: (v) => ref.read(staffDormProvider.notifier).set(v),
              itemBuilder: (_) => [for (final d in dorms) CheckedPopupMenuItem(value: d.id, checked: d.id == dormId, child: Text(d.name))],
            ),
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'contact' && dorm != null) await _editContact(dorm);
              if (v == 'logout') {
                if (ref.read(demoModeProvider)) {
                  ref.read(demoModeProvider.notifier).disable();
                } else {
                  await ref.read(coreRepoProvider).signOut();
                }
              }
            },
            itemBuilder: (_) => [
              if (dorm != null) const PopupMenuItem(value: 'contact', child: Text('Yurt iletişim bilgilerini güncelle')),
              const PopupMenuItem(value: 'logout', child: Text('Çıkış yap')),
            ],
          ),
        ],
      ),
      body: body,
      bottomNavigationBar: NavigationBar(
        selectedIndex: safeIndex,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment, color: AppColors.primary), label: 'Talepler'),
          const NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign, color: AppColors.primary), label: 'Duyuru & Tesis'),
          const NavigationDestination(icon: Icon(Icons.restaurant_outlined), selectedIcon: Icon(Icons.restaurant, color: AppColors.primary), label: 'Yemek & Kantin'),
          if (isAdmin)
            const NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), selectedIcon: Icon(Icons.admin_panel_settings, color: AppColors.primary), label: 'Yönetim'),
        ],
      ),
    );
  }
}

/// Memur raporu için son 7 gün (bugün dahil) yemekleri
final recentMealsProvider = FutureProvider.autoDispose.family<List<Meal>, String>((ref, dormId) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return ref.watch(coreRepoProvider).meals(dormId, today.subtract(const Duration(days: 6)), today.add(const Duration(days: 6)));
});

// weekMealsProvider yeniden dışa aktarım (menü yönetimi sekmesi kullanır)
final staffWeekMealsProvider = weekMealsProvider;
