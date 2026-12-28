import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import 'shared.dart';

const placeTags = {'sessiz_ders': 'Sessiz Ders Çalışma', 'uygun_yemek': 'Uygun Fiyatlı Yemek', 'gece_acik': 'Gece Açık', 'sosyal': 'Sosyal / Kafe'};

/// 17. Malatya Mekan Önerileri
class PlacesScreen extends ConsumerStatefulWidget {
  const PlacesScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  ConsumerState<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends ConsumerState<PlacesScreen> {
  String? _tag;
  final _searchCtrl = TextEditingController();
  String _query = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: widget.embedded ? null : AppBar(title: const Text('Malatya Mekan Önerileri')),
        floatingActionButton: CompactActionFab(
          label: 'Mekan Öner',
          icon: Icons.add_location_alt_outlined,
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const _PlaceForm()));
            ref.invalidate(placesProvider);
          },
        ),
        body: AsyncView<List<Place>>(
          value: ref.watch(placesProvider),
          onRetry: () => ref.invalidate(placesProvider),
          builder: (all) {
            final list = all.where((p) {
              if (_tag != null && !p.tags.contains(_tag)) return false;
              if (_query.isNotEmpty) {
                final hay = '${p.name} ${p.description ?? ''} ${p.transportNote ?? ''} ${p.address ?? ''} ${p.campaignText ?? ''}'.toLowerCase();
                if (!hay.contains(_query)) return false;
              }
              return true;
            }).toList();
            return ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) {
                    _searchDebounce?.cancel();
                    _searchDebounce = Timer(const Duration(milliseconds: 280), () {
                      if (mounted) setState(() => _query = v.trim().toLowerCase());
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Mekan, semt veya özellik ara…',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    isDense: true,
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          ),
                  ),
                ),
              ),
              ChipBar<String?>(options: [null, ...placeTags.keys], selected: _tag, onSelected: (v) => setState(() => _tag = v), label: (k) => k == null ? 'Tümü' : placeTags[k]!),
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(40), child: EmptyState(message: 'Bu filtrede mekan yok. İlk öneriyi sen yap!', icon: Icons.place_outlined)),
              for (final p in list) Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: _PlaceCard(p: p)),
            ]);
          },
        ),
      );
}

class _PlaceCard extends ConsumerWidget {
  const _PlaceCard({required this.p});
  final Place p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final canReport = !p.isActiveSponsored && p.createdBy != me.id;
    return AuraCard(
        tint: p.isActiveSponsored ? AppColors.apricot : Theme.of(context).colorScheme.primary,
        variant: p.id.hashCode.abs(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Row(children: [
                  Flexible(child: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                  if (p.isActiveSponsored) ...[
                    const SizedBox(width: 8),
                    const Pill('Reklam', color: AppColors.apricot, icon: Icons.campaign_outlined),
                  ],
                ]),
              ),
              const Icon(Icons.star_rounded, color: AppColors.apricot, size: 20),
              Text(' ${p.avgRating.toStringAsFixed(1)} (${p.voteCount})'),
            ]),
            if (p.isActiveSponsored && (p.campaignText ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.apricot.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.apricot.withValues(alpha: 0.35)),
                ),
                child: Row(children: [
                  const Icon(Icons.local_offer_rounded, size: 16, color: AppColors.apricot),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      p.campaignText!.trim(),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.apricot),
                    ),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 6),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final t in p.tags) Pill(placeTags[t] ?? t),
              if (p.studentDiscount) const Pill('Öğrenci İndirimi Var', color: AppColors.success, icon: Icons.local_offer_outlined),
            ]),
            if (p.description != null && p.description!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(p.description!)),
            if (p.transportNote != null && p.transportNote!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [Icon(Icons.directions_bus_outlined, size: 16, color: mutedTextColor(context)), const SizedBox(width: 6), Expanded(child: Text(p.transportNote!, style: TextStyle(color: mutedTextColor(context))))])),
            const SizedBox(height: 8),
            Row(children: [
              const Text('Puanın: ', style: TextStyle(fontSize: 12)),
              for (var s = 1; s <= 5; s++)
                InkWell(
                  onTap: () async {
                    if (await run(context, () => ref.read(communityRepoProvider).votePlace(p.id, s), success: 'Puanın kaydedildi')) ref.invalidate(placesProvider);
                  },
                  child: Icon((p.myRating ?? 0) >= s ? Icons.star_rounded : Icons.star_outline_rounded, color: AppColors.apricot, size: 26),
                ),
              const Spacer(),
              if (canReport)
                IconButton(
                  tooltip: 'Öneriyi şikayet et',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.flag_outlined, size: 19, color: mutedTextColor(context)),
                  onPressed: () => reportDialog(context, ref, 'place', p.id),
                ),
              if (p.lat != null && p.lng != null || (p.address ?? '').isNotEmpty)
                TextButton.icon(
                  onPressed: () => launchUrl(
                    p.lat != null && p.lng != null ? Uri.parse('https://www.google.com/maps/search/?api=1&query=${p.lat},${p.lng}') : Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '${p.name} ${p.address} Malatya'}),
                    mode: LaunchMode.externalApplication,
                  ),
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Harita'),
                ),
            ]),
          ]),
        ),
      );
  }
}

class _PlaceForm extends ConsumerStatefulWidget {
  const _PlaceForm();
  @override
  ConsumerState<_PlaceForm> createState() => _PlaceFormState();
}

class _PlaceFormState extends ConsumerState<_PlaceForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _address = TextEditingController();
  final _transport = TextEditingController();
  final Set<String> _tags = {};
  bool _discount = false;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _address.dispose();
    _transport.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mekan Öner')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Mekan adı'), validator: (v) => (v ?? '').trim().length < 2 ? 'Mekan adı girin' : null),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final e in placeTags.entries) FilterChip(label: Text(e.value), selected: _tags.contains(e.key), onSelected: (s) => setState(() => s ? _tags.add(e.key) : _tags.remove(e.key)))]),
            const SizedBox(height: 12),
            TextFormField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'Neden öneriyorsun?', alignLabelWithHint: true)),
            const SizedBox(height: 12),
            TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'Adres / semt')),
            const SizedBox(height: 12),
            TextFormField(controller: _transport, decoration: const InputDecoration(labelText: 'Yurttan ulaşım notu (hangi otobüs/trambüs)')),
            SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Öğrenci indirimi var'), value: _discount, onChanged: (v) => setState(() => _discount = v)),
            const SizedBox(height: 12),
            const TrustScoreWarningBanner(),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (!_form.currentState!.validate()) return;
                      if (_tags.isEmpty) return toast(context, 'En az bir etiket seçin.', error: true);
                      final me = ref.read(meProvider);
                      if (!guardTrustAction(context, me.trustScore, actionLabel: 'Mekan önerisi ekleme')) return;
                      setState(() => _busy = true);
                      final ok = await run(context, () => ref.read(communityRepoProvider).addPlace(name: _name.text.trim(), tags: _tags.toList(), description: _desc.text.trim(), address: _address.text.trim(), transportNote: _transport.text.trim(), discount: _discount), success: 'Mekan eklendi');
                      if (!context.mounted) return;
                      setState(() => _busy = false);
                      if (ok) Navigator.pop(context);
                    },
              child: const Text('Kaydet'),
            ),
          ]),
        ),
      );
}
