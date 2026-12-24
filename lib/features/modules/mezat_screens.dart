import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../data/repos.dart';
import '../../models/models.dart';
import 'shared.dart';

/// Ana Sayfa için kompakt **`Mezat`** kart widget’ı (Satılık & Kiralık eşya alanı).
class MezatCardWidget extends ConsumerWidget {
  const MezatCardWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(mezatItemsProvider).value ?? [];
    final satilik = items.where((m) => m.isSatilik).length;
    final kiralik = items.where((m) => m.isKiralik).length;
    final latest = items.firstOrNull;

    final muted = mutedTextColor(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AuraCard(
        tint: Theme.of(context).colorScheme.primary,
        variant: 1,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MezatScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
            child: Row(children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.apricot.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.storefront_outlined, color: AppColors.apricot),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Text('Mezat', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
                    const SizedBox(width: 6),
                    Pill('$satilik Satılık', color: AppColors.primary),
                    const SizedBox(width: 4),
                    Pill('$kiralik Kiralık', color: AppColors.community),
                  ]),
                  const SizedBox(height: 3),
                  Text(
                    latest == null
                        ? 'Kullanmadığın eşyaları sat veya kirala, mesajlaşarak anlaş.'
                        : 'Yeni: ${latest.title} • ${latest.priceText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                ]),
              ),
              Icon(Icons.chevron_right_rounded, color: muted),
            ]),
          ),
      ),
    );
  }
}

/// Öğrenciler Arası Mezat Ekranı — satılık ve kiralık eşya ilanları.
/// Telefon numaraları herkese açık gösterilmez; iletişim uygulama içi mesajlaşma iledir.
class MezatScreen extends ConsumerStatefulWidget {
  const MezatScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  ConsumerState<MezatScreen> createState() => _MezatScreenState();
}

class _MezatScreenState extends ConsumerState<MezatScreen> {
  String? _listingType;
  String? _category;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    if (me.isStaff) {
      const restricted = EmptyState(
        message: 'Mezat alanı yalnızca öğrencilere açıktır.',
        icon: Icons.lock_outline,
      );
      return widget.embedded ? restricted : Scaffold(appBar: AppBar(title: const Text('Mezat')), body: restricted);
    }

    final itemsAsync = ref.watch(mezatItemsProvider);
    final dormMap = ref.watch(dormMapProvider);

    final body = Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
        child: TextField(
          onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            hintText: 'Mezat ürünlerinde ara...',
            prefixIcon: Icon(Icons.search),
            isDense: true,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'all', label: Text('Tümü')),
            ButtonSegment(value: 'satilik', label: Text('Satılık')),
            ButtonSegment(value: 'kiralik', label: Text('Kiralık')),
          ],
          selected: {_listingType ?? 'all'},
          onSelectionChanged: (s) => setState(() => _listingType = s.first == 'all' ? null : s.first),
        ),
      ),
      ChipBar<String?>(
        options: [null, ...mezatCategories],
        selected: _category,
        onSelected: (v) => setState(() => _category = v),
        label: (v) => v ?? 'Tümü',
      ),
      Expanded(
        child: AsyncView<List<MezatItem>>(
          value: itemsAsync,
          onRetry: () => ref.invalidate(mezatItemsProvider),
          builder: (all) {
            final list = all.where((m) {
              if (_listingType != null && m.listingType != _listingType) return false;
              if (_category != null && m.category != _category) return false;
              if (_query.isNotEmpty) {
                return m.title.toLowerCase().contains(_query) || m.description.toLowerCase().contains(_query);
              }
              return true;
            }).toList();

            if (list.isEmpty) {
              return const EmptyState(
                message: 'Henüz aktif Mezat ilanı yok. İlk satılık veya kiralık ürünü sen ekle!',
                icon: Icons.storefront_outlined,
              );
            }

            final profiles = ref.watch(profilesByIdsProvider(idsKey(list.map((e) => e.userId)))).value ?? {};
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(mezatItemsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final m = list[i];
                  final mine = m.userId == me.id;
                  final accent = m.isKiralik ? AppColors.community : AppColors.primary;
                  return AuraCard(
                    tint: Theme.of(context).colorScheme.primary,
                    variant: i,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MezatDetailScreen(item: m))),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Pill(m.typeLabel, color: accent),
                            const SizedBox(width: 6),
                            Pill(m.category, color: AppColors.apricot),
                            const Spacer(),
                            Text(m.priceText, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: accent)),
                            if (mine)
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'İlanı sil',
                                icon: const Icon(Icons.delete_outline, size: 19, color: AppColors.danger),
                                onPressed: () async {
                                  if (!await confirm(context, 'Mezat ilanı silinsin mi?', ok: 'Sil')) return;
                                  if (!context.mounted) return;
                                  if (await run(context, () => ref.read(communityRepoProvider).deleteMezatItem(m.id), success: 'İlan silindi')) {
                                    ref.invalidate(mezatItemsProvider);
                                  }
                                },
                              ),
                          ]),
                          const SizedBox(height: 8),
                          Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                          const SizedBox(height: 4),
                          Text(
                            m.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: Colors.black87, height: 1.3),
                          ),
                          const SizedBox(height: 10),
                          Row(children: [
                            Expanded(child: PersonRow(profile: profiles[m.userId], dense: true)),
                            if (m.dormitoryId != null && dormMap[m.dormitoryId] != null) ...[
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  dormMap[m.dormitoryId]!.name.split(' ').take(2).join(' '),
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11, color: Colors.black54),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            const Icon(Icons.chat_bubble_outline, size: 15, color: AppColors.primary),
                          ]),
                        ]),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    ]);

    return Scaffold(
      appBar: widget.embedded
          ? null
          : AppBar(
              title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Mezat (Sat & Kirala)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                Text('Sadece öğrencilere açık • Mesajlaşmalı iletişim', style: TextStyle(fontSize: 11, color: Colors.black54)),
              ]),
            ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: widget.embedded ? 56 : 0),
        child: FloatingActionButton.extended(
          backgroundColor: const Color(0xFFB45309),
          foregroundColor: Colors.white,
          onPressed: () async {
            final created = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => const MezatFormScreen()));
            if (created == true) ref.invalidate(mezatItemsProvider);
          },
          icon: const Icon(Icons.add_business_outlined),
          label: const Text('İlan Ver'),
        ),
      ),
      body: body,
    );
  }
}

