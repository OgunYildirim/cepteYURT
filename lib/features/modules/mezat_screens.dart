import 'dart:async';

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
  String _scopeFilter = 'all';
  final _searchCtrl = TextEditingController();
  String _query = '';
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreateListing() async {
    final createdVisibility = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => MezatFormScreen(initialVisibility: _scopeFilter)),
    );
    if (createdVisibility != null && mounted) {
      ref.invalidate(mezatItemsProvider);
      setState(() => _scopeFilter = createdVisibility);
    }
  }

  Future<void> _openFilterSheet(String myDormName, String? myDormId, Dormitory? myDorm) async {
    var draftScope = _scopeFilter;
    var draftType = _listingType;
    var draftCategory = _category;
    final seedColor = ref.read(appearanceProvider).seedColor;
    final genderVal = genderDormScopeValue(myDorm);
    final genderLabel = genderDormScopeLabel(myDorm);

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, setSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    Icon(Icons.tune_rounded, color: seedColor, size: 20),
                    const SizedBox(width: 8),
                    const Text('Mezat Filtresi', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                    const Spacer(),
                    TextButton(
                      onPressed: () => setSheet(() {
                        draftScope = 'all';
                        draftType = null;
                        draftCategory = null;
                      }),
                      child: const Text('Sıfırla'),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  const Text('Yurt Kapsamı', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    ChoiceChip(
                      avatar: const Icon(Icons.public_rounded, size: 16),
                      label: const Text('Tüm Yurtlar'),
                      showCheckmark: false,
                      selected: draftScope == 'all',
                      onSelected: (_) => setSheet(() => draftScope = 'all'),
                    ),
                    if (myDorm != null)
                      ChoiceChip(
                        avatar: Icon(myDorm.isFemale ? Icons.female_rounded : Icons.male_rounded, size: 16),
                        label: Text(genderLabel),
                        showCheckmark: false,
                        selected: draftScope == genderVal,
                        onSelected: (_) => setSheet(() => draftScope = genderVal),
                      ),
                    if (myDormId != null)
                      ChoiceChip(
                        avatar: const Icon(Icons.apartment_rounded, size: 16),
                        label: Text(myDormName),
                        showCheckmark: false,
                        selected: draftScope == 'dorm',
                        onSelected: (_) => setSheet(() => draftScope = 'dorm'),
                      ),
                  ]),
                  const SizedBox(height: 14),
                  const Text('İlan Türü', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    ChoiceChip(
                      label: const Text('Tümü'),
                      showCheckmark: false,
                      selected: draftType == null,
                      onSelected: (_) => setSheet(() => draftType = null),
                    ),
                    ChoiceChip(
                      avatar: const Icon(Icons.sell_outlined, size: 16),
                      label: const Text('Satılık'),
                      showCheckmark: false,
                      selected: draftType == 'satilik',
                      onSelected: (_) => setSheet(() => draftType = 'satilik'),
                    ),
                    ChoiceChip(
                      avatar: const Icon(Icons.timelapse_rounded, size: 16),
                      label: const Text('Kiralık'),
                      showCheckmark: false,
                      selected: draftType == 'kiralik',
                      onSelected: (_) => setSheet(() => draftType = 'kiralik'),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  const Text('Kategori', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    ChoiceChip(
                      label: const Text('Tüm Kategoriler'),
                      showCheckmark: false,
                      selected: draftCategory == null,
                      onSelected: (_) => setSheet(() => draftCategory = null),
                    ),
                    for (final cat in mezatCategories)
                      ChoiceChip(
                        label: Text(cat),
                        showCheckmark: false,
                        selected: draftCategory == cat,
                        onSelected: (_) => setSheet(() => draftCategory = cat),
                      ),
                  ]),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Uygula'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (applied != true || !mounted) return;
    setState(() {
      _scopeFilter = draftScope;
      _listingType = draftType;
      _category = draftCategory;
    });
  }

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
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final myDorm = me.dormitoryId != null ? dormMap[me.dormitoryId!] : null;
    final myDormName = myDorm?.name ?? 'Benim Yurdum';
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);
    final activeFilterCount = (_scopeFilter != 'all' ? 1 : 0) + (_listingType != null ? 1 : 0) + (_category != null ? 1 : 0);

    final body = Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) {
                _searchDebounce?.cancel();
                _searchDebounce = Timer(const Duration(milliseconds: 280), () {
                  if (mounted) setState(() => _query = v.trim().toLowerCase());
                });
              },
              decoration: InputDecoration(
                hintText: 'Ürün veya anahtar kelime ara…',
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
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openFilterSheet(myDormName, me.dormitoryId, myDorm),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: activeFilterCount > 0
                    ? LinearGradient(
                        colors: [seedColor, Color.lerp(seedColor, Colors.black, 0.14)!],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: activeFilterCount > 0 ? null : scheme.surface,
                border: Border.all(
                  color: activeFilterCount > 0 ? seedColor : border,
                ),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  Icons.tune_rounded,
                  size: 17,
                  color: activeFilterCount > 0 ? Colors.white : muted,
                ),
                const SizedBox(width: 6),
                Text(
                  'Filtre',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: activeFilterCount > 0 ? Colors.white : null,
                  ),
                ),
                if (activeFilterCount > 0) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.24),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$activeFilterCount',
                      style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ]),
            ),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
        child: Row(children: [
          Icon(
            switch (_scopeFilter) {
              'dorm' => Icons.apartment_rounded,
              'female_dorms' => Icons.female_rounded,
              'male_dorms' => Icons.male_rounded,
              _ => Icons.public_rounded,
            },
            size: 13.5,
            color: seedColor,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              '${switch (_scopeFilter) {
                'dorm' => myDormName,
                'female_dorms' => 'Kız Yurtları',
                'male_dorms' => 'Erkek Yurtları',
                _ => 'Tüm Yurtlar',
              }} • ${switch (_listingType) {
                'satilik' => 'Satılık',
                'kiralik' => 'Kiralık',
                _ => 'Tümü',
              }}${_category != null ? ' • $_category' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: muted),
            ),
          ),
        ]),
      ),
      Expanded(
        child: AsyncView<List<MezatItem>>(
          value: itemsAsync,
          onRetry: () => ref.invalidate(mezatItemsProvider),
          builder: (all) {
            final list = all.where((m) {
              if (!canUserViewDormScope(
                visibility: m.visibility,
                targetDormId: m.dormitoryId,
                ownerId: m.userId,
                me: me,
                myDorm: myDorm,
              )) {
                return false;
              }
              if (_scopeFilter == 'dorm') {
                if (me.dormitoryId == null || m.visibility != 'dorm' || m.dormitoryId != me.dormitoryId) return false;
              } else if (_scopeFilter == 'female_dorms' || _scopeFilter == 'male_dorms') {
                if (m.visibility != _scopeFilter) return false;
              } else {
                if (m.visibility != 'all') return false;
              }
              if (_listingType != null && m.listingType != _listingType) return false;
              if (_category != null && m.category != _category) return false;
              if (_query.isNotEmpty) {
                return m.title.toLowerCase().contains(_query) ||
                    m.description.toLowerCase().contains(_query) ||
                    m.category.toLowerCase().contains(_query);
              }
              return true;
            }).toList();

            if (list.isEmpty) {
              return const EmptyState(
                message: 'Seçilen filtrede Mezat ilanı bulunamadı.',
                icon: Icons.storefront_outlined,
              );
            }

            final profiles = ref.watch(profilesByIdsProvider(idsKey(list.map((e) => e.userId)))).value ?? {};
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(mezatItemsProvider),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final m = list[i];
                  final mine = m.userId == me.id;
                  final accent = m.isKiralik ? AppColors.community : AppColors.primary;
                  return AuraCard(
                    tint: scheme.primary,
                    variant: i,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MezatDetailScreen(item: m))),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: m.photoUrls.isNotEmpty
                                ? Image.network(
                                    m.photoUrls.first,
                                    width: 56,
                                    height: 56,
                                    cacheWidth: 220,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => _CategoryThumb(accent: accent, isKiralik: m.isKiralik),
                                  )
                                : _CategoryThumb(accent: accent, isKiralik: m.isKiralik),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(children: [
                                Pill(m.typeLabel, color: accent),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    m.category,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 11.5, color: muted, fontWeight: FontWeight.w600),
                                  ),
                                ),
                                Text(m.priceText, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: accent)),
                              ]),
                              const SizedBox(height: 5),
                              Text(m.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                              const SizedBox(height: 3),
                              Text(
                                m.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12.5, color: muted, height: 1.3),
                              ),
                            ]),
                          ),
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
                        const SizedBox(height: 10),
                        Row(children: [
                          Expanded(child: PersonRow(profile: profiles[m.userId], dense: true)),
                          if (m.dormitoryId != null && dormMap[m.dormitoryId] != null) ...[
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                dormMap[m.dormitoryId]!.name.split(' ').take(2).join(' '),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: muted),
                              ),
                            ),
                          ],
                          const SizedBox(width: 8),
                          Icon(Icons.chat_bubble_outline_rounded, size: 15, color: scheme.primary),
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
              title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Mezat (Sat & Kirala)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                Text('Sadece öğrencilere açık • Mesajlaşmalı iletişim', style: TextStyle(fontSize: 11, color: mutedTextColor(context))),
              ]),
            ),
      floatingActionButton: CompactActionFab(
        label: 'İlan Ver',
        onPressed: _openCreateListing,
      ),
      body: body,
    );
  }
}

