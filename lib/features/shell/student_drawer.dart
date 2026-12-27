import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../auth/profile_setup_screen.dart';
import '../profile/appearance_screen.dart';
import '../profile/blocked_users_screen.dart';
import '../modules/chat_screens.dart';
import '../modules/contact_screen.dart';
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
    final locale = ref.watch(localeProvider);
    final isEn = locale.languageCode == 'en';
    final muted = mutedTextColor(context);

    final subtitle = [
      dorm?.name ?? '',
      ?blockName,
      if (me.roomNo != null && me.roomNo!.isNotEmpty) 'Oda ${me.roomNo}',
    ].where((s) => s.isNotEmpty).join(' • ');

    return Drawer(
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        // Login ekranıyla uyumlu dalgalı auralı üst profil alanı
        InkWell(
          onTap: () {
            Navigator.pop(context);
            onSelectTab(3);
          },
          child: AuraHeader(
            style: AuraStyle.leftSweep,
            seedColor: ref.watch(appearanceProvider).seedColor,
            height: 146,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    me.firstName.isEmpty ? '?' : me.firstName[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 19),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.verified_user_outlined, size: 12.5, color: Colors.white),
                            const SizedBox(width: 4),
                            Text(
                              'Güven Skoru: ${me.trustScore}',
                              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                            ),
                          ]),
                        ),
                        if (me.isEduVerified)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.verified, size: 13, color: Colors.white),
                              SizedBox(width: 4),
                              Text('Doğrulanmış', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                            ]),
                          )
                        else
                          ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: Image.asset('assets/images/logo.png', width: 32, height: 32, fit: BoxFit.cover),
                          ),
                      ]),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Text(
                (me.fullName ?? '').isEmpty ? me.email : me.fullName!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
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

        Expanded(
          child: SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              children: [
                _SectionLabel(AppI18n.t(context, 'Menü', 'Menu'), muted),
                _DrawerItem(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: AppI18n.t(context, 'Ana Sayfa', 'Home'),
                  selected: selectedIndex == 0,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(0);
                  },
                ),
                _DrawerItem(
                  icon: Icons.grid_view_outlined,
                  selectedIcon: Icons.grid_view_rounded,
                  label: AppI18n.t(context, 'Hizmetler', 'Services'),
                  selected: selectedIndex == 1,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(1);
                  },
                ),
                _DrawerItem(
                  icon: Icons.groups_outlined,
                  selectedIcon: Icons.groups_rounded,
                  label: AppI18n.t(context, 'Öğrenci Meydanı', 'Student Square'),
                  selected: selectedIndex == 2,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(2);
                  },
                ),
                _DrawerItem(
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  label: AppI18n.t(context, 'Profil & Taleplerim', 'Profile & Requests'),
                  selected: selectedIndex == 3,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectTab(3);
                  },
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 8, horizontal: 6), child: Divider()),
                _SectionLabel(AppI18n.t(context, 'Hızlı Araçlar', 'Quick Tools'), muted),
                _DrawerItem(
                  icon: Icons.notifications_outlined,
                  label: AppI18n.t(context, 'Bildirimler', 'Notifications'),
                  trailing: unread > 0 ? Pill('$unread ${isEn ? "new" : "yeni"}', color: AppColors.apricot) : null,
                  onTap: () => _open(context, const NotificationsScreen()),
                ),
                _DrawerItem(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: AppI18n.t(context, 'Sohbetlerim', 'My Chats'),
                  onTap: () => _open(context, const ConversationsScreen()),
                ),
                _DrawerItem(
                  icon: Icons.restaurant_menu_rounded,
                  label: AppI18n.t(context, 'Yemek Menüsü', 'Daily Menu'),
                  onTap: () => _open(context, const MealsScreen()),
                ),
                _DrawerItem(
                  icon: Icons.wifi_tethering_rounded,
                  label: AppI18n.t(context, 'Otomatik GSB Wi-Fi', 'Auto GSB Wi-Fi'),
                  onTap: () => _open(context, const GsbWifiConnectScreen()),
                ),
                _DrawerItem(
                  icon: Icons.local_pharmacy_outlined,
                  label: AppI18n.t(context, 'Malatya Nöbetçi Eczane', 'Duty Pharmacies'),
                  onTap: () => _open(context, const DutyPharmaciesScreen()),
                ),
                _DrawerItem(
                  icon: Icons.event_available_outlined,
                  label: AppI18n.t(context, 'İzin Sayacı & Notlarım', 'Leave & Notes'),
                  onTap: () => _open(context, const LeaveScreen()),
                ),
                _DrawerItem(
                  icon: Icons.support_agent_outlined,
                  label: AppI18n.t(context, 'İletişim & Destek', 'Contact & Support'),
                  onTap: () => _open(context, const ContactScreen()),
                ),
                const Padding(padding: EdgeInsets.symmetric(vertical: 8, horizontal: 6), child: Divider()),
                _SectionLabel(AppI18n.t(context, 'Hesap', 'Account'), muted),
                _DrawerItem(
                  icon: Icons.edit_outlined,
                  label: AppI18n.t(context, 'Profili Düzenle', 'Edit Profile'),
                  onTap: () => _open(context, const ProfileSetupScreen(edit: true)),
                ),
                _DrawerItem(
                  icon: Icons.block_rounded,
                  label: AppI18n.t(context, 'Engellenen Kullanıcılar', 'Blocked Users'),
                  onTap: () => _open(context, const BlockedUsersScreen()),
                ),
                _DrawerItem(
                  icon: Icons.palette_outlined,
                  label: AppI18n.t(context, 'Görünüm & Ayarlar', 'Appearance'),
                  onTap: () => _open(context, const AppearanceScreen()),
                ),
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.translate_rounded, size: 20),
                  title: Text(AppI18n.t(context, 'Dil', 'Language'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                  trailing: SegmentedButton<String>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    segments: const [
                      ButtonSegment(value: 'tr', label: Text('TR', style: TextStyle(fontSize: 11.5))),
                      ButtonSegment(value: 'en', label: Text('EN', style: TextStyle(fontSize: 11.5))),
                    ],
                    selected: {isEn ? 'en' : 'tr'},
                    onSelectionChanged: (s) => ref.read(localeProvider.notifier).setLanguage(s.first),
                  ),
                ),
                ListTile(
                  dense: true,
                  leading: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
                  title: Text(
                    isDark ? AppI18n.t(context, 'Açık Tema', 'Light Mode') : AppI18n.t(context, 'Koyu Tema', 'Dark Mode'),
                    style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
                  ),
                  trailing: Switch(
                    value: isDark,
                    onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
                  ),
                  onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                ),
              ],
            ),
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
                title: Text(
                  AppI18n.t(context, 'Çıkış Yap', 'Sign Out'),
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.danger),
                ),
                onTap: () async {
                  final rootCtx = Navigator.of(context, rootNavigator: true).context;
                  final isDemo = ref.read(demoModeProvider);
                  final demoNotifier = ref.read(demoModeProvider.notifier);
                  final repo = ref.read(coreRepoProvider);
                  final q = AppI18n.t(context, 'Çıkış yapılsın mı?', 'Sign out of your account?');
                  final ok = AppI18n.t(context, 'Çıkış Yap', 'Sign Out');
                  Navigator.pop(context);
                  if (await confirm(rootCtx, q, ok: ok)) {
                    if (isDemo) {
                      demoNotifier.disable();
                    } else {
                      await repo.signOut();
                    }
                  }
                },
              ),
            ]),
          ),
        ]),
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