class MezatFormScreen extends ConsumerStatefulWidget {
  const MezatFormScreen({super.key});
  @override
  ConsumerState<MezatFormScreen> createState() => _MezatFormScreenState();
}

class _MezatFormScreenState extends ConsumerState<MezatFormScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _phone = TextEditingController();
  String _listingType = 'satilik';
  String _category = mezatCategories.first;
  String _rentalPeriod = 'haftalik';
  List<PickedImage> _photos = [];
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final desc = _desc.text.trim();
    final price = double.tryParse(_price.text.replaceAll(',', '.').trim());
    final phone = _phone.text.trim();

    if (title.length < 3) return toast(context, 'Ürün başlığı en az 3 karakter olmalıdır.', error: true);
    if (desc.length < 5) return toast(context, 'Açıklama en az 5 karakter olmalıdır.', error: true);
    if (price == null || price < 0) return toast(context, 'Geçerli bir fiyat girin.', error: true);
    if (!isValidTrPhone(phone)) {
      return toast(context, 'İlan açmak için geçerli bir telefon numarası (05XX...) zorunludur.', error: true);
    }

    setState(() => _busy = true);
    final ok = await run(
      context,
      () => ref.read(communityRepoProvider).createMezatItem(
            listingType: _listingType,
            category: _category,
            title: title,
            description: desc,
            price: price,
            rentalPeriod: _listingType == 'kiralik' ? _rentalPeriod : null,
            phone: phone,
            dormId: ref.read(meProvider).dormitoryId,
            photos: _photos,
          ),
      success: 'Mezat ilanın yayınlandı',
    );
    if (mounted) {
      setState(() => _busy = false);
      if (ok) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Mezat İlanı Ver')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'satilik', label: Text('Satılık'), icon: Icon(Icons.sell_outlined)),
              ButtonSegment(value: 'kiralik', label: Text('Kiralık'), icon: Icon(Icons.timelapse)),
            ],
            selected: {_listingType},
            onSelectionChanged: (s) => setState(() => _listingType = s.first),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [for (final c in mezatCategories) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) => setState(() => _category = v ?? mezatCategories.first),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _title,
            maxLength: 120,
            decoration: const InputDecoration(labelText: 'Ürün adı', hintText: 'Örn. Mini buzdolabı / Hesap makinesi'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _desc,
            maxLength: 1200,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Açıklama ve ürün durumu',
              hintText: 'Eşyanın durumunu ve teslim koşullarını yaz...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: _listingType == 'kiralik' ? 'Kira bedeli (₺)' : 'Satış fiyatı (₺)',
                  prefixIcon: const Icon(Icons.currency_lira),
                ),
              ),
            ),
            if (_listingType == 'kiralik') ...[
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _rentalPeriod,
                  decoration: const InputDecoration(labelText: 'Kira periyodu'),
                  items: [for (final e in mezatRentalPeriods.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                  onChanged: (v) => setState(() => _rentalPeriod = v ?? 'haftalik'),
                ),
              ),
            ],
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Telefon numarası (Zorunlu *)',
              hintText: '05XX XXX XX XX',
              prefixIcon: Icon(Icons.phone_outlined),
              helperText: 'Gizli tutulur; diğer öğrencilere gösterilmez, iletişim mesajlaşma ile yapılır.',
            ),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton.icon(
              onPressed: () async {
                final picked = await pickImages(max: 3 - _photos.length);
                if (picked.isNotEmpty) setState(() => _photos = [..._photos, ...picked].take(3).toList());
              },
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text('Fotoğraf Ekle (${_photos.length}/3)'),
            ),
            for (var i = 0; i < _photos.length; i++)
              Stack(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(_photos[i].bytes, width: 64, height: 64, fit: BoxFit.cover),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: InkWell(
                    onTap: () => setState(() => _photos.removeAt(i)),
                    child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 12, color: Colors.white)),
                  ),
                ),
              ]),
          ]),
          const SizedBox(height: 20),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB45309)),
            onPressed: _busy ? null : _submit,
            icon: _busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.check_circle_outline),
            label: const Text('Mezat İlanını Yayınla'),
          ),
        ]),
      );
}