class _CategoryThumb extends StatelessWidget {
  const _CategoryThumb({required this.accent, required this.isKiralik});
  final Color accent;
  final bool isKiralik;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        isKiralik ? Icons.timelapse_rounded : Icons.storefront_outlined,
        color: accent,
        size: 24,
      ),
    );
  }
}

class MezatFormScreen extends ConsumerStatefulWidget {
  const MezatFormScreen({super.key, this.initialVisibility = 'all'});
  final String initialVisibility;
  @override
  ConsumerState<MezatFormScreen> createState() => _MezatFormScreenState();
}

class _MezatFormScreenState extends ConsumerState<MezatFormScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  String _listingType = 'satilik';
  String _category = mezatCategories.first;
  String _rentalPeriod = 'haftalik';
  late String _visibility = widget.initialVisibility;
  List<PickedImage> _photos = [];
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final desc = _desc.text.trim();
    final price = double.tryParse(_price.text.replaceAll(',', '.').trim());

    if (title.length < 3) return toast(context, 'Ürün başlığı en az 3 karakter olmalıdır.', error: true);
    if (desc.length < 5) return toast(context, 'Açıklama en az 5 karakter olmalıdır.', error: true);
    if (price == null || price < 0) return toast(context, 'Geçerli bir fiyat girin.', error: true);

    final me = ref.read(meProvider);
    if (!guardTrustAction(context, me.trustScore, actionLabel: 'Mezat ilanı açma')) return;
    if (_visibility != 'all' && me.dormitoryId == null) {
      return toast(context, 'Yurt bilgin bulunamadığı için Tüm Yurtlar seçilmeli.', error: true);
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
            dormId: me.dormitoryId,
            visibility: _visibility,
            photos: _photos,
          ),
      success: 'Mezat ilanın yayınlandı',
    );
    if (mounted) {
      setState(() => _busy = false);
      if (ok) Navigator.pop(context, _visibility);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final dormMap = ref.watch(dormMapProvider);
    final myDorm = me.dormitoryId != null ? dormMap[me.dormitoryId!] : null;
    final myDormName = myDorm?.name ?? 'Benim Yurdum';
    final genderVal = genderDormScopeValue(myDorm);
    final genderLabel = genderDormScopeLabel(myDorm);
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);
    final accent = _listingType == 'kiralik' ? AppColors.community : scheme.primary;

    return Scaffold(
      appBar: AppBar(title: const Text('Mezat İlanı Ver')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // 1. Tür & Kategori Kartı
        AuraCard(
          tint: accent,
          variant: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('1. İlan Türü ve Kategori', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: _ListingTypeTile(
                    label: 'Satılık',
                    subtitle: 'Eşyanı devret / sat',
                    icon: Icons.sell_outlined,
                    selected: _listingType == 'satilik',
                    color: scheme.primary,
                    onTap: () => setState(() => _listingType = 'satilik'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ListingTypeTile(
                    label: 'Kiralık',
                    subtitle: 'Günlük / haftalık ver',
                    icon: Icons.timelapse_rounded,
                    selected: _listingType == 'kiralik',
                    color: AppColors.community,
                    onTap: () => setState(() => _listingType = 'kiralik'),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: [for (final c in mezatCategories) DropdownMenuItem(value: c, child: Text(c))],
                onChanged: (v) => setState(() => _category = v ?? mezatCategories.first),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // Kimler Görebilsin?
        AuraCard(
          tint: accent,
          variant: 3,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Kimler Görebilsin?', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    const ButtonSegment(
                      value: 'all',
                      icon: Icon(Icons.public_rounded, size: 15),
                      label: Text('Tümü', overflow: TextOverflow.ellipsis),
                    ),
                    ButtonSegment(
                      value: genderVal,
                      enabled: myDorm != null,
                      icon: Icon(myDorm?.isFemale == true ? Icons.female_rounded : Icons.male_rounded, size: 15),
                      label: Text(genderLabel, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    ButtonSegment(
                      value: 'dorm',
                      enabled: me.dormitoryId != null,
                      icon: const Icon(Icons.apartment_rounded, size: 15),
                      label: const Text('Yurdum', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  selected: {_visibility},
                  onSelectionChanged: (s) => setState(() => _visibility = s.first),
                ),
              ),
              const SizedBox(height: 8),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(
                  switch (_visibility) {
                    'dorm' => Icons.lock_outline_rounded,
                    'female_dorms' => Icons.female_rounded,
                    'male_dorms' => Icons.male_rounded,
                    _ => Icons.public_rounded,
                  },
                  size: 16,
                  color: muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    switch (_visibility) {
                      'dorm' => 'Bu ilan yalnızca $myDormName öğrencilerine görünür; diğer yurt akışlarında yer almaz.',
                      'female_dorms' => 'Bu ilan yalnızca Malatya’daki Kız Yurtları öğrencilerine görünür; erkek yurtlarında yer almaz.',
                      'male_dorms' => 'Bu ilan yalnızca Malatya’daki Erkek Yurtları öğrencilerine görünür; kız yurtlarında yer almaz.',
                      _ => 'Bu ilan Malatya’daki tüm yurtların ortak Mezat akışında yayınlanır.',
                    },
                    style: TextStyle(fontSize: 12, color: muted, height: 1.3),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // 2. Ürün Bilgileri Kartı
        AuraCard(
          tint: accent,
          variant: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('2. Ürün Bilgileri', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
              const SizedBox(height: 10),
              TextField(
                controller: _title,
                maxLength: 120,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Ürün adı',
                  hintText: 'Örn. Mini buzdolabı / Hesap makinesi',
                  counterText: '',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _desc,
                maxLength: 1200,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Açıklama ve ürün durumu',
                  hintText: 'Eşyanın durumu, teslim yeri (blok/yurt) ve varsa ek bilgileri yaz…',
                  alignLabelWithHint: true,
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // 3. Fiyatlandırma & Fotoğraflar
        AuraCard(
          tint: accent,
          variant: 2,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('3. Fiyat ve Görseller', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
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
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final quick in [0, 50, 100, 250, 500])
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(quick == 0 ? 'Ücretsiz (0 ₺)' : '$quick ₺', style: const TextStyle(fontSize: 11.5)),
                    onPressed: () => setState(() => _price.text = '$quick'),
                  ),
              ]),
              const SizedBox(height: 12),
              Text('Fotoğraflar (${_photos.length}/3)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: muted)),
              const SizedBox(height: 8),
              Wrap(spacing: 10, runSpacing: 10, children: [
                if (_photos.length < 3)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      final picked = await pickImages(max: 3 - _photos.length);
                      if (picked.isNotEmpty) setState(() => _photos = [..._photos, ...picked].take(3).toList());
                    },
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                        color: accent.withValues(alpha: 0.06),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.add_a_photo_outlined, size: 22, color: accent),
                        const SizedBox(height: 4),
                        Text('Ekle', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                      ]),
                    ),
                  ),
                for (var i = 0; i < _photos.length; i++)
                  Stack(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(_photos[i].bytes, width: 74, height: 74, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 3,
                      right: 3,
                      child: InkWell(
                        onTap: () => setState(() => _photos.removeAt(i)),
                        child: const CircleAvatar(
                          radius: 10,
                          backgroundColor: Colors.black54,
                          child: Icon(Icons.close, size: 12, color: Colors.white),
                        ),
                      ),
                    ),
                  ]),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        const TrustScoreWarningBanner(),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _busy ? null : _submit,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.check_circle_outline),
          label: const Text('Mezat İlanını Yayınla', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
        ),
        ]),
      ),
    );
  }
}

class _ListingTypeTile extends StatelessWidget {
  const _ListingTypeTile({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label, subtitle;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final border = subtleBorderColor(context);
    final muted = mutedTextColor(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? color.withValues(alpha: 0.1) : Colors.transparent,
          border: Border.all(color: selected ? color : border, width: selected ? 1.6 : 1),
        ),
        child: Row(children: [
          Icon(icon, size: 20, color: selected ? color : muted),
          const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: selected ? color : null)),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: muted)),
            ]),
          ),
        ]),
      ),
    );
  }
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
          if (!mine) ...[
            IconButton(
              tooltip: 'Şikayet et',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () => reportDialog(context, ref, 'mezat_item', item.id),
            ),
            IconButton(
              tooltip: 'Kullanıcıyı engelle',
              icon: const Icon(Icons.block_outlined),
              onPressed: () async {
                final blocked = await blockUserDialog(
                  context,
                  ref,
                  userId: item.userId,
                  displayName: author?.name,
                );
                if (blocked && context.mounted) Navigator.pop(context);
              },
            ),
          ],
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
                child: Image.network(item.photoUrls[i], width: 260, height: 200, cacheWidth: 900, fit: BoxFit.cover),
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
                Text(timeAgo(item.createdAt), style: TextStyle(fontSize: 11.5, color: mutedTextColor(context))),
              ]),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        if (!mine) ...[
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
          Text(
            'İlan sahibiyle görüşmeleri uygulama içi sohbet üzerinden güvenle sürdürebilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: mutedTextColor(context)),
          ),
        ],
      ]),
    );
  }
}
