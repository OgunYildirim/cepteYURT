import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// 4.6 Kantin Fiyat Listesi — salt okunur
class CanteenScreen extends ConsumerWidget {
  const CanteenScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dormId = ref.watch(meProvider).dormitoryId!;
    return Scaffold(
      body: Column(children: [
        AuraModuleHeader(
          title: 'Kantin Fiyat Listesi',
          style: AuraStyle.rightSwoop,
          seedColor: ref.watch(appearanceProvider).seedColor,
        ),
        Expanded(
          child: AsyncView<List<CanteenItem>>(
            value: ref.watch(canteenProvider(dormId)),
            onRetry: () => ref.invalidate(canteenProvider(dormId)),
            builder: (items) => CanteenList(items: items),
          ),
        ),
      ]),
    );
  }
}

class CanteenList extends StatelessWidget {
  const CanteenList({super.key, required this.items, this.itemTrailing});
  final List<CanteenItem> items;
  final Widget Function(CanteenItem)? itemTrailing;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const EmptyState(message: 'Fiyat listesi henüz girilmedi.', icon: Icons.local_cafe_outlined);
    final byCat = <String, List<CanteenItem>>{};
    for (final i in items) {
      byCat.putIfAbsent(i.category, () => []).add(i);
    }
    final last = items.map((e) => e.updatedAt).reduce((a, b) => a.isAfter(b) ? a : b);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
      Row(children: [
        Icon(Icons.update, size: 16, color: mutedTextColor(context)),
        const SizedBox(width: 6),
        Text('Son güncelleme: ${fmtDate(last)}', style: TextStyle(color: mutedTextColor(context))),
      ]),
      for (final e in byCat.entries) ...[
        SectionTitle(e.key, padding: const EdgeInsets.fromLTRB(0, 20, 0, 8)),
        AuraCard(
          tint: Theme.of(context).colorScheme.primary,
          variant: e.key.hashCode.abs(),
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Column(children: [
              for (var i = 0; i < e.value.length; i++) ...[
                if (i > 0) const Divider(height: 1),
                ListTile(
                  title: Text(e.value[i].name),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(fmtPrice(e.value[i].price), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                    if (itemTrailing != null) itemTrailing!(e.value[i]),
                  ]),
                ),
              ],
            ]),
          ),
        ),
      ],
    ]);
  }
}
