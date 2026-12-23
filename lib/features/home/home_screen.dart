import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules.dart';
import '../modules/announcements_screen.dart';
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
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);
    final surface = Theme.of(context).colorScheme.surface;

    final dormLine = [
      dorm?.name ?? '',
      ?blockName,
      if (me.roomNo != null && me.roomNo!.isNotEmpty) 'Oda ${me.roomNo}',
    ].where((s) => s.isNotEmpty).join(' • ');

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(announcementsProvider(dormId));
            ref.invalidate(weekMealsProvider(dormId));
          },
          child: ListView(padding: const EdgeInsets.only(bottom: 72), children: [
            // 1. Ferah Üst Çubuk (Sol Üç Çizgi + Karşılama + Bildirim)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
              child: Row(children: [
                if (onOpenMenu != null) ...[
                  Material(
                    color: surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: border),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onOpenMenu,
                      child: const SizedBox(
                        width: 42,
                        height: 42,
                        child: Tooltip(
                          message: 'Menü',
                          child: Icon(Icons.menu_rounded, size: 22),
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
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(
                            child: Text(
                              '${AppI18n.t(context, 'Hoş geldin', 'Welcome')}, ${me.firstName}',
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                            ),
                          ),
                          if (me.isVerified) ...[const SizedBox(width: 5), const VerifiedBadge()],
                        ]),
                        if (dormLine.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            dormLine,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: muted, fontSize: 12),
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

                  // Hızlı Araçlar (2×2 sakin beyaz kart ızgarası)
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

                  // Son Duyurular
                  SectionTitle(
                    AppI18n.t(context, 'Son Duyurular', 'Latest Announcements'),
                    icon: Icons.campaign_outlined,
                    trailing: TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnnouncementsScreen())),
                      child: Text(AppI18n.t(context, 'Tümü', 'See All'), style: const TextStyle(fontSize: 12.5)),
                    ),
                  ),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Text('Henüz duyuru yok.', style: TextStyle(color: muted)),
                    )
                  else
                    SizedBox(
                      height: 128,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: list.take(10).length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => _AnnouncementMiniCard(a: list[i]),
                      ),
                    ),
                ]);
              },
            ),
          ]),
        ),
      ),
    );
  }
}

/// 4 ana araç için kompakt, göz yormayan 2×2 ızgara.
class _QuickToolsGrid extends ConsumerWidget {
  const _QuickToolsGrid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topicsCount = (ref.watch(forumTopicsProvider).value ?? []).length;
    final mezatItems = ref.watch(mezatItemsProvider).value ?? [];
    final pharmacyAsync = ref.watch(dutyPharmaciesProvider);
    final pharmacySub = pharmacyAsync.when(
      loading: () => 'Yükleniyor…',
      error: (_, _) => 'Canlı liste',
      data: (res) => res.items.isEmpty ? 'Liste boş' : '${res.items.length} nöbetçi eczane',
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [
        Row(children: [
          Expanded(
            child: _QuickTile(
              icon: Icons.forum_outlined,
              tint: AppColors.community,
              title: 'Toplu Forum',
              subtitle: topicsCount == 0 ? '3 günlük alan' : '$topicsCount aktif başlık',
              badge: 'Öğrenci',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForumScreen())),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickTile(
              icon: Icons.storefront_outlined,
              tint: AppColors.apricot,
              title: 'Mezat',
              subtitle: mezatItems.isEmpty ? 'Sat & kirala' : '${mezatItems.length} güncel ilan',
              badge: 'Pazar',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MezatScreen())),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _QuickTile(
              icon: Icons.local_pharmacy_outlined,
              tint: AppColors.danger,
              title: 'Nöbetçi Eczane',
              subtitle: pharmacySub,
              badge: 'Canlı',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DutyPharmaciesScreen())),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _QuickTile(
              icon: Icons.wifi_tethering_rounded,
              tint: AppColors.info,
              title: 'GSB Wi-Fi',
              subtitle: 'Tek tıkla bağlan',
              badge: 'Hızlı',
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GsbWifiConnectScreen())),
            ),
          ),
        ]),
      ]),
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
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: tint, size: 19),
              ),
              const Spacer(),
              Pill(badge, color: tint),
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
              style: TextStyle(fontSize: 11.5, color: muted),
            ),
          ]),
        ),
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
    final routes = ref.watch(routesProvider(dormId)).value ?? [];
    final now = DateTime.now();
    final nowStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final isWeekend = now.weekday >= 6;
    String nextBusText = 'Sefer saatleri';
    for (final r in routes) {
      final times = isWeekend ? r.weekend : r.weekday;
      final next = times.where((t) => t.compareTo(nowStr) >= 0).firstOrNull;
      if (next != null) {
        nextBusText = 'Sonraki: $next';
        break;
      }
    }
    final muted = mutedTextColor(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Expanded(
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LaundryScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: AppColors.info.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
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
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransportScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.directions_bus_outlined, color: AppColors.primary, size: 19),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Ring & Ulaşım', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      Text(
                        nextBusText,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11.5, color: muted, fontWeight: FontWeight.w500),
                      ),
                    ]),
                  ),
                ]),
              ),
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
    final border = subtleBorderColor(context);
    final surface = Theme.of(context).colorScheme.surface;
    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: border),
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
                child: const Icon(Icons.notifications_outlined, size: 22),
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
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MealsScreen())),
          child: Padding(
            padding: const EdgeInsets.all(13),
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
      ),
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({required this.pinned, required this.onOpenServices});
  final List<String> pinned;
  final VoidCallback onOpenServices;

  @override
  Widget build(BuildContext context) {
    final mods = pinned.map(moduleById).whereType<ModuleDef>().take(4).toList();
    final muted = mutedTextColor(context);
    if (mods.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          child: ListTile(
            leading: Icon(Icons.push_pin_outlined, color: muted),
            title: const Text('Sık kullandığın hizmetleri sabitle', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            subtitle: Text('Hizmetler ekranından en fazla 4 modül sabitleyebilirsin.', style: TextStyle(fontSize: 12, color: muted)),
            onTap: onOpenServices,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        for (final m in mods)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Card(
                child: InkWell(
                  onTap: () => m.open(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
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
                ),
              ),
            ),
          ),
        for (var i = mods.length; i < 4; i++) const Expanded(child: SizedBox()),
      ]),
    );
  }
}

class _AnnouncementMiniCard extends StatelessWidget {
  const _AnnouncementMiniCard({required this.a});
  final Announcement a;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return SizedBox(
      width: 242,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementDetailScreen(a: a))),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(child: Pill(a.category, color: a.isUrgent ? AppColors.danger : AppColors.primary)),
                const SizedBox(width: 6),
                Text(fmtShortDate(a.publishedAt), style: TextStyle(fontSize: 11, color: muted)),
              ]),
              const SizedBox(height: 8),
              Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.25)),
              const SizedBox(height: 3),
              Expanded(child: Text(a.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: muted, height: 1.3))),
            ]),
          ),
        ),
      ),
    );
  }
}
