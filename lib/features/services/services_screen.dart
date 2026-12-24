import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../modules.dart';

const _kServicesOrderKey = 'services_module_order_v1';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key, this.onOpenMenu});
  final VoidCallback? onOpenMenu;
  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  String _query = '';
  List<String> _order = allModules.map((m) => m.id).toList();
  String? _draggingId;

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_kServicesOrderKey);
      if (saved == null || saved.isEmpty) return;
      final defaultIds = allModules.map((m) => m.id).toList();
      final normalized = [
        for (final id in saved)
          if (defaultIds.contains(id)) id,
        for (final id in defaultIds)
          if (!saved.contains(id)) id,
      ];
      if (mounted) setState(() => _order = normalized);
    } catch (_) {}
  }

  Future<void> _reorder(String fromId, String toId) async {
    if (fromId == toId) return;
    final fromIdx = _order.indexOf(fromId);
    final toIdx = _order.indexOf(toId);
    if (fromIdx < 0 || toIdx < 0) return;
    final next = List<String>.from(_order);
    final moved = next.removeAt(fromIdx);
    next.insert(toIdx, moved);
    setState(() => _order = next);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kServicesOrderKey, next);
    } catch (_) {}
  }

  Future<void> _togglePin(BuildContext context, ModuleDef m) async {
    final me = ref.read(meProvider);
    final pinned = [...me.pinned];
    if (pinned.contains(m.id)) {
      pinned.remove(m.id);
    } else {
      if (pinned.length >= 4) {
        toast(context, 'Ana sayfaya en fazla 4 kart sabitleyebilirsin.', error: true);
        return;
      }
      pinned.add(m.id);
    }
    final ok = await run(context, () => ref.read(coreRepoProvider).setPinned(pinned));
    if (ok) ref.invalidate(profileProvider);
  }

  @override
  Widget build(BuildContext context) {
    final pinned = ref.watch(meProvider).pinned;
    final q = _query.trim().toLowerCase();

    List<Widget> section(String title, String subtitle, String badgeLabel, Color badgeColor, ModuleGroup g) {
      final byId = {for (final m in allModules) m.id: m};
      final mods = [
        for (final id in _order)
          if (byId[id] != null &&
              byId[id]!.group == g &&
              (q.isEmpty ||
                  byId[id]!.title.toLowerCase().contains(q) ||
                  byId[id]!.subtitle.toLowerCase().contains(q)))
            byId[id]!,
      ];
      if (mods.isEmpty) return const [];
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  Text(subtitle, style: TextStyle(color: mutedTextColor(context), fontSize: 12)),
                ]),
              ),
              Pill(badgeLabel, color: badgeColor),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverLayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.crossAxisExtent;
              final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(0.9, 1.3);
              final cols = width >= 720 ? 3 : 2;
              final extent = 148.0 + (textScale - 1.0).clamp(0.0, 0.35) * 90.0;
              final cardWidth = (width - 12 * (cols - 1)) / cols;
              return SliverGrid.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: extent,
                ),
                itemCount: mods.length,
                itemBuilder: (_, i) {
                  final mod = mods[i];
                  final card = _ModuleCard(
                    m: mod,
                    index: i,
                    pinned: pinned.contains(mod.id),
                    onPin: () => _togglePin(context, mod),
                  );
                  return DragTarget<String>(
                    onWillAcceptWithDetails: (d) =>
                        d.data != mod.id && mods.any((x) => x.id == d.data),
                    onAcceptWithDetails: (d) => _reorder(d.data, mod.id),
                    builder: (ctx, candidates, _) => AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: candidates.isNotEmpty
                          ? BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: mod.color, width: 2),
                            )
                          : null,
                      child: LongPressDraggable<String>(
                        data: mod.id,
                        delay: const Duration(milliseconds: 220),
                        onDragStarted: () {
                          HapticFeedback.selectionClick();
                          setState(() => _draggingId = mod.id);
                        },
                        onDragEnd: (_) {
                          if (mounted) setState(() => _draggingId = null);
                        },
                        onDraggableCanceled: (_, _) {
                          if (mounted) setState(() => _draggingId = null);
                        },
                        feedback: Material(
                          color: Colors.transparent,
                          elevation: 8,
                          borderRadius: BorderRadius.circular(18),
                          child: SizedBox(width: cardWidth, height: extent, child: card),
                        ),
                        childWhenDragging: Opacity(opacity: 0.35, child: card),
                        child: Opacity(
                          opacity: _draggingId == mod.id ? 0.55 : 1.0,
                          child: card,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ];
    }

    final seedColor = ref.watch(appearanceProvider).seedColor;
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: AuraHeader(
            style: AuraStyle.rightSwoop,
            seedColor: seedColor,
            height: 148,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                if (widget.onOpenMenu != null) ...[
                  IconButton(
                    tooltip: 'Menü',
                    icon: const Icon(Icons.menu_rounded, color: Colors.white),
                    onPressed: widget.onOpenMenu,
                  ),
                ],
                const Expanded(
                  child: Text(
                    'Hizmetler',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: Colors.white),
                  ),
                ),
              ]),
              const SizedBox(height: 10),
              Container(
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  style: const TextStyle(color: AppColors.lightInk, fontSize: 13.5),
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: 'Hizmet veya modül ara (örn. çamaşırhane, becayiş, yemek)…',
                    hintStyle: const TextStyle(color: AppColors.lightMuted, fontSize: 12.5),
                    prefixIcon: const Icon(Icons.search, color: AppColors.primary, size: 20),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear, size: 18, color: AppColors.lightMuted),
                            onPressed: () => setState(() => _query = ''),
                          ),
                  ),
                ),
              ),
            ]),
          ),
        ),
        ...section('Yurt Yaşamı & Bilgi', 'Günlük yurt hizmetleri ve bilgiler', 'Bilgi', AppColors.official, ModuleGroup.official),
        ...section('Öğrenci Meydanı', 'Topluluk & öğrenci yaşam kartları', 'Öğrenci', AppColors.community, ModuleGroup.square),
        ...section('Kişisel Araçlar', 'Yalnızca senin görebildiğin takip araçları', 'Kişisel', AppColors.neutral, ModuleGroup.personal),
        const SliverToBoxAdapter(child: SizedBox(height: 84)),
      ]),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.m, required this.index, required this.pinned, required this.onPin});
  final ModuleDef m;
  final int index;
  final bool pinned;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context) {
    final accessLabel = switch (m.group) {
      ModuleGroup.official => m.id == 'canteen' ? 'Bilgi' : 'Resmi',
      ModuleGroup.square => 'Öğrenci',
      ModuleGroup.personal => 'Kişisel',
    };
    return AuraCard(
      tint: m.color,
      variant: index,
      onTap: () => m.open(context),
      child: Stack(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: m.color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(11)),
                  child: Icon(m.icon, color: m.color, size: 20),
                ),
                const SizedBox(width: 6),
                Flexible(child: Pill(accessLabel, color: m.color)),
                const SizedBox(width: 22),
              ]),
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.2, height: 1.18)),
                const SizedBox(height: 2),
                Text(m.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: mutedTextColor(context), fontSize: 11)),
              ]),
            ],
          ),
        ),
        Positioned(
          top: 2,
          right: 2,
          child: IconButton(
            tooltip: pinned ? 'Sabitlemeyi kaldır' : 'Ana sayfaya sabitle',
            visualDensity: VisualDensity.compact,
            onPressed: onPin,
            icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined, size: 18, color: pinned ? AppColors.apricot : mutedTextColor(context).withValues(alpha: 0.6)),
          ),
        ),
      ]),
    );
  }
}
