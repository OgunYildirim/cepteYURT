import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/meals_screen.dart';
import '../modules/notifications_screen.dart';
import 'staff_announcements.dart';
import 'staff_meals.dart';
import 'staff_tickets.dart';

/// Yurt Memuru Paneli — Öğrenci ve Sistem Yöneticisi arayüzlerinden tamamen ayrı.
/// Tam 3 operasyonel sekme: Gelen Talepler, Duyuru & Tesis, Yemek & Kantin.
/// Sosyal alanlara (Becayiş, İkinci El, Yol Arkadaşı, Sohbet) erişim yoktur.
class StaffShell extends ConsumerStatefulWidget {
  const StaffShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  ConsumerState<StaffShell> createState() => _StaffShellState();
}

class _StaffShellState extends ConsumerState<StaffShell> {
  static const _brandColor = Color(0xFF1E3A5F);
  late int _index = widget.initialIndex.clamp(0, 2);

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
            TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'İletişim numarası')),
            const SizedBox(height: 12),
            TextField(controller: address, maxLines: 2, decoration: const InputDecoration(labelText: 'Açık adres')),
            const SizedBox(height: 12),
            TextField(controller: stop, decoration: const InputDecoration(labelText: 'En yakın durak')),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(c, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok == true && mounted) {
      if (await run(context, () => ref.read(coreRepoProvider).updateDormContact(d.id, phone: phone.text.trim(), address: address.text.trim(), nearestStop: stop.text.trim()), success: 'İletişim bilgileri güncellendi')) {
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
    final dormId = me.dormitoryId;
    final dorm = dorms.where((d) => d.id == dormId).firstOrNull;
    const titles = ['Gelen Talepler', 'Duyuru & Tesis', 'Yemek & Kantin'];

    final body = dormId == null
        ? const EmptyState(
            message: 'Hesabınıza henüz bir yurt atanmamış. Sistem yöneticisiyle iletişime geçin.',
            icon: Icons.apartment_outlined,
          )
        : IndexedStack(index: _index, children: [
            StaffTicketsTab(dormId: dormId),
            StaffAnnouncementsTab(dormId: dormId),
            StaffMealsTab(dormId: dormId),
          ]);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: _brandColor,
        foregroundColor: Colors.white,
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titles[_index], style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.white)),
          Text(
            'Yurt Memuru Paneli • ${dorm?.name ?? 'Atama Bekleniyor'}',
            style: const TextStyle(fontSize: 11.5, color: Colors.white70),
            overflow: TextOverflow.ellipsis,
          ),
        ]),
        actions: [
          IconButton(
            tooltip: 'Bildirimler',
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          ),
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
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.assignment_outlined), selectedIcon: Icon(Icons.assignment, color: _brandColor), label: 'Talepler'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), selectedIcon: Icon(Icons.campaign, color: _brandColor), label: 'Duyuru & Tesis'),
          NavigationDestination(icon: Icon(Icons.restaurant_outlined), selectedIcon: Icon(Icons.restaurant, color: _brandColor), label: 'Yemek & Kantin'),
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

// weekMealsProvider yeniden dışa aktarım
final staffWeekMealsProvider = weekMealsProvider;
