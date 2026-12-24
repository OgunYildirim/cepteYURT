import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules.dart';
import '../modules/announcements_screen.dart';
import '../modules/competitions_screen.dart';
import '../modules/competitions_store.dart';
import '../modules/duty_pharmacies_screen.dart';
import '../modules/forum_screens.dart';
import '../modules/gsb_wifi_connect_screen.dart';
import '../modules/laundry_screen.dart';
import '../modules/meals_screen.dart';
import '../modules/mezat_screens.dart';
import '../modules/notifications_screen.dart';
import '../modules/transport_screen.dart';

/// Sade, göz yormayan ve kolay taranan Öğrenci Ana Sayfası.
/// - Üstte sol üç çizgi (Drawer) menü düğmesi, karşılama ve bildirim zili.
/// - Gruplanmış bölümler: Öne Çıkanlar → Bugün Yurtta → Hızlı Araçlar (2×2) → Kısayollar → Son Duyurular.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onOpenServices,
    this.onOpenProfile,
    this.onOpenMenu,
  });

  final VoidCallback onOpenServices;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final dormId = me.dormitoryId!;
    final dorm = ref.watch(dormMapProvider)[dormId];
    final blocks = ref.watch(blocksProvider(dormId)).value ?? [];
    final blockName = blocks.where((b) => b.id == me.blockId).map((b) => b.name).firstOrNull;
    final anns = ref.watch(announcementsProvider(dormId));
    final seedColor = ref.watch(appearanceProvider).seedColor;

    final dormLine = [
      dorm?.name ?? '',
      ?blockName,
      if (me.roomNo != null && me.roomNo!.isNotEmpty) 'Oda ${me.roomNo}',
    ].where((s) => s.isNotEmpty).join(' • ');

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(announcementsProvider(dormId));
          ref.invalidate(weekMealsProvider(dormId));
        },
        child: ListView(padding: const EdgeInsets.only(bottom: 72), children: [
          // 1. Sol-sağ akışlı auralı üst başlık
          AuraHeader(
            style: AuraStyle.leftSweep,
            seedColor: seedColor,
            height: 102,
            child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              if (onOpenMenu != null) ...[
                Material(
                  color: Colors.white.withValues(alpha: 0.16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: onOpenMenu,
                    child: const SizedBox(
                      width: 42,
                      height: 42,
                      child: Tooltip(
                        message: 'Menü',
                        child: Icon(Icons.menu_rounded, size: 22, color: Colors.white),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onOpenProfile,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Row(children: [
                        Flexible(
                          child: Text(
                            '${AppI18n.t(context, 'Hoş geldin', 'Welcome')}, ${me.firstName}',
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  color: Colors.white,
                                ),
                          ),
                        ),
                        if (me.isEduVerified) ...[const SizedBox(width: 5), const VerifiedBadge()],
                      ]),
                      if (dormLine.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          dormLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ]),
                  ),
                ),
              ),
              const _BellButton(),
            ]),
          ),

            // 2. İçerik Grupları
            AsyncView<List<Announcement>>(
              value: anns,
              onRetry: () => ref.invalidate(announcementsProvider(dormId)),
              builder: (list) {
                final featured = list.where((a) => a.isFeatured || a.isUrgent).take(5).toList();
                final slides = featured.isNotEmpty ? featured : list.take(3).toList();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (slides.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    _FeaturedSlider(items: slides),
                  ],

                  // Bugün Yurtta (Çamaşırhane, Ring, Günün Menüsü)
                  SectionTitle(
                    AppI18n.t(context, 'Bugün Yurtta', 'Today in Dorm'),
                    icon: Icons.today_outlined,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  ),
                  _LiveDormStatusRow(dormId: dormId),
                  const SizedBox(height: 10),
                  _TodayMealStrip(dormId: dormId),

                  // Hızlı Araçlar (basılı tutup sıralanabilir kartlar + Yarışmalar)
                  SectionTitle(
                    AppI18n.t(context, 'Hızlı Araçlar', 'Quick Tools'),
                    icon: Icons.dashboard_customize_outlined,
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                  ),
                  const _QuickToolsGrid(),

                  // Sabitlenen Kısayollar (maks. 4)
                  SectionTitle(
                    AppI18n.t(context, 'Sabitlenen Kısayollar', 'Pinned Shortcuts'),
                    icon: Icons.push_pin_outlined,
                    trailing: TextButton(
                      onPressed: onOpenServices,
                      child: Text(AppI18n.t(context, 'Tüm Hizmetler', 'All Services'), style: const TextStyle(fontSize: 12.5)),
                    ),
                  ),
                  _Shortcuts(pinned: me.pinned, onOpenServices: onOpenServices),
                ]);
              },
            ),
          ]),
        ),
    );
  }
}

