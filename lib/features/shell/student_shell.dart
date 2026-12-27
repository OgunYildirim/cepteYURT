import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_i18n.dart';
import '../../core/core.dart';
import '../../core/notification_service.dart';
import '../../core/transport_preload_service.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../home/home_screen.dart';
import '../modules.dart';
import '../modules/forum_screens.dart';
import '../modules/gsb_wifi_connect_screen.dart';
import '../modules/laundry_screen.dart';
import '../modules/meals_screen.dart';
import '../modules/motas_live_gps_panel.dart';
import '../modules/transport_screen.dart';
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
  final Set<String> _seenNotifIds = {};
  bool _seededInitialNotifs = false;
  RealtimeChannel? _msgChannel;
  RealtimeChannel? _notifChannel;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _subscribeIncomingMessages();
      _subscribeIncomingNotifications();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPermissionsAndPreload());
  }

  Future<void> _initPermissionsAndPreload() async {
    if (!mounted) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await LocalNotificationService.requestPermission();
      if (!mounted) return;
    }
    final me = ref.read(meProvider);
    final dorm = me.dormitoryId != null ? ref.read(dormMapProvider)[me.dormitoryId!] : null;
    await TransportPreloadService.instance.warmUp(
      fallbackLat: me.registeredLat ?? dorm?.lat,
      fallbackLng: me.registeredLng ?? dorm?.lng,
      requestPermission: true,
    );
  }

  @override
  void dispose() {
    _msgChannel?.unsubscribe();
    _notifChannel?.unsubscribe();
    super.dispose();
  }

  void _subscribeIncomingNotifications() {
    if (!AppConfig.isConfigured) return;
    final client = Supabase.instance.client;
    final myId = client.auth.currentUser?.id;
    if (myId == null) return;
    _notifChannel = client
        .channel('cepteyurt_incoming_notifs_$myId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: myId),
          callback: (payload) {
            final row = payload.newRecord;
            final n = AppNotification.fromJson(row);
            _seenNotifIds.add(n.id);
            ref.invalidate(notificationsProvider);
            ref.invalidate(unreadProvider);
            final scheduledRaw = n.data['scheduled_at']?.toString();
            final scheduledAt = scheduledRaw == null ? null : DateTime.tryParse(scheduledRaw)?.toLocal();
            final isAlarm = n.data['is_alarm'] == true;
            final formatted = LocalNotificationService.formatAppNotification(n);
            if (scheduledAt != null && scheduledAt.isAfter(DateTime.now())) {
              LocalNotificationService.schedule(
                id: n.id.hashCode,
                title: formatted.title,
                body: formatted.body,
                scheduledAt: scheduledAt,
                isAlarm: isAlarm,
              );
            } else {
              LocalNotificationService.showForAppNotification(n);
            }
          },
        )
        .subscribe();
  }

  void _subscribeIncomingMessages() {
    if (!AppConfig.isConfigured) return;
    final client = Supabase.instance.client;
    final myId = client.auth.currentUser?.id;
    if (myId == null) return;
    _msgChannel = client
        .channel('cepteyurt_incoming_msgs_$myId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          callback: (payload) {
            final row = payload.newRecord;
            final senderId = row['sender_id']?.toString();
            final convId = row['conversation_id']?.toString();
            final body = (row['body']?.toString() ?? '').trim();
            if (senderId == null || senderId == myId || body.isEmpty) return;
            final conv = ref.read(conversationsProvider).value?.where((c) => c.id == convId).firstOrNull;
            final convTitle = conv?.title?.replaceFirst(RegExp(r'^Mezat:\s*', caseSensitive: false), '').trim();
            LocalNotificationService.show(
              id: ('msg_${row['id']}').hashCode & 0x7FFFFFFF,
              title: convTitle != null && convTitle.isNotEmpty ? '💬 Yeni Mesaj • $convTitle' : '💬 Yeni Mesaj',
              body: body,
            );
          },
        )
        .subscribe();
  }

  void goTo(int i) => setState(() => _index = i);
  void openDrawer() => _scaffoldKey.currentState?.openDrawer();

  void _openQuickDockSheet(BuildContext context) {
    final isEn = AppI18n.isEn(context);
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final items = <_RadialQuickItem>[
      _RadialQuickItem(
        icon: Icons.wifi_tethering_rounded,
        label: 'GSB Wi-Fi',
        onTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const GsbWifiConnectScreen()));
        },
      ),
      _RadialQuickItem(
        icon: Icons.restaurant_menu_rounded,
        label: isEn ? 'Menu' : 'Yemek',
        onTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const MealsScreen()));
        },
      ),
      _RadialQuickItem(
        icon: Icons.directions_bus_outlined,
        label: isEn ? 'Transit' : 'Ulaşım',
        onTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const TransportScreen()));
        },
      ),
      _RadialQuickItem(
        icon: Icons.local_laundry_service_outlined,
        label: isEn ? 'Laundry' : 'Çamaşırhane',
        onTap: () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (_) => const LaundryScreen()));
        },
      ),
      _RadialQuickItem(
        icon: Icons.forum_outlined,
        label: 'Forum',
        onTap: () {
          Navigator.pop(context);
          RecentModulesTracker.record('forum');
          Navigator.push(context, MaterialPageRoute(builder: (_) => const ForumScreen()));
        },
      ),
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      elevation: 0,
      isScrollControlled: true,
      builder: (c) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.pop(c),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _RadialArcMenu(
                items: items,
                centerTint: seedColor,
                onClose: () => Navigator.pop(c),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifs = ref.watch(notificationsProvider).value;
    if (notifs != null) {
      if (!_seededInitialNotifs) {
        _seededInitialNotifs = true;
        for (final n in notifs) {
          _seenNotifIds.add(n.id);
        }
      } else {
        for (final n in notifs) {
          if (_seenNotifIds.add(n.id) && !n.isRead) {
            LocalNotificationService.showForAppNotification(n);
          }
        }
      }
    }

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

    final me = ref.watch(meProvider);
    final scheme = Theme.of(context).colorScheme;
    final border = subtleBorderColor(context);

    return Scaffold(
      key: _scaffoldKey,
      drawer: StudentDrawer(selectedIndex: _index, onSelectTab: goTo),
      body: Column(
        children: [
          if (isTrustRestricted(me.trustScore))
            Material(
              color: AppColors.danger,
              child: InkWell(
                onTap: () {
                  final logs = ref.read(myTrustScoreLogsProvider).value ?? const [];
                  final latest = logs.where((l) => l.delta < 0 && !l.reverted).firstOrNull;
                  guardTrustAction(
                    context,
                    me.trustScore,
                    actionLabel: 'Yorum, ilan ve mesaj işlemleri',
                    latestReason: latest?.reason,
                  );
                },
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.gpp_bad_rounded, color: Colors.white, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Okuyucu Modu Aktif (Güven Skoru: ${me.trustScore}/100) — Sebebini görmek için dokun',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                IndexedStack(index: _index, children: pages),
                if (supportsInlineMotasWebView)
                  ValueListenableBuilder<int>(
                    valueListenable: TransportPreloadService.instance.prewarmVersion,
                    builder: (_, _, _) {
                      final preload = TransportPreloadService.instance;
                      final stop = preload.nearestStop;
                      if (!preload.isOnline || stop == null) {
                        return const SizedBox.shrink();
                      }
                      return MotasLiveGpsCard(
                        key: ValueKey('shell-prewarm-${stop.id}'),
                        routeCode: '80',
                        stopId: stop.id,
                        stopName: stop.cleanName,
                        onOpenExternal: (_) {},
                        onLiveData: (arrivals, vehiclesByVariant) {
                          preload.saveLiveData(
                            stopId: stop.id,
                            arrivals: arrivals,
                            vehiclesByVariant: vehiclesByVariant,
                          );
                        },
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: SizedBox(
        width: 46,
        height: 46,
        child: FloatingActionButton(
          heroTag: 'notch-dock-fab',
          tooltip: AppI18n.t(context, 'Hızlı İşlemler', 'Quick Actions'),
          elevation: 1.5,
          shape: CircleBorder(side: BorderSide(color: border, width: 1.1)),
          backgroundColor: Theme.of(context).brightness == Brightness.dark ? scheme.surface : Colors.white,
          foregroundColor: scheme.primary,
          onPressed: () => _openQuickDockSheet(context),
          child: SizedBox(
            width: 46,
            height: 46,
            child: ClipOval(
              child: Stack(children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: 13,
                  child: CustomPaint(
                    painter: _CircleWavePainter(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? Color.lerp(scheme.primary, Colors.black, 0.2)!
                          : scheme.primary,
                      variant: 0,
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Icon(Icons.bolt_rounded, size: 20, color: scheme.primary),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: border, width: 0.8)),
        ),
        child: BottomAppBar(
          height: 66,
          padding: EdgeInsets.zero,
          color: scheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          shape: const CircularNotchedRectangle(),
          notchMargin: 6,
          child: Stack(children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 12,
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _FooterWavePainter(color: scheme.primary),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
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
                const SizedBox(width: 48),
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

class _RadialQuickItem {
  const _RadialQuickItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _RadialArcMenu extends StatelessWidget {
  const _RadialArcMenu({required this.items, required this.centerTint, required this.onClose});
  final List<_RadialQuickItem> items;
  final Color centerTint;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    // 5 simetrik açı: sol (166°), sol üst (128°), tam üst (90°), sağ üst (52°), sağ (14°)
    const anglesDeg = [166.0, 128.0, 90.0, 52.0, 14.0];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = Theme.of(context).colorScheme.surface;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth.clamp(300.0, 440.0);
        const h = 248.0;
        final cx = w / 2;
        const cy = h - 50;
        final radius = (w * 0.37).clamp(112.0, 150.0);

        return SizedBox(
          width: w,
          height: h,
          child: Stack(clipBehavior: Clip.none, children: [
            // Arka ince aura yay çizgisi
            Positioned.fill(
              child: CustomPaint(
                painter: _ArcGuidePainter(
                  center: Offset(cx, cy),
                  radius: radius,
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
            ),
            // Merkez kapatma / aura düğümü
            Positioned(
              left: cx - 27,
              top: cy - 27,
              child: GestureDetector(
                onTap: onClose,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [centerTint, Color.lerp(centerTint, Colors.black, 0.2)!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.45), width: 2),
                    boxShadow: [BoxShadow(color: centerTint.withValues(alpha: 0.42), blurRadius: 14)],
                  ),
                  child: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: cy + 32,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: centerTint.withValues(alpha: 0.25)),
                  ),
                  child: Text(
                    AppI18n.t(context, 'Hızlı İşlemler', 'Quick Actions'),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark ? Colors.white : const Color(0xFF1A2528),
                    ),
                  ),
                ),
              ),
            ),
            // 5 dairesel beyaz + üst dalga auralı hızlı işlem butonu
            for (var i = 0; i < items.length && i < anglesDeg.length; i++)
              () {
                final rad = anglesDeg[i] * math.pi / 180.0;
                final x = cx + radius * math.cos(rad);
                final y = cy - radius * math.sin(rad);
                final item = items[i];
                final cardBg = isDark ? surface : Colors.white;
                final cardBorder = isDark ? const Color(0xFF26323C) : const Color(0xFFE2E9ED);
                final waveTint = isDark ? Color.lerp(centerTint, Colors.black, 0.2)! : centerTint;
                return Positioned(
                  left: x - 42,
                  top: y - 28,
                  width: 84,
                  child: GestureDetector(
                    onTap: item.onTap,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: cardBg,
                          border: Border.all(color: cardBorder, width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Stack(children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              height: 16,
                              child: CustomPaint(
                                painter: _CircleWavePainter(color: waveTint, variant: i),
                              ),
                            ),
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 5),
                                child: Icon(item.icon, color: centerTint, size: 22),
                              ),
                            ),
                          ]),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: cardBorder, width: 0.9),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          item.label,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : const Color(0xFF1A2528),
                          ),
                        ),
                      ),
                    ]),
                  ),
                );
              }(),
          ]),
        );
      },
    );
  }
}

