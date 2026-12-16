import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/core.dart';
import '../../core/duty_pharmacy_service.dart';
import '../../data/providers.dart';

/// Ana Sayfa için canlı **Malatya Nöbetçi Eczane** kart widget’ı.
class DutyPharmacyCardWidget extends ConsumerWidget {
  const DutyPharmacyCardWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dutyPharmaciesProvider);
    final subtitle = async.when(
      loading: () => 'Canlı liste yükleniyor...',
      error: (_, _) => 'Güncel nöbetçi eczaneleri görmek için dokunun',
      data: (res) => res.items.isEmpty
          ? 'Şu an listelenen nöbetçi eczane yok'
          : 'Bugün: ${res.items.first.name} (${res.items.length} eczane)',
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        color: AppColors.danger.withValues(alpha: 0.06),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.25)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DutyPharmaciesScreen())),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.local_pharmacy_outlined, color: AppColors.danger),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Flexible(
                      child: Text(
                        'Malatya Nöbetçi Eczane',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Pill('CANLI', color: AppColors.danger),
                  ]),
                  const SizedBox(height: 3),
                  Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black87)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: AppColors.danger),
            ]),
          ),
        ),
      ),
    );
  }
}

/// İnternetten canlı olarak çekilen Malatya nöbetçi eczaneleri ekranı.
class DutyPharmaciesScreen extends ConsumerStatefulWidget {
  const DutyPharmaciesScreen({super.key});
  @override
  ConsumerState<DutyPharmaciesScreen> createState() => _DutyPharmaciesScreenState();
}

class _DutyPharmaciesScreenState extends ConsumerState<DutyPharmaciesScreen> {
  String? _district;
  String _query = '';

  Future<void> _openExternal(Uri uri, String errorMsg) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) toast(context, errorMsg, error: true);
    } catch (_) {
      if (mounted) toast(context, errorMsg, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(dutyPharmaciesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Malatya Nöbetçi Eczane', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
          Text('Canlı veri • Malatya Eczacı Odası', style: TextStyle(fontSize: 11, color: Colors.black54)),
        ]),
        actions: [
          IconButton(
            tooltip: 'Yenile',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(dutyPharmaciesProvider),
          ),
          IconButton(
            tooltip: 'Resmi Sayfayı Aç',
            icon: const Icon(Icons.open_in_new),
            onPressed: () => _openExternal(Uri.parse(officialMalatyaPharmacyUrl), 'Resmi sayfa açılamadı.'),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_outlined, size: 48, color: AppColors.danger),
              const SizedBox(height: 12),
              Text(
                err.toString().replaceFirst('Exception: ', '').replaceFirst('UnsupportedError: ', ''),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(120, 42)),
                  onPressed: () => ref.invalidate(dutyPharmaciesProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tekrar Dene'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(140, 42)),
                  onPressed: () => _openExternal(Uri.parse(officialMalatyaPharmacyUrl), 'Resmi sayfa açılamadı.'),
                  icon: const Icon(Icons.open_in_new),
                  label: const Text('Resmi Sayfayı Aç'),
                ),
              ]),
            ]),
          ),
        ),
        data: (result) {
          final districts = <String>{for (final p in result.items) p.district}.toList()..sort();
          final list = result.items.where((p) {
            if (_district != null && p.district != _district) return false;
            if (_query.isNotEmpty) {
              final q = _query;
              return p.name.toLowerCase().contains(q) ||
                  p.address.toLowerCase().contains(q) ||
                  p.district.toLowerCase().contains(q);
            }
            return true;
          }).toList();

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(dutyPharmaciesProvider),
            child: ListView(padding: const EdgeInsets.only(bottom: 32), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Card(
                  color: AppColors.success.withValues(alpha: 0.06),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(children: [
                      const Icon(Icons.verified_outlined, size: 18, color: AppColors.success),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kaynak: ${result.sourceName} • ${result.items.length} eczane • ${fmtTime(result.fetchedAt)} itibarıyla canlı',
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'Eczane adı, mahalle veya cadde ara...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                ),
              ),
              if (districts.length > 1)
                ChipBar<String?>(
                  options: [null, ...districts],
                  selected: _district,
                  onSelected: (v) => setState(() => _district = v),
                  label: (v) => v ?? 'Tümü',
                ),
              if (list.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: EmptyState(message: 'Aramaya uygun nöbetçi eczane bulunamadı.', icon: Icons.local_pharmacy_outlined),
                )
              else
                for (final p in list)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: _DutyPharmacyCard(
                      pharmacy: p,
                      onCall: () => _openExternal(Uri.parse('tel:${p.dialPhone}'), 'Arama başlatılamadı.'),
                      onMap: () => _openExternal(p.mapsUri, 'Harita uygulaması açılamadı.'),
                      onCopy: () async {
                        await Clipboard.setData(ClipboardData(text: '${p.name} - ${p.address}'));
                        if (context.mounted) toast(context, 'Adres kopyalandı');
                      },
                      onShare: () => SharePlus.instance.share(ShareParams(text: p.shareText)),
                    ),
                  ),
            ]),
          );
        },
      ),
    );
  }
}

class _DutyPharmacyCard extends StatelessWidget {
  const _DutyPharmacyCard({
    required this.pharmacy,
    required this.onCall,
    required this.onMap,
    required this.onCopy,
    required this.onShare,
  });

  final DutyPharmacy pharmacy;
  final VoidCallback onCall, onMap, onCopy, onShare;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.local_pharmacy, color: AppColors.danger, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(pharmacy.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  const SizedBox(height: 2),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    Pill(pharmacy.district, color: AppColors.primary),
                    if (pharmacy.hoursNote != null) Pill(pharmacy.hoursNote!, color: AppColors.danger, icon: Icons.schedule),
                  ]),
                ]),
              ),
            ]),
            if (pharmacy.address.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.location_on_outlined, size: 17, color: Colors.black54),
                const SizedBox(width: 6),
                Expanded(child: SelectableText(pharmacy.address, style: const TextStyle(fontSize: 13, height: 1.35))),
              ]),
            ],
            if (pharmacy.phone.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.phone_outlined, size: 17, color: Colors.black54),
                const SizedBox(width: 6),
                Text(pharmacy.displayPhone, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              ]),
            ],
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (pharmacy.phone.isNotEmpty)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.success,
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: onCall,
                  icon: const Icon(Icons.call, size: 16),
                  label: const Text('Ara'),
                ),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                onPressed: onMap,
                icon: const Icon(Icons.directions_outlined, size: 16),
                label: const Text('Konum / Yol Tarifi'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 38),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                onPressed: onCopy,
                icon: const Icon(Icons.copy, size: 15),
                label: const Text('Kopyala'),
              ),
              IconButton(
                tooltip: 'Paylaş',
                onPressed: onShare,
                icon: const Icon(Icons.share_outlined),
              ),
            ]),
          ]),
        ),
      );
}