const _kQuickToolsOrderKey = 'home_quick_tools_order_v1';
const _kDefaultQuickToolIds = ['forum', 'mezat', 'pharmacy', 'gsbwifi', 'competitions'];

/// Basılı tutup sürüklenebilen Hızlı Araçlar + Yarışmalar kart ızgarası.
class _QuickToolsGrid extends ConsumerStatefulWidget {
  const _QuickToolsGrid();

  @override
  ConsumerState<_QuickToolsGrid> createState() => _QuickToolsGridState();
}

class _QuickToolsGridState extends ConsumerState<_QuickToolsGrid> {
  List<String> _order = List<String>.from(_kDefaultQuickToolIds);
  String? _draggingId;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_kQuickToolsOrderKey);
      if (saved == null || saved.isEmpty) return;
      final normalized = [
        for (final id in saved)
          if (_kDefaultQuickToolIds.contains(id)) id,
        for (final id in _kDefaultQuickToolIds)
          if (!saved.contains(id)) id,
      ];
      if (mounted) setState(() => _order = normalized);
    } catch (_) {}
  }

  Future<void> _swapIds(String draggedId, String targetId) async {
    if (draggedId == targetId) return;
    final fromIdx = _order.indexOf(draggedId);
    final toIdx = _order.indexOf(targetId);
    if (fromIdx < 0 || toIdx < 0) return;
    final next = List<String>.from(_order);
    final item = next.removeAt(fromIdx);
    next.insert(toIdx, item);
    setState(() => _order = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kQuickToolsOrderKey, next);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final topicsCount = (ref.watch(forumTopicsProvider).value ?? []).length;
    final mezatItems = ref.watch(mezatItemsProvider).value ?? [];
    final pharmacyAsync = ref.watch(dutyPharmaciesProvider);
    final activeComp = ref.watch(competitionsProvider).activeEvent;
    final pharmacySub = pharmacyAsync.when(
      loading: () => 'Yükleniyor…',
      error: (_, _) => 'Canlı liste',
      data: (res) => res.items.isEmpty ? 'Liste boş' : '${res.items.length} nöbetçi eczane',
    );

    final defs = <String, _QuickTile>{
      'forum': _QuickTile(
        icon: Icons.forum_outlined,
        tint: AppColors.community,
        title: 'Toplu Forum',
        subtitle: topicsCount == 0 ? '3 günlük alan' : '$topicsCount aktif başlık',
        badge: 'Öğrenci',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForumScreen())),
      ),
      'mezat': _QuickTile(
        icon: Icons.storefront_outlined,
        tint: AppColors.apricot,
        title: 'Mezat',
        subtitle: mezatItems.isEmpty ? 'Sat & kirala' : '${mezatItems.length} güncel ilan',
        badge: 'Pazar',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MezatScreen())),
      ),
      'pharmacy': _QuickTile(
        icon: Icons.local_pharmacy_outlined,
        tint: AppColors.danger,
        title: 'Nöbetçi Eczane',
        subtitle: pharmacySub,
        badge: 'Canlı',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DutyPharmaciesScreen())),
      ),
      'gsbwifi': _QuickTile(
        icon: Icons.wifi_tethering_rounded,
        tint: AppColors.info,
        title: 'GSB Wi-Fi',
        subtitle: 'Tek tıkla bağlan',
        badge: 'Hızlı',
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GsbWifiConnectScreen())),
      ),
      'competitions': _QuickTile(
        icon: Icons.emoji_events_rounded,
        tint: AppColors.apricot,
        title: 'Yarışmalar',
        subtitle: '${activeComp.dateLabel} • ${activeComp.title}',
        badge: activeComp.categoryBadge,
        featured: true,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CompetitionsScreen())),
      ),
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final halfWidth = (constraints.maxWidth - 10) / 2;
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final id in _order)
                if (defs[id] != null)
                  SizedBox(
                    width: halfWidth,
                    child: DragTarget<String>(
                      onWillAcceptWithDetails: (d) => d.data != id,
                      onAcceptWithDetails: (d) => _swapIds(d.data, id),
                      builder: (ctx, candidates, _) {
                        final hovering = candidates.isNotEmpty;
                        final tile = defs[id]!;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          decoration: hovering
                              ? BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: Theme.of(ctx).colorScheme.primary, width: 2),
                                )
                              : null,
                          child: LongPressDraggable<String>(
                            data: id,
                            delay: const Duration(milliseconds: 220),
                            onDragStarted: () {
                              HapticFeedback.selectionClick();
                              setState(() => _draggingId = id);
                            },
                            onDragEnd: (_) => setState(() => _draggingId = null),
                            feedback: Material(
                              color: Colors.transparent,
                              elevation: 8,
                              borderRadius: BorderRadius.circular(18),
                              child: SizedBox(width: halfWidth, child: tile),
                            ),
                            childWhenDragging: Opacity(opacity: 0.35, child: tile),
                            child: Opacity(opacity: _draggingId == id ? 0.55 : 1, child: tile),
                          ),
                        );
                      },
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
    this.featured = false,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AuraCard(
      tint: tint,
      variant: icon.codePoint,
      onTap: onTap,
      child: Container(
        decoration: featured
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.apricot.withValues(alpha: isDark ? 0.18 : 0.13),
                    AppColors.primary.withValues(alpha: isDark ? 0.12 : 0.05),
                  ],
                ),
                border: Border.all(
                  color: AppColors.apricot.withValues(alpha: 0.45),
                  width: 1.2,
                ),
              )
            : null,
        padding: const EdgeInsets.all(13),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: featured
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.apricot, Color(0xFFF59E0B)],
                      )
                    : null,
                color: featured ? null : tint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                boxShadow: featured
                    ? [
                        BoxShadow(
                          color: AppColors.apricot.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Icon(icon, color: featured ? Colors.white : tint, size: 19),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Pill(badge, color: tint),
                ),
              ),
            ),
          ]),
          const SizedBox(height: 11),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              color: featured ? AppColors.apricot : muted,
              fontWeight: featured ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ]),
      ),
    );
  }
}

