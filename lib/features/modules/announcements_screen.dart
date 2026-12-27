import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});
  @override
  ConsumerState<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  String _cat = 'Tümü';

  @override
  Widget build(BuildContext context) {
    final dormId = ref.watch(meProvider).dormitoryId!;
    final anns = ref.watch(announcementsProvider(dormId));
    return Scaffold(
      body: Column(children: [
        AuraModuleHeader(
          title: 'Resmi Duyurular',
          style: AuraStyle.leftSweep,
          seedColor: ref.watch(appearanceProvider).seedColor,
        ),
        Expanded(
          child: AsyncView<List<Announcement>>(
        value: anns,
        onRetry: () => ref.invalidate(announcementsProvider(dormId)),
        builder: (list) {
          final cats = ['Tümü', ...{...list.map((a) => a.category)}];
          final shown = _cat == 'Tümü' ? list : list.where((a) => a.category == _cat).toList();
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(announcementsProvider(dormId)),
            child: ListView(children: [
              const SizedBox(height: 8),
              ChipBar<String>(options: cats, selected: cats.contains(_cat) ? _cat : 'Tümü', onSelected: (v) => setState(() => _cat = v), label: (s) => s),
              if (shown.isEmpty) const Padding(padding: EdgeInsets.all(48), child: EmptyState(message: 'Duyuru bulunamadı.', icon: Icons.notifications_none)),
              for (final a in shown)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: AnnouncementCard(a: a),
                ),
              const SizedBox(height: 24),
            ]),
          );
        },
      ),
        ),
      ]),
    );
  }
}

class AnnouncementCard extends StatelessWidget {
  const AnnouncementCard({super.key, required this.a, this.trailing});
  final Announcement a;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    final tint = a.isUrgent ? AppColors.danger : Theme.of(context).colorScheme.primary;
    return AuraCard(
      tint: tint,
      variant: a.title.length,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementDetailScreen(a: a))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (a.isUrgent) ...[const Pill('ACİL', color: AppColors.danger, icon: Icons.warning_amber_rounded), const SizedBox(width: 6)],
            Pill(a.category, color: tint),
            const Spacer(),
            Text(fmtDate(a.publishedAt), style: TextStyle(fontSize: 12, color: muted)),
            ?trailing,
          ]),
          const SizedBox(height: 8),
          Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text(a.body, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted)),
        ]),
      ),
    );
  }
}

class AnnouncementDetailScreen extends StatelessWidget {
  const AnnouncementDetailScreen({super.key, required this.a});
  final Announcement a;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Duyuru')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          if (a.imageUrl != null)
            ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(a.imageUrl!, cacheWidth: 900, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())),
          const SizedBox(height: 12),
          Row(children: [
            if (a.isUrgent) ...[const Pill('ACİL', color: AppColors.danger), const SizedBox(width: 6)],
            Pill(a.category),
            const Spacer(),
            Text(fmtDateTime(a.publishedAt), style: TextStyle(color: mutedTextColor(context))),
          ]),
          const SizedBox(height: 12),
          Text(a.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          SelectableText(a.body, style: const TextStyle(fontSize: 16, height: 1.5)),
        ]),
      );
}
