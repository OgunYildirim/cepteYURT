import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../modules.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key, this.onOpenMenu});
  final VoidCallback? onOpenMenu;
  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  String _query = '';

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
      final mods = allModules
          .where((m) => m.group == g)
          .where((m) => q.isEmpty || m.title.toLowerCase().contains(q) || m.subtitle.toLowerCase().contains(q))
          .toList();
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
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.14,
            ),
            itemCount: mods.length,
            itemBuilder: (_, i) => _ModuleCard(
              m: mods[i],
              pinned: pinned.contains(mods[i].id),
              onPin: () => _togglePin(context, mods[i]),
            ),
          ),
        ),
      ];
    }

    return Scaffold(
      appBar: AppBar(
        leading: widget.onOpenMenu == null
            ? null
            : IconButton(
                tooltip: 'Menü',
                icon: const Icon(Icons.menu_rounded),
                onPressed: widget.onOpenMenu,
              ),
        title: const Text('Hizmetler', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: Pill('${pinned.length}/4 Sabitli', color: AppColors.apricot, icon: Icons.push_pin)),
          ),
        ],
      ),
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Hizmet veya modül ara (örn. çamaşırhane, becayiş, yemek)…',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _query = '')),
              ),
            ),
          ),
        ),
        ...section('Resmi Yurt İşlemleri', 'Yönetim entegreli resmi modüller', 'Resmi', AppColors.official, ModuleGroup.official),
        ...section('Öğrenci Meydanı', 'Topluluk & yaşam kartları — memurlara kapalı', 'Öğrenci', AppColors.community, ModuleGroup.square),
        ...section('Kişisel Araçlar', 'Yalnızca senin görebildiğin takip araçları', 'Kişisel', AppColors.neutral, ModuleGroup.personal),
        const SliverToBoxAdapter(child: SizedBox(height: 28)),
      ]),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.m, required this.pinned, required this.onPin});
  final ModuleDef m;
  final bool pinned;
  final VoidCallback onPin;

  @override
  Widget build(BuildContext context) {
    final accessLabel = switch (m.group) {
      ModuleGroup.official => m.id == 'canteen' ? 'Bilgi' : 'Resmi',
      ModuleGroup.square => 'Öğrenci',
      ModuleGroup.personal => 'Kişisel',
    };
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => m.open(context),
        child: Stack(children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: m.color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                  child: Icon(m.icon, color: m.color, size: 22),
                ),
                const SizedBox(width: 8),
                Pill(accessLabel, color: m.color),
              ]),
              const Spacer(),
              Text(m.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.2)),
              const SizedBox(height: 3),
              Text(m.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: mutedTextColor(context), fontSize: 11)),
            ]),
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
      ),
    );
  }
}
