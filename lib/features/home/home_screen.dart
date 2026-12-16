import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules.dart';
import '../modules/announcements_screen.dart';
import '../modules/duty_pharmacies_screen.dart';
import '../modules/forum_screens.dart';
import '../modules/gsb_wifi_connect_screen.dart';
import '../modules/laundry_screen.dart';
import '../modules/mezat_screens.dart';
import '../modules/meals_screen.dart';
import '../modules/notifications_screen.dart';
import '../modules/transport_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenServices, this.onOpenProfile});
  final VoidCallback onOpenServices;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final dormId = me.dormitoryId!;
    final dorm = ref.watch(dormMapProvider)[dormId];
    final blocks = ref.watch(blocksProvider(dormId)).value ?? [];
    final blockName = blocks.where((b) => b.id == me.blockId).map((b) => b.name).firstOrNull;
    final anns = ref.watch(announcementsProvider(dormId));

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(announcementsProvider(dormId));
            ref.invalidate(weekMealsProvider(dormId));
          },
          child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            // 1. Üst Karşılama Kartı (Doküman 2.2.1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    InkWell(
                      onTap: onOpenProfile,
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [AppColors.primary, Color(0xFF14B8A6)]),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          me.firstName.isEmpty ? '?' : me.firstName[0].toUpperCase(),
                          style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white, fontSize: 20),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Flexible(
                            child: Text(
                              'Hoş geldin, ${me.firstName}',
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          if (me.isVerified) ...[const SizedBox(width: 4), const VerifiedBadge()],
                        ]),
                        const SizedBox(height: 2),
                        Text(
                          [dorm?.name ?? '', ?blockName, if (me.roomNo != null) 'Oda ${me.roomNo}'].where((s) => s.isNotEmpty).join(' • '),
                          style: const TextStyle(color: Colors.black54, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ]),
                    ),
                    const _BellButton(),
                  ]),
                ),
              ),
            ),

            // 2. Öne Çıkanlar Kaydırıcısı + 3. Günün Yemeği + 4. Sabitlenen Kısayollar + 5. Son Duyurular
            const SizedBox(height: 14),
            AsyncView<List<Announcement>>(
              value: anns,
              onRetry: () => ref.invalidate(announcementsProvider(dormId)),
              builder: (list) {
                final featured = list.where((a) => a.isFeatured || a.isUrgent).take(5).toList();
                final slides = featured.isNotEmpty ? featured : list.take(3).toList();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (slides.isNotEmpty) _FeaturedSlider(items: slides),

                  // Canlı Yurt Durum Özeti (Çamaşırhane & Sonraki Ring)
                  const SizedBox(height: 12),
                  _LiveDormStatusRow(dormId: dormId),

                  // 3. Günün Yemeği Özet Şeridi (Doküman 2.2.3)
                  const SizedBox(height: 12),
                  _TodayMealStrip(dormId: dormId),

                  // 3b. Öğrenciler Arası Toplu Forum Widget Kartı (maks. 3 gün)
                  const SizedBox(height: 12),
                  const _StudentForumQuickCard(),

                  // 3c. Öğrenciler Arası Mezat Kart Widget'ı (Satılık & Kiralık)
                  const SizedBox(height: 10),
                  const MezatCardWidget(),

                  // 3d. Canlı Malatya Nöbetçi Eczane Kart Widget'ı
                  const SizedBox(height: 10),
                  const DutyPharmacyCardWidget(),

                  // 3e. Otomatik GSB Wi-Fi Bağlantı Kart Widget'ı
                  const SizedBox(height: 10),
                  const GsbWifiConnectCard(),

                  // 4. Sabitlenen Kısayollar (Doküman 2.2.4 — en fazla 4 modül)
                  SectionTitle(
                    'Sabitlenen Kısayollar',
                    trailing: TextButton.icon(
                      onPressed: onOpenServices,
                      icon: const Icon(Icons.grid_view_rounded, size: 16),
                      label: const Text('Tüm Hizmetler'),
                    ),
                  ),
                  _Shortcuts(pinned: me.pinned, onOpenServices: onOpenServices),

                  // 5. Son Duyurular Akışı (Doküman 2.2.5)
                  SectionTitle(
                    'Son Duyurular',
                    trailing: TextButton(
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnnouncementsScreen())),
                      child: const Text('Tüm duyurular'),
                    ),
                  ),
                  if (list.isEmpty)
                    const Padding(padding: EdgeInsets.all(16), child: Text('Henüz duyuru yok.', style: TextStyle(color: Colors.black54)))
                  else
                    SizedBox(
                      height: 136,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: list.take(10).length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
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

class _StudentForumQuickCard extends ConsumerWidget {
  const _StudentForumQuickCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topics = ref.watch(forumTopicsProvider).value ?? [];
    final latest = topics.firstOrNull;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        color: AppColors.community.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.community.withValues(alpha: 0.2)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForumScreen())),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.community.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.forum_outlined, color: AppColors.community),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Flexible(
                      child: Text('Öğrenci Toplu Forumu', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    ),
                    const SizedBox(width: 6),
                    Pill('${topics.length} aktif', color: AppColors.community),
                  ]),
                  const SizedBox(height: 2),
                  Text(
                    latest?.title ?? 'Öneri, tavsiye ve sorularını diğer öğrencilerle paylaş (maks. 3 gün).',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ]),
              ),
              const Icon(Icons.chevron_right, color: AppColors.community),
            ]),
          ),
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(children: [
        Expanded(
          child: Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LaundryScreen())),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: const Color(0xFF0284C7).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.local_laundry_service_outlined, color: Color(0xFF0284C7), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Çamaşırhane', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(
                        machines.isEmpty ? 'Canlı takip' : '$freeCount/${machines.length} makine boş',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w600),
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
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: const Color(0xFF0891B2).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.directions_bus_outlined, color: Color(0xFF0891B2), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Ring & Ulaşım', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(
                        nextBusText,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w600),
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
    return IconButton(
      tooltip: 'Bildirimler',
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
      icon: Badge(isLabelVisible: unread > 0, label: Text('$unread'), child: const Icon(Icons.notifications_outlined, size: 26)),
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
  Widget build(BuildContext context) => Column(children: [
        SizedBox(
          height: 152,
          child: PageView.builder(
            controller: _ctrl,
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) {
              final a = widget.items[i];
              final colors = a.isUrgent
                  ? [const Color(0xFF991B1B), const Color(0xFFDC2626)]
                  : [const Color(0xFF115E59), const Color(0xFF0F766E)];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementDetailScreen(a: a))),
                  borderRadius: BorderRadius.circular(20),
                  child: Ink(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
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
                        Pill(a.isUrgent ? 'ACİL DUYURU' : a.category, color: Colors.white, icon: a.isUrgent ? Icons.warning_amber_rounded : Icons.campaign_outlined),
                        const Spacer(),
                        Text(fmtDate(a.publishedAt), style: const TextStyle(color: Colors.white70, fontSize: 11)),
                      ]),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(a.body, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 12)),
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
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _page ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(color: i == _page ? AppColors.primary : Colors.black12, borderRadius: BorderRadius.circular(3)),
                ),
            ]),
          ),
      ]);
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MealsScreen())),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: const Color(0xFFEA580C).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
                child: Icon(kind == 'kahvalti' ? Icons.free_breakfast_outlined : Icons.dinner_dining, color: const Color(0xFFEA580C)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text('$when • $label', overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800))),
                    if (meal?.calories != null) ...[
                      const SizedBox(width: 6),
                      Pill('${meal!.calories} kcal', color: AppColors.apricot),
                    ],
                  ]),
                  const SizedBox(height: 3),
                  Text(
                    meal == null ? 'Menü henüz girilmedi' : meal.items.take(4).join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                ]),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right),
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
    if (mods.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Card(
          child: ListTile(
            leading: const Icon(Icons.push_pin_outlined),
            title: const Text('Sık kullandığın hizmetleri sabitle'),
            subtitle: const Text('Hizmetler ekranında kartın köşesindeki pin ikonuna dokun (en fazla 4).'),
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
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                onTap: () => m.open(context),
                borderRadius: BorderRadius.circular(16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                    child: Column(children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: m.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                        child: Icon(m.icon, color: m.color, size: 22),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        m.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, height: 1.2),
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
  Widget build(BuildContext context) => SizedBox(
        width: 248,
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementDetailScreen(a: a))),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(child: Pill(a.category, color: a.isUrgent ? AppColors.danger : AppColors.primary)),
                  const SizedBox(width: 6),
                  Text(fmtShortDate(a.publishedAt), style: const TextStyle(fontSize: 11, color: Colors.black54)),
                ]),
                const SizedBox(height: 8),
                Text(a.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Expanded(child: Text(a.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54))),
              ]),
            ),
          ),
        ),
      );
}
