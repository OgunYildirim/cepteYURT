import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

const _kDormOrderPrefsKey = 'dorm_locations_order_v1';

/// 4.1 Yurt Konum ve Adres Rehberi
class DormLocationsScreen extends ConsumerStatefulWidget {
  const DormLocationsScreen({super.key});

  @override
  ConsumerState<DormLocationsScreen> createState() => _DormLocationsScreenState();
}

class _DormLocationsScreenState extends ConsumerState<DormLocationsScreen> {
  List<String>? _savedOrder;
  String _genderFilter = 'all'; // 'all', 'kiz', 'erkek'

  @override
  void initState() {
    super.initState();
    _loadOrder();
  }

  Future<void> _loadOrder() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList(_kDormOrderPrefsKey);
      if (ids != null && ids.isNotEmpty && mounted) {
        setState(() => _savedOrder = ids);
      }
    } catch (_) {}
  }

  List<Dormitory> _ordered(List<Dormitory> source) {
    final order = _savedOrder;
    if (order == null || order.isEmpty) return source;
    final byId = {for (final d in source) d.id: d};
    final result = <Dormitory>[
      for (final id in order)
        if (byId.containsKey(id)) byId[id]!,
      for (final d in source)
        if (!order.contains(d.id)) d,
    ];
    return result;
  }

  Future<void> _onReorderItem(
    List<Dormitory> fullList,
    List<Dormitory> visible,
    int oldIndex,
    int newIndex,
  ) async {
    final next = List<Dormitory>.from(fullList);
    if (_genderFilter == 'all') {
      final moved = next.removeAt(oldIndex);
      next.insert(newIndex, moved);
    } else {
      final moved = visible[oldIndex];
      final target = visible[newIndex];
      next.removeWhere((d) => d.id == moved.id);
      final targetIdx = next.indexWhere((d) => d.id == target.id);
      next.insert(oldIndex < newIndex ? targetIdx + 1 : targetIdx, moved);
    }
    final nextIds = [for (final d in next) d.id];
    HapticFeedback.selectionClick();
    setState(() => _savedOrder = nextIds);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kDormOrderPrefsKey, nextIds);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final dorms = ref.watch(dormsProvider);
    final myDorm = ref.watch(meProvider).dormitoryId;
    final muted = mutedTextColor(context);

    return Scaffold(
      body: Column(children: [
        AuraModuleHeader(
          title: 'Yurt Konum & Adresler',
          style: AuraStyle.diagonalGlow,
          seedColor: ref.watch(appearanceProvider).seedColor,
        ),
        Expanded(
          child: AsyncView<List<Dormitory>>(
            value: dorms,
            onRetry: () => ref.invalidate(dormsProvider),
            builder: (rawList) {
              final ordered = _ordered(rawList);
              final list = switch (_genderFilter) {
                'kiz' => ordered.where((d) => d.isFemale).toList(),
                'erkek' => ordered.where((d) => !d.isFemale).toList(),
                _ => ordered,
              };
              return Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<String>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: 'all',
                          label: Text('Tümü'),
                          icon: Icon(Icons.apartment_rounded, size: 17),
                        ),
                        ButtonSegment(
                          value: 'kiz',
                          label: Text('Kız'),
                          icon: Icon(Icons.female_rounded, size: 17),
                        ),
                        ButtonSegment(
                          value: 'erkek',
                          label: Text('Erkek'),
                          icon: Icon(Icons.male_rounded, size: 17),
                        ),
                      ],
                      selected: {_genderFilter},
                      onSelectionChanged: (s) => setState(() => _genderFilter = s.first),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                  child: Row(children: [
                    Icon(Icons.drag_indicator_rounded, size: 16, color: muted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Kartlara basılı tutup sürükleyerek yurt sırasını özelleştirebilirsin.',
                        style: TextStyle(fontSize: 11.5, color: muted),
                      ),
                    ),
                  ]),
                ),
                Expanded(
                  child: ReorderableListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    buildDefaultDragHandles: false,
                    itemCount: list.length,
                    onReorderItem: (oldIndex, newIndex) => _onReorderItem(ordered, list, oldIndex, newIndex),
                    itemBuilder: (_, i) {
                      final d = list[i];
                      return ReorderableDelayedDragStartListener(
                        key: ValueKey(d.id),
                        index: i,
                        child: Padding(
                          padding: EdgeInsets.only(bottom: i == list.length - 1 ? 0 : 12),
                          child: _DormCard(d: d, mine: d.id == myDorm),
                        ),
                      );
                    },
                  ),
                ),
              ]);
            },
          ),
        ),
      ]),
    );
  }
}

class _DormCard extends StatelessWidget {
  const _DormCard({required this.d, required this.mine});
  final Dormitory d;
  final bool mine;

  Uri? get _mapUri => d.lat == null || d.lng == null ? null : Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${d.lat},${d.lng}');

  Future<void> _open(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) toast(context, 'Uygulama açılamadı.', error: true);
  }

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return AuraCard(
      tint: Theme.of(context).colorScheme.primary,
      variant: d.id.hashCode.abs(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
            Pill(d.typeLabel, color: d.isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB)),
            if (mine) ...[const SizedBox(width: 6), const Pill('Yurdum', color: AppColors.success)],
            const SizedBox(width: 4),
            Icon(Icons.drag_indicator_rounded, size: 18, color: muted.withValues(alpha: 0.65)),
          ]),
          const SizedBox(height: 8),
          Text(d.fullAddress),
          const SizedBox(height: 8),
          Row(children: [
            IconButton.filledTonal(
              tooltip: 'Haritada aç / yol tarifi',
              onPressed: _mapUri == null ? null : () => _open(context, _mapUri!),
              icon: const Icon(Icons.map_outlined),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Adresi kopyala',
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: d.fullAddress));
                if (context.mounted) toast(context, 'Adres kopyalandı');
              },
              icon: const Icon(Icons.copy_rounded),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Paylaş',
              onPressed: () => SharePlus.instance.share(ShareParams(text: '${d.name}\n${d.fullAddress}${_mapUri == null ? '' : '\n$_mapUri'}')),
              icon: const Icon(Icons.share_outlined),
            ),
          ]),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Ek bilgiler', style: TextStyle(fontSize: 14)),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.phone_outlined),
                title: Text(d.phone ?? 'Telefon bilgisi girilmemiş'),
                subtitle: const Text('İletişim Numarası'),
                onTap: d.phone == null ? null : () => _open(context, Uri(scheme: 'tel', path: d.phone!.replaceAll(' ', ''))),
              ),
            ],
          ),
        ]),
      ),
    );
  }
}