class _LiveDormStatusRow extends ConsumerWidget {
  const _LiveDormStatusRow({required this.dormId});
  final String dormId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final machines = ref.watch(machinesProvider(dormId)).value ?? [];
    final freeCount = machines.where((m) => m.isFree || m.isDone).length;
    final muted = mutedTextColor(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Expanded(
          child: AuraCard(
            tint: AppColors.info,
            variant: 0,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LaundryScreen())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 13, 12, 11),
              child: Row(children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.local_laundry_service_outlined, color: AppColors.info, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Çamaşırhane', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    Text(
                      machines.isEmpty ? 'Canlı takip' : '$freeCount/${machines.length} boş',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.success, fontWeight: FontWeight.w600),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AuraCard(
            tint: AppColors.primary,
            variant: 1,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransportScreen())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 13, 12, 11),
              child: Row(children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.directions_bus_outlined, color: AppColors.primary, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Ulaşım', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    Text(
                      'MOTAŞ Hat & Durak',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.2, color: muted, fontWeight: FontWeight.w500),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class _BellButton extends ConsumerWidget {
  const _BellButton();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadProvider).value ?? 0;
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.24)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Center(
            child: Tooltip(
              message: 'Bildirimler',
              child: Badge(
                isLabelVisible: unread > 0,
                backgroundColor: AppColors.apricot,
                label: Text('$unread'),
                child: const Icon(Icons.notifications_outlined, size: 22, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturedSlider extends StatefulWidget {
  const _FeaturedSlider({required this.items});
  final List<Announcement> items;
  @override
  State<_FeaturedSlider> createState() => _FeaturedSliderState();
}

class _FeaturedSliderState extends State<_FeaturedSlider> {
  final _ctrl = PageController(viewportFraction: 0.92);
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return Column(children: [
      SizedBox(
        height: 138,
        child: PageView.builder(
          controller: _ctrl,
          itemCount: widget.items.length,
          onPageChanged: (i) => setState(() => _page = i),
          itemBuilder: (_, i) {
            final a = widget.items[i];
            final colors = a.isUrgent
                ? [const Color(0xFF8C3B3B), const Color(0xFFA64545)]
                : [AppColors.primary, AppColors.primarySoft];
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementDetailScreen(a: a))),
                borderRadius: BorderRadius.circular(18),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                    image: a.imageUrl == null
                        ? null
                        : DecorationImage(
                            image: NetworkImage(a.imageUrl!),
                            fit: BoxFit.cover,
                            colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: 0.45), BlendMode.darken),
                          ),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(children: [
                      Pill(
                        a.isUrgent ? 'ACİL' : a.category,
                        color: Colors.white,
                        icon: a.isUrgent ? Icons.priority_high_rounded : Icons.campaign_outlined,
                      ),
                      const Spacer(),
                      Text(fmtDate(a.publishedAt), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ]),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        a.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700, height: 1.25),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        a.body,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ]),
                  ]),
                ),
              ),
            );
          },
        ),
      ),
      if (widget.items.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 0; i < widget.items.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _page ? 16 : 6,
                height: 5,
                decoration: BoxDecoration(
                  color: i == _page ? Theme.of(context).colorScheme.primary : muted.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ]),
        ),
    ]);
  }
}

