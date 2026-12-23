import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/core.dart';
import '../home/home_screen.dart';
import '../modules/duty_pharmacies_screen.dart';
import '../modules/gsb_wifi_connect_screen.dart';
import '../modules/meals_screen.dart';
import '../modules/tickets_screens.dart';
import '../profile/profile_screen.dart';
import '../services/services_screen.dart';
import '../square/square_screen.dart';
import 'student_drawer.dart';

/// Öğrenci ana kabuğu — ortasında hızlı işlemler düğmeli **NotchDock** alt çubuğu
/// ve sol üç çizgi (**Drawer**) menüsü içerir.
class StudentShell extends ConsumerStatefulWidget {
  const StudentShell({super.key, this.initialIndex = 0});
  final int initialIndex;
  @override
  ConsumerState<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends ConsumerState<StudentShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late int _index = widget.initialIndex;

  void goTo(int i) => setState(() => _index = i);
  void openDrawer() => _scaffoldKey.currentState?.openDrawer();

  void _openQuickDockSheet(BuildContext context) {
    final isEn = AppI18n.isEn(context);
    final muted = mutedTextColor(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              isEn ? 'Quick Actions' : 'Hızlı İşlemler',
              style: Theme.of(c).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              isEn ? 'One-tap access to key dorm tools' : 'Sık kullanılan yurt araçlarına tek dokunuşla ulaş',
              style: TextStyle(fontSize: 12, color: muted),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: _QuickSheetTile(
                  icon: Icons.wifi_tethering_rounded,
                  tint: AppColors.info,
                  label: isEn ? 'Auto GSB Wi-Fi' : 'Otomatik GSB Wi-Fi',
                  onTap: () {
                    Navigator.pop(c);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const GsbWifiConnectScreen()));
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickSheetTile(
                  icon: Icons.restaurant_menu_rounded,
                  tint: AppColors.apricot,
                  label: isEn ? 'Daily Menu' : 'Yemek Menüsü',
                  onTap: () {
                    Navigator.pop(c);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const MealsScreen()));
                  },
                ),
              ),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: _QuickSheetTile(
                  icon: Icons.build_circle_outlined,
                  tint: AppColors.primary,
                  label: isEn ? 'Report Issue' : 'Arıza Bildir',
                  onTap: () {
                    Navigator.pop(c);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const TicketFormScreen(kind: 'ariza')));
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickSheetTile(
                  icon: Icons.local_pharmacy_outlined,
                  tint: AppColors.danger,
                  label: isEn ? 'Duty Pharmacy' : 'Nöbetçi Eczane',
                  onTap: () {
                    Navigator.pop(c);
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const DutyPharmaciesScreen()));
                  },
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(
        onOpenServices: () => goTo(1),
        onOpenProfile: () => goTo(3),
        onOpenMenu: openDrawer,
      ),
      ServicesScreen(onOpenMenu: openDrawer),
      SquareScreen(onOpenMenu: openDrawer),
      ProfileScreen(onOpenMenu: openDrawer),
    ];

    final scheme = Theme.of(context).colorScheme;
    final border = subtleBorderColor(context);

    return Scaffold(
      key: _scaffoldKey,
      drawer: StudentDrawer(selectedIndex: _index, onSelectTab: goTo),
      body: IndexedStack(index: _index, children: pages),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        heroTag: 'notch-dock-fab',
        tooltip: AppI18n.t(context, 'Hızlı İşlemler', 'Quick Actions'),
        elevation: 2,
        shape: const CircleBorder(),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openQuickDockSheet(context),
        child: const Icon(Icons.bolt_rounded, size: 26),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: border, width: 0.8)),
        ),
        child: BottomAppBar(
          height: 66,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          color: scheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: const CircularNotchedRectangle(),
          notchMargin: 8,
          child: Row(children: [
            _NotchNavItem(
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded,
              label: AppI18n.t(context, 'Ana Sayfa', 'Home'),
              selected: _index == 0,
              onTap: () => goTo(0),
            ),
            _NotchNavItem(
              icon: Icons.grid_view_outlined,
              selectedIcon: Icons.grid_view_rounded,
              label: AppI18n.t(context, 'Hizmetler', 'Services'),
              selected: _index == 1,
              onTap: () => goTo(1),
            ),
            const SizedBox(width: 56),
            _NotchNavItem(
              icon: Icons.groups_outlined,
              selectedIcon: Icons.groups_rounded,
              label: AppI18n.t(context, 'Meydan', 'Square'),
              selected: _index == 2,
              onTap: () => goTo(2),
            ),
            _NotchNavItem(
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded,
              label: AppI18n.t(context, 'Profil', 'Profile'),
              selected: _index == 3,
              onTap: () => goTo(3),
            ),
          ]),
        ),
      ),
    );
  }
}

class _NotchNavItem extends StatelessWidget {
  const _NotchNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final color = selected ? scheme.primary : muted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              color: selected ? scheme.primary.withValues(alpha: 0.12) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(selected ? selectedIcon : icon, size: 21, color: color),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: color,
            ),
          ),
        ]),
      ),
    );
  }
}

class _QuickSheetTile extends StatelessWidget {
  const _QuickSheetTile({
    required this.icon,
    required this.tint,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: tint, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ),
        ),
      );
}