class _FooterWavePainter extends CustomPainter {
  const _FooterWavePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final back = Path()
      ..lineTo(0, h * 0.68)
      ..cubicTo(w * 0.22, h * 1.05, w * 0.38, h * 0.35, w * 0.5, h * 0.62)
      ..cubicTo(w * 0.62, h * 0.88, w * 0.80, h * 0.30, w, h * 0.72)
      ..lineTo(w, 0)
      ..close();

    final front = Path()
      ..lineTo(0, h * 0.45)
      ..cubicTo(w * 0.18, h * 0.18, w * 0.36, h * 0.82, w * 0.5, h * 0.44)
      ..cubicTo(w * 0.66, h * 0.12, w * 0.84, h * 0.78, w, h * 0.42)
      ..lineTo(w, 0)
      ..close();

    canvas.drawPath(back, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawPath(front, Paint()..color = color.withValues(alpha: 0.24));
  }

  @override
  bool shouldRepaint(covariant _FooterWavePainter oldDelegate) => oldDelegate.color != color;
}

class _CircleWavePainter extends CustomPainter {
  const _CircleWavePainter({required this.color, required this.variant});
  final Color color;
  final int variant;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final back = Path()..lineTo(0, h * 0.72);
    final front = Path()..lineTo(0, h * 0.52);

