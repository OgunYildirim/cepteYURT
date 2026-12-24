import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// 4.1 Yurt Konum ve Adres Rehberi
class DormLocationsScreen extends ConsumerWidget {
  const DormLocationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dorms = ref.watch(dormsProvider);
    final myDorm = ref.watch(meProvider).dormitoryId;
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
            builder: (list) => ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _DormCard(d: list[i], mine: list[i].id == myDorm),
            ),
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
  Widget build(BuildContext context) => AuraCard(
        tint: Theme.of(context).colorScheme.primary,
        variant: d.id.hashCode.abs(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
              Pill(d.typeLabel, color: d.isFemale ? const Color(0xFFDB2777) : const Color(0xFF2563EB)),
              if (mine) ...[const SizedBox(width: 6), const Pill('Yurdum', color: AppColors.success)],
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
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.directions_bus_outlined),
                  title: Text(d.nearestStop ?? 'Bilgi girilmemiş'),
                  subtitle: const Text('En yakın otobüs / trambüs durağı'),
                ),
              ],
            ),
          ]),
        ),
      );
}
