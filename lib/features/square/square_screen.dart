import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/chat_screens.dart';
import '../modules/forum_screens.dart';
import '../modules/mezat_screens.dart';
import '../modules/places_screen.dart';
import '../modules/posts_screens.dart';
import '../modules/swap_screens.dart';

/// Sekme 3 — Öğrenci Meydanı: Toplu Forum, Mezat, Mekan, Becayiş, Yol Arkadaşı,
/// Ortak Sipariş ve diğer öğrenci topluluk alanları (Yurt memurlarına tamamen kapalı).
class SquareScreen extends ConsumerWidget {
  const SquareScreen({super.key, this.onOpenMenu});
  final VoidCallback? onOpenMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seedColor = ref.watch(appearanceProvider).seedColor;
    return DefaultTabController(
      length: 9,
      child: Scaffold(
        body: Column(children: [
          AuraHeader(
            style: AuraStyle.centerArch,
            seedColor: seedColor,
            height: 94,
            child: Row(children: [
              if (onOpenMenu != null) ...[
                IconButton(
                  tooltip: 'Menü',
                  icon: const Icon(Icons.menu_rounded, color: Colors.white),
                  onPressed: onOpenMenu,
                ),
              ],
              const Expanded(
                child: Text('Öğrenci Meydanı', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18, color: Colors.white)),
              ),
              IconButton(
                tooltip: 'Sohbetlerim',
                visualDensity: VisualDensity.compact,
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConversationsScreen())),
                icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 21),
              ),
            ]),
          ),
          const TabBar(isScrollable: true, tabAlignment: TabAlignment.start, tabs: [
            Tab(text: 'Toplu Forum'),
            Tab(text: 'Mezat'),
            Tab(text: 'Mekan'),
            Tab(text: 'Becayiş (Nakil)'),
            Tab(text: 'Yol Arkadaşı'),
            Tab(text: 'Ortak Sipariş'),
            Tab(text: 'Ödünç & Acil'),
            Tab(text: 'Kargo'),
            Tab(text: 'Oyun & Spor'),
          ]),
          const Expanded(
            child: TabBarView(children: [
              ForumScreen(embedded: true),
              MezatScreen(embedded: true),
              PlacesScreen(embedded: true),
              SwapScreen(embedded: true),
              PostsScreen(kind: PostKind.ride, embedded: true),
              PostsScreen(kind: PostKind.groupOrder, embedded: true),
              PostsScreen(kind: PostKind.borrow, embedded: true),
              PostsScreen(kind: PostKind.cargo, embedded: true),
              PostsScreen(kind: PostKind.game, embedded: true),
            ]),
          ),
        ]),
      ),
    );
  }
}
