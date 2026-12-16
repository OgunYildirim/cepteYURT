import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../auth/profile_setup_screen.dart';
import '../modules/chat_screens.dart';
import '../modules/duty_pharmacies_screen.dart';
import '../modules/gsb_wifi_connect_screen.dart';
import '../modules/leave_screen.dart';
import '../modules/meals_screen.dart';
import '../modules/notifications_screen.dart';

/// Sol üst üç çizgi (**Drawer**) menüsü:
/// Profil özeti, ana bölümler, sık kullanılan araçlar, tema anahtarı ve güvenli çıkış.
class StudentDrawer extends ConsumerWidget {
  const StudentDrawer({
    super.key,
    required this.selectedIndex,
    required this.onSelectTab,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelectTab;

  void _open(BuildContext context, Widget page) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final dormId = me.dormitoryId;
    final dorm = dormId == null ? null : ref.watch(dormMapProvider)[dormId];
    final blocks = dormId == null ? const [] : (ref.watch(blocksProvider(dormId)).value ?? const []);
    final blockName = blocks.where((b) => b.id == me.blockId).map((b) => b.name).firstOrNull;
    final unread = ref.watch(unreadProvider).value ?? 0;
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final muted = mutedTextColor(context);

    final subtitle = [
      dorm?.name ?? '',
      ?blockName,
      if (me.roomNo != null && me.roomNo!.isNotEmpty) 'Oda ${me.roomNo}',
    ].where((s) => s.isNotEmpty).join(' • ');

    return Drawer(
      child: SafeArea(
        child: Column(children: [
          // Üst profil kartı
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                Navigator.pop(context);
                onSelectTab(3);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primarySoft],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        me.firstName.isEmpty ? '?' : me.firstName[0].toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 19),
                      ),
                    ),
                    const Spacer(),
                    if (me.isEduVerified)
                      const Pill('Doğrulanmış', color: Colors.white, icon: Icons.verified)
                    else
                      const Pill('cepteYURT', color: Colors.white),
                  ]),
                  const SizedBox(height: 12),
                  Text(
                    (me.fullName ?? '').isEmpty ? me.email : me.fullName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15.5),
                  ),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 11.8, height: 1.3),
                    ),
                  ],
                ]),
              ),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              children: [
                _SectionLabel('Menü', muted),
                _DrawerItem(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: 'Ana Sayfa',
                  selected: selectedIndex == 0,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(0);
                  },
                ),
                _DrawerItem(
                  icon: Icons.grid_view_outlined,
                  selectedIcon: Icons.grid_view_rounded,
                  label: 'Hizmetler',
                  selected: selectedIndex == 1,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(1);
                  },
                ),
                _DrawerItem(
                  icon: Icons.groups_outlined,
                  selectedIcon: Icons.groups_rounded,
                  label: 'Öğrenci Meydanı',
                  selected: selectedIndex == 2,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(2);
                  },
                ),
                _DrawerItem(
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  label: 'Profil & Taleplerim',
                  selected: selectedIndex == 3,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(3);
                  },
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 8, horizontal: 6), child: Divider()),
                _SectionLabel('Hızlı Araçlar', muted),
                _DrawerItem(
                  icon: Icons.notifications_outlined,
                  label: 'Bildirimler',
                  trailing: unread > 0 ? Pill('$unread yeni', color: AppColors.apricot) : null,
                  onTap: () => _open(context, const NotificationsScreen()),
                ),
                _DrawerItem(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'Sohbetlerim',
                  onTap: () => _open(context, const ConversationsScreen()),
                ),
                _DrawerItem(
                  icon: Icons.restaurant_menu_rounded,
                  label: 'Yemek Menüsü',
                  onTap: () => _open(context, const MealsScreen()),
                ),
                _DrawerItem(
                  icon: Icons.wifi_tethering_rounded,
                  label: 'Otomatik GSB Wi-Fi',
                  onTap: () => _open(context, const GsbWifiConnectScreen()),
                ),
                _DrawerItem(
                  icon: Icons.local_pharmacy_outlined,
                  label: 'Malatya Nöbetçi Eczane',
                  onTap: () => _open(context, const DutyPharmaciesScreen()),
                ),
                _DrawerItem(
                  icon: Icons.event_available_outlined,
                  label: 'İzin Sayacı & Notlarım',
                  onTap: () => _open(context, const LeaveScreen()),
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 8, horizontal: 6), child: Divider()),
                _SectionLabel('Hesap', muted),
                _DrawerItem(
                  icon: Icons.edit_outlined,
                  label: 'Profili Düzenle',
                  onTap: () => _open(context, const ProfileSetupScreen(edit: true)),
                ),
                ListTile(
                  dense: true,
                  leading: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
                  title: Text(isDark ? 'Açık Tema' : 'Koyu Tema', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                  trailing: Switch(
                    value: isDark,
                    onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                ),
              ],
            ),
          ),

          // Alt çıkış alanı
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            child: Column(children: [
              const Divider(),
              const SizedBox(height: 6),
              ListTile(
                dense: true,
                leading: const Icon(Icons.logout_rounded, size: 20, color: AppColors.danger),
                title: const Text(
                  'Çıkış Yap',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.danger),
                ),
                onTap: () async {
                  Navigator.pop(context);
                  if (await confirm(context, 'Çıkış yapılsın mı?', ok: 'Çıkış Yap')) {
                    if (ref.read(demoModeProvider)) {
                      ref.read(demoModeProvider.notifier).disable();
                    } else {
                      await ref.read(coreRepoProvider).signOut();
                    }
                  }
                },
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, this.color);
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: color),
        ),
      );
}

class _DrawerItem extends StatelessWidget {
  const _DrawerItem({
    required this.icon,
    this.selectedIcon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.trailing,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListTile(
      dense: true,
      selected: selected,
      selectedTileColor: primary.withValues(alpha: 0.1),
      leading: Icon(
        selected ? (selectedIcon ?? icon) : icon,
        size: 20,
        color: selected ? primary : mutedTextColor(context),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? primary : null,
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