class _TodayMealStrip extends ConsumerWidget {
  const _TodayMealStrip({required this.dormId});
  final String dormId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meals = ref.watch(weekMealsProvider(dormId)).value ?? [];
    final now = DateTime.now();
    var day = DateTime(now.year, now.month, now.day);
    var kind = now.hour < 10 ? 'kahvalti' : 'aksam';
    if (now.hour >= 21) {
      day = day.add(const Duration(days: 1));
      kind = 'kahvalti';
    }
    final meal = meals.where((m) => m.kind == kind && m.date == day).firstOrNull;
    final label = kind == 'kahvalti' ? 'Sabah Kahvaltısı' : 'Akşam Yemeği';
    final when = day.day == now.day ? 'Günün Menüsü' : 'Yarının Menüsü';
    final muted = mutedTextColor(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AuraCard(
        tint: AppColors.apricot,
        variant: 2,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MealsScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 15, 13, 13),
          child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: AppColors.apricot.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Icon(
                  kind == 'kahvalti' ? Icons.free_breakfast_outlined : Icons.dinner_dining_outlined,
                  color: AppColors.apricot,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(
                      child: Text(
                        '$when • $label',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ),
                    if (meal?.calories != null) ...[
                      const SizedBox(width: 6),
                      Pill('${meal!.calories} kcal', color: AppColors.apricot),
                    ],
                  ]),
                  const SizedBox(height: 2),
                  Text(
                    meal == null ? 'Menü henüz girilmedi' : meal.items.take(4).join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: muted, fontSize: 12.2, height: 1.3),
                  ),
                ]),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: muted),
            ]),
        ),
      ),
    );
  }
}

class _Shortcuts extends ConsumerWidget {
  const _Shortcuts({required this.pinned, required this.onOpenServices});
  final List<String> pinned;
  final VoidCallback onOpenServices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mods = pinned.map(moduleById).whereType<ModuleDef>().take(4).toList();
    final muted = mutedTextColor(context);
    final primary = Theme.of(context).colorScheme.primary;
    if (mods.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: AuraCard(
          tint: primary,
          variant: 0,
          onTap: onOpenServices,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: ListTile(
              leading: Icon(Icons.push_pin_outlined, color: muted),
              title: const Text('Sık kullandığın hizmetleri sabitle', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
              subtitle: Text('Hizmetler ekranından en fazla 4 modül sabitleyebilirsin.', style: TextStyle(fontSize: 12, color: muted)),
            ),
          ),
        ),
      );
    }

    Future<void> reorder(String fromId, String toId) async {
      if (fromId == toId) return;
      final list = mods.map((e) => e.id).toList();
      final fromIdx = list.indexOf(fromId);
      final toIdx = list.indexOf(toId);
      if (fromIdx < 0 || toIdx < 0) return;
      final moved = list.removeAt(fromIdx);
      list.insert(toIdx, moved);
      final ok = await run(context, () => ref.read(coreRepoProvider).setPinned(list));
      if (ok) ref.invalidate(profileProvider);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        for (var i = 0; i < mods.length; i++)
          () {
            final m = mods[i];
            final card = AuraCard(
              tint: primary,
              variant: i,
              onTap: () => m.open(context),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 18, 6, 12),
                child: Column(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: m.color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(11)),
                    child: Icon(m.icon, color: m.color, size: 20),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    m.title,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, height: 1.2),
                  ),
                ]),
              ),
            );
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: DragTarget<String>(
                  onWillAcceptWithDetails: (d) => d.data != m.id,
                  onAcceptWithDetails: (d) => reorder(d.data, m.id),
                  builder: (ctx, candidates, _) => AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    decoration: candidates.isNotEmpty
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: primary, width: 2),
                          )
                        : null,
                    child: LongPressDraggable<String>(
                      data: m.id,
                      feedback: Material(
                        color: Colors.transparent,
                        elevation: 8,
                        borderRadius: BorderRadius.circular(18),
                        child: SizedBox(width: 86, child: card),
                      ),
                      childWhenDragging: Opacity(opacity: 0.35, child: card),
                      child: card,
                    ),
                  ),
                ),
              ),
            );
          }(),
        for (var i = mods.length; i < 4; i++) const Expanded(child: SizedBox()),
      ]),
    );
  }
}
