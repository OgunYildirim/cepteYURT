import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../home/home_screen.dart';
import '../profile/profile_screen.dart';
import '../services/services_screen.dart';
import '../square/square_screen.dart';
import 'student_drawer.dart';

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
    final border = subtleBorderColor(context);
    return Scaffold(
      key: _scaffoldKey,
      drawer: StudentDrawer(selectedIndex: _index, onSelectTab: goTo),
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: border, width: 1))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: goTo,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Ana Sayfa'),
            NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded), label: 'Hizmetler'),
            NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups_rounded), label: 'Meydan'),
            NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded), label: 'Profil'),
          ],
        ),
      ),
    );
  }
}
