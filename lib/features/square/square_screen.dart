import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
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
    final unreadChats = ref.watch(unreadChatCountProvider);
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
                tooltip: unreadChats > 0 ? 'Sohbetlerim ($unreadChats okunmamış)' : 'Sohbetlerim',
                visualDensity: VisualDensity.compact,
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => const ConversationsScreen()));
                  ref.invalidate(conversationsProvider);
                  ref.invalidate(chatSummariesProvider);
                },
                icon: Badge(
                  isLabelVisible: unreadChats > 0,
                  backgroundColor: AppColors.danger,
                  textColor: Colors.white,
                  label: Text(
                    unreadChats > 9 ? '9+' : '$unreadChats',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
                  ),
                  child: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white, size: 22),
                ),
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
