import 'package:flutter/material.dart';

import '../../core/core.dart';
import '../../models/models.dart';
import '../modules/chat_screens.dart';
import '../modules/forum_screens.dart';
import '../modules/mezat_screens.dart';
import '../modules/places_screen.dart';
import '../modules/posts_screens.dart';
import '../modules/swap_screens.dart';

/// Sekme 3 — Öğrenci Meydanı: Becayiş, İkinci El, Yol Arkadaşı, Ortak Sipariş
/// ve diğer öğrenci topluluk alanları (Yurt memurlarına tamamen kapalı).
class SquareScreen extends StatelessWidget {
  const SquareScreen({super.key, this.onOpenMenu});
  final VoidCallback? onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return DefaultTabController(
      length: 10,
      child: Scaffold(
        appBar: AppBar(
          leading: onOpenMenu == null
              ? null
              : IconButton(
                  tooltip: 'Menü',
                  icon: const Icon(Icons.menu_rounded),
                  onPressed: onOpenMenu,
                ),
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Öğrenci Meydanı', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17.5)),
            Text('Yalnızca öğrencilere açık sosyal alan', style: TextStyle(fontSize: 11, color: muted, fontWeight: FontWeight.w400)),
          ]),
          actions: [
            IconButton(
              tooltip: 'Sohbetlerim',
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConversationsScreen())),
              icon: const Icon(Icons.chat_bubble_outline_rounded),
            ),
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Center(child: Pill('Memura Kapalı', color: AppColors.community, icon: Icons.lock_outline)),
            ),
          ],
          bottom: const TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
            Tab(text: 'Toplu Forum'),
            Tab(text: 'Mezat'),
            Tab(text: 'Becayiş (Nakil)'),
            Tab(text: 'İkinci El'),
            Tab(text: 'Yol Arkadaşı'),
            Tab(text: 'Ortak Sipariş'),
            Tab(text: 'Ödünç & Acil'),
            Tab(text: 'Kargo'),
            Tab(text: 'Oyun & Spor'),
            Tab(text: 'Yetenek & Mekan'),
          ]),
        ),
        body: const TabBarView(children: [
          ForumScreen(embedded: true),
          MezatScreen(embedded: true),
          SwapScreen(embedded: true),
          PostsScreen(kind: PostKind.secondHand, embedded: true),
          PostsScreen(kind: PostKind.ride, embedded: true),
          PostsScreen(kind: PostKind.groupOrder, embedded: true),
          PostsScreen(kind: PostKind.borrow, embedded: true),
          PostsScreen(kind: PostKind.cargo, embedded: true),
          PostsScreen(kind: PostKind.game, embedded: true),
          _SkillAndPlacesTab(),
        ]),
      ),
    );
  }
}

class _SkillAndPlacesTab extends StatefulWidget {
  const _SkillAndPlacesTab();
  @override
  State<_SkillAndPlacesTab> createState() => _SkillAndPlacesTabState();
}

class _SkillAndPlacesTabState extends State<_SkillAndPlacesTab> {
  bool _places = false;

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Yurt İçi Yetenek & Destek'), icon: Icon(Icons.volunteer_activism_outlined)),
              ButtonSegment(value: true, label: Text('Malatya Mekan Önerileri'), icon: Icon(Icons.place_outlined)),
            ],
            selected: {_places},
            onSelectionChanged: (s) => setState(() => _places = s.first),
          ),
        ),
        Expanded(child: _places ? const PlacesScreen(embedded: true) : const PostsScreen(kind: PostKind.skill, embedded: true)),
      ]);
}