    if (variant.isEven) {
      back
        ..quadraticBezierTo(w * 0.3, h * 1.05, w * 0.65, h * 0.7)
        ..quadraticBezierTo(w * 0.85, h * 0.5, w, h * 0.78);
      front
        ..quadraticBezierTo(w * 0.28, h * 0.25, w * 0.62, h * 0.65)
        ..quadraticBezierTo(w * 0.84, h * 0.88, w, h * 0.45);
    } else {
      back
        ..quadraticBezierTo(w * 0.32, h * 0.45, w * 0.68, h * 0.95)
        ..quadraticBezierTo(w * 0.86, h * 1.08, w, h * 0.66);
      front
        ..quadraticBezierTo(w * 0.25, h * 0.88, w * 0.6, h * 0.45)
        ..quadraticBezierTo(w * 0.85, h * 0.22, w, h * 0.6);
    }

    back
      ..lineTo(w, 0)
      ..close();
    front
      ..lineTo(w, 0)
      ..close();

    canvas.drawPath(back, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawPath(front, Paint()..color = color.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(covariant _CircleWavePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.variant != variant;
}

class _ArcGuidePainter extends CustomPainter {
  const _ArcGuidePainter({required this.center, required this.radius, required this.color});
  final Offset center;
  final double radius;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      -math.pi * 0.92,
      math.pi * 0.84,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcGuidePainter oldDelegate) =>
      oldDelegate.center != center || oldDelegate.radius != radius || oldDelegate.color != color;
}