class MezatDetailScreen extends ConsumerWidget {
  const MezatDetailScreen({super.key, required this.item});
  final MezatItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final mine = item.userId == me.id;
    final author = ref.watch(profilesByIdsProvider(idsKey([item.userId]))).value?[item.userId];
    final dorm = item.dormitoryId == null ? null : ref.watch(dormMapProvider)[item.dormitoryId];
    final accent = item.isKiralik ? AppColors.community : AppColors.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mezat Ürün Detayı'),
        actions: [
          if (!mine)
            IconButton(
              tooltip: 'Şikayet et',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => reportDialog(context, ref, 'mezat_item', item.id),
            ),
          if (mine)
            IconButton(
              tooltip: 'İlanı sil',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: () async {
                if (!await confirm(context, 'Mezat ilanı silinsin mi?', ok: 'Sil')) return;
                if (!context.mounted) return;
                if (await run(context, () => ref.read(communityRepoProvider).deleteMezatItem(item.id), success: 'İlan silindi')) {
                  ref.invalidate(mezatItemsProvider);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (item.photoUrls.isNotEmpty)
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: item.photoUrls.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(item.photoUrls[i], width: 260, height: 200, fit: BoxFit.cover),
              ),
            ),
          )
        else
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.storefront_outlined, size: 52, color: accent),
          ),
        const SizedBox(height: 14),
        AuraCard(
          tint: Theme.of(context).colorScheme.primary,
          variant: item.id.hashCode.abs(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, runSpacing: 6, children: [
                Pill(item.typeLabel, color: accent),
                Pill(item.category, color: AppColors.apricot),
                if (dorm != null) Pill(dorm.name.split(' ').take(2).join(' '), color: AppColors.primary),
              ]),
              const SizedBox(height: 10),
              Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19)),
              const SizedBox(height: 4),
              Text(item.priceText, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: accent)),
              const SizedBox(height: 12),
              SelectableText(item.description, style: const TextStyle(fontSize: 14.5, height: 1.4)),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: PersonRow(profile: author, dense: true)),
                Text(timeAgo(item.createdAt), style: const TextStyle(fontSize: 11.5, color: Colors.black54)),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        if (mine)
          AuraCard(
            tint: Theme.of(context).colorScheme.primary,
            variant: 2,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
              child: Consumer(
                builder: (context, ref, _) {
                  final phone = ref.watch(mezatPhoneProvider(item.id)).value;
                  return Row(children: [
                    const Icon(Icons.lock_outline, size: 18, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Kayıtlı telefonun (yalnızca sana görünür): ${phone ?? '—'}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ]);
                },
              ),
            ),
          )
        else ...[
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: accent),
            onPressed: () async {
              try {
                final convId = await ref.read(communityRepoProvider).startMezatChat(item);
                if (context.mounted) openChat(context, convId, title: 'Mezat: ${item.title}');
              } catch (e) {
                if (context.mounted) toast(context, errorMessage(e), error: true);
              }
            },
            icon: const Icon(Icons.chat_bubble_outline),
            label: Text(item.isKiralik ? 'Kiralayanla Mesajlaş' : 'Satıcıya Mesaj Gönder'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Gizlilik gereği telefon numarası gizli tutulur. İletişimi uygulama içi mesajlaşma üzerinden sürdürebilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: Colors.black54),
          ),
        ],
      ]),
    );
  }
}
