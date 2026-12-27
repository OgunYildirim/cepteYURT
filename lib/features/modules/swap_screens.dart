import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../auth/profile_setup_screen.dart';
import 'shared.dart';

String _targets(Map<String, Dormitory> dorms, SwapListing l) => l.targetDormIds.map((id) => dormName(dorms, id)).join(', ');

/// 4.2 Becayiş — liste (sekme içinde `embedded`, ya da tam ekran)
class SwapScreen extends ConsumerStatefulWidget {
  const SwapScreen({super.key, this.embedded = false});
  final bool embedded;
  @override
  ConsumerState<SwapScreen> createState() => _SwapScreenState();
}

class _SwapScreenState extends ConsumerState<SwapScreen> {
  String? _from, _to, _room;

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final dorms = ref.watch(dormMapProvider);
    final mine = ref.watch(mySwapProvider);
    final listings = ref.watch(swapListingsProvider);
    final myType = dorms[me.dormitoryId]?.type;
    final sameType = dorms.values.where((d) => d.type == myType).toList();

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: const Text('Becayiş (Nakil)')),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: widget.embedded ? 56 : 0),
        child: FloatingActionButton.extended(
          onPressed: () async {
            if (mine.value != null) return toast(context, 'Zaten aktif bir becayiş ilanın var. Yenisini açmak için önce arşivle.', error: true);
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const SwapFormScreen()));
            ref.invalidate(mySwapProvider);
            ref.invalidate(swapListingsProvider);
          },
          icon: const Icon(Icons.add),
          label: const Text('İlan Aç'),
        ),
      ),
      body: AsyncView<List<SwapListing>>(
        value: listings,
        onRetry: () => ref.invalidate(swapListingsProvider),
        builder: (all) {
          final others = all.where((l) => l.userId != me.id).where((l) {
            if (_from != null && l.fromDormId != _from) return false;
            if (_to != null && !l.targetDormIds.contains(_to)) return false;
            if (_room != null && l.roomType != _room) return false;
            return true;
          }).toList();
          final owners = ref.watch(profilesByIdsProvider(idsKey(others.map((l) => l.userId)))).value ?? {};

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(swapListingsProvider);
              ref.invalidate(mySwapProvider);
            },
            child: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              if (mine.value != null)
                Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: MySwapCard(listing: mine.value!, compact: true)),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Wrap(spacing: 8, runSpacing: 8, children: [
                  _Filter(label: 'Mevcut yurt', value: _from, items: {for (final d in sameType) d.id: d.name}, onChanged: (v) => setState(() => _from = v)),
                  _Filter(label: 'Gitmek istediği yurt', value: _to, items: {for (final d in sameType) d.id: d.name}, onChanged: (v) => setState(() => _to = v)),
                  _Filter(label: 'Oda tipi', value: _room, items: roomTypes, onChanged: (v) => setState(() => _room = v)),
                ]),
              ),
              if (others.isEmpty) const Padding(padding: EdgeInsets.all(40), child: EmptyState(message: 'Uygun becayiş ilanı bulunamadı.\nYurt tipin (Kız/Erkek) ile uyumsuz ilanlar otomatik gizlenir.', icon: Icons.swap_horiz_rounded)),
              for (final l in others)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: SwapCard(l: l, owner: owners[l.userId], mineFromDorm: me.dormitoryId),
                ),
            ]),
          );
        },
      ),
    );
  }
}

class _Filter extends StatelessWidget {
  const _Filter({required this.label, required this.value, required this.items, required this.onChanged});
  final String label;
  final String? value;
  final Map<String, String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => PopupMenuButton<String?>(
        onSelected: onChanged,
        itemBuilder: (_) => [PopupMenuItem(value: null, child: Text('$label: Tümü')), for (final e in items.entries) PopupMenuItem(value: e.key, child: Text(e.value))],
        child: Chip(
          avatar: Icon(value == null ? Icons.filter_list : Icons.check, size: 16),
          label: Text(value == null ? label : items[value] ?? label, style: const TextStyle(fontSize: 12)),
          backgroundColor: value == null ? null : AppColors.primary.withValues(alpha: 0.15),
        ),
      );
}

class SwapCard extends ConsumerWidget {
  const SwapCard({super.key, required this.l, required this.owner, this.mineFromDorm});
  final SwapListing l;
  final PublicProfile? owner;
  final String? mineFromDorm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dorms = ref.watch(dormMapProvider);
    // Çapraz eşleşme adayı: karşı taraf benim yurduma gelmek istiyor
    final crossCandidate = mineFromDorm != null && l.targetDormIds.contains(mineFromDorm);
    return AuraCard(
      tint: Theme.of(context).colorScheme.primary,
      variant: l.id.hashCode.abs(),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SwapDetailScreen(l: l, owner: owner))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(dormName(dorms, l.fromDormId), style: const TextStyle(fontWeight: FontWeight.w800))),
            const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Icon(Icons.arrow_forward_rounded, color: AppColors.community)),
            Expanded(child: Text(_targets(dorms, l), textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 4, children: [
            if (l.roomType != null) Pill(roomTypes[l.roomType] ?? l.roomType!, color: Colors.blueGrey),
            if (l.isUrgent) const Pill('ACİL', color: AppColors.danger),
            if (crossCandidate) const Pill('Sana uygun', color: AppColors.success, icon: Icons.auto_awesome),
            Pill(timeAgo(l.createdAt), color: Colors.grey),
          ]),
          const Divider(height: 20),
          PersonRow(profile: owner),
        ]),
      ),
    );
  }
}

class SwapDetailScreen extends ConsumerWidget {
  const SwapDetailScreen({super.key, required this.l, required this.owner});
  final SwapListing l;
  final PublicProfile? owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dorms = ref.watch(dormMapProvider);
    final me = ref.watch(meProvider);
    final requests = ref.watch(swapRequestsProvider).value ?? [];
    final existing = requests.where((r) => r.listingId == l.id && r.requesterId == me.id).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Becayiş İlanı'), actions: [IconButton(icon: const Icon(Icons.flag_outlined), onPressed: () => reportDialog(context, ref, 'swap_listing', l.id))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        AuraCard(
          tint: Theme.of(context).colorScheme.primary,
          variant: 0,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Mevcut yurt', style: TextStyle(color: mutedTextColor(context))),
              Text(dormName(dorms, l.fromDormId), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Icon(Icons.south_rounded, color: AppColors.community)),
              Text('Gitmek istediği yurt(lar)', style: TextStyle(color: mutedTextColor(context))),
              Text(_targets(dorms, l), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(spacing: 6, children: [
                if (l.roomType != null) Pill('Oda: ${roomTypes[l.roomType] ?? l.roomType}', color: Colors.blueGrey),
                if (l.isUrgent) const Pill('ACİL', color: AppColors.danger),
                Pill('Yayın: ${fmtDate(l.createdAt)}', color: Colors.grey),
                Pill('Bitiş: ${fmtDate(l.expiresAt)}', color: Colors.grey),
              ]),
              if (l.reason != null && l.reason!.isNotEmpty) ...[const SizedBox(height: 12), Text('Nakil nedeni', style: TextStyle(color: mutedTextColor(context))), Text(l.reason!)],
            ]),
          ),
        ),
        const SizedBox(height: 12),
        AuraCard(tint: Theme.of(context).colorScheme.primary, variant: 1, child: Padding(padding: const EdgeInsets.fromLTRB(14, 20, 14, 14), child: PersonRow(profile: owner))),
        const SizedBox(height: 8),
        Text('Telefon numarası paylaşılmaz. Talebin onaylanınca uygulama içi sohbet açılır.', style: TextStyle(color: mutedTextColor(context), fontSize: 12)),
        const SizedBox(height: 16),
        if (existing != null)
          AuraCard(tint: Theme.of(context).colorScheme.primary, variant: 2, child: Padding(padding: const EdgeInsets.only(top: 10), child: ListTile(leading: const Icon(Icons.hourglass_top), title: Text(switch (existing.status) { 'pending' => 'Talebin gönderildi, yanıt bekleniyor', 'accepted' => 'Talebin onaylandı', 'rejected' => 'Talebin reddedildi', _ => 'Talep: ${existing.status}' }))))
        else
          FilledButton.icon(
            icon: const Icon(Icons.send),
            label: const Text('Becayiş Talebi Gönder'),
            onPressed: () async {
              final c = TextEditingController();
              final msg = await showDialog<String>(
                context: context,
                builder: (d) => AlertDialog(
                  title: const Text('Talep mesajı'),
                  content: TextField(controller: c, maxLines: 3, decoration: const InputDecoration(hintText: 'İsteğe bağlı kısa bir not')),
                  actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Vazgeç')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Gönder'))],
                ),
              );
              c.dispose();
              if (msg == null || !context.mounted) return;
              if (await run(context, () => ref.read(communityRepoProvider).sendSwapRequest(l.id, msg.isEmpty ? null : msg), success: 'Talebin ilan sahibine iletildi')) {
                ref.invalidate(swapRequestsProvider);
              }
            },
          ),
      ]),
    );
  }
}

class SwapFormScreen extends ConsumerStatefulWidget {
  const SwapFormScreen({super.key});
  @override
  ConsumerState<SwapFormScreen> createState() => _SwapFormScreenState();
}

class _SwapFormScreenState extends ConsumerState<SwapFormScreen> {
  String? _roomType;
  final Set<String> _targets = {};
  final _reason = TextEditingController();
  bool _urgent = false;
  int _days = 30;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _roomType = ref.read(profileProvider).value?.roomType;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final dorms = ref.watch(dormMapProvider);
    final mine = dorms[me.dormitoryId];
    final options = dorms.values.where((d) => d.type == mine?.type && d.id != me.dormitoryId).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Becayiş İlanı Oluştur')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        InputDecorator(decoration: const InputDecoration(labelText: 'Mevcut yurdum'), child: Text(mine?.name ?? '—')),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _roomType,
          decoration: const InputDecoration(labelText: 'Mevcut oda tipi'),
          items: [for (final e in roomTypes.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
          onChanged: (v) => setState(() => _roomType = v),
        ),
        const SectionTitle('Gitmek istediğim yurtlar', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final d in options)
            FilterChip(
              label: Text(d.name),
              selected: _targets.contains(d.id),
              onSelected: (s) => setState(() => s ? _targets.add(d.id) : _targets.remove(d.id)),
            ),
        ]),
        if (options.isEmpty) Text('Aynı tipte başka yurt yok.', style: TextStyle(color: mutedTextColor(context))),
        const SizedBox(height: 16),
        TextField(controller: _reason, maxLines: 3, decoration: const InputDecoration(labelText: 'Nakil nedeni / açıklama', alignLabelWithHint: true)),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Acil'), value: _urgent, onChanged: (v) => setState(() => _urgent = v)),
        DropdownButtonFormField<int>(
          initialValue: _days,
          decoration: const InputDecoration(labelText: 'İlan aktiflik süresi'),
          items: const [DropdownMenuItem(value: 7, child: Text('7 gün')), DropdownMenuItem(value: 15, child: Text('15 gün')), DropdownMenuItem(value: 30, child: Text('30 gün'))],
          onChanged: (v) => setState(() => _days = v ?? 30),
        ),
        const SizedBox(height: 8),
        Text('Karşılıklı (çapraz) eşleşme bulunursa her iki tarafa bildirim gönderilir.', style: TextStyle(color: mutedTextColor(context), fontSize: 12)),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _busy
              ? null
              : () async {
                  if (_targets.isEmpty) return toast(context, 'En az bir hedef yurt seçin.', error: true);
                  setState(() => _busy = true);
                  final ok = await run(context, () => ref.read(communityRepoProvider).createSwap(fromDormId: me.dormitoryId!, roomType: _roomType, targets: _targets.toList(), reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(), urgent: _urgent, days: _days), success: 'İlanın yayında');
                  if (!context.mounted) return;
                  setState(() => _busy = false);
                  if (ok) Navigator.pop(context);
                },
          child: const Text('Yayınla'),
        ),
      ]),
    );
  }
}

/// Aktif becayiş ilanım kartı (+ çapraz eşleşmeler)
class MySwapCard extends ConsumerWidget {
  const MySwapCard({super.key, required this.listing, this.compact = false});
  final SwapListing listing;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dorms = ref.watch(dormMapProvider);
    final matches = ref.watch(_matchesProvider(listing.id)).value ?? [];
    return AuraCard(
      tint: Theme.of(context).colorScheme.primary,
      variant: listing.id.hashCode.abs(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Pill('Aktif ilanım', color: AppColors.community),
            const Spacer(),
            Text('Bitiş: ${fmtShortDate(listing.expiresAt)}', style: TextStyle(fontSize: 12, color: mutedTextColor(context))),
          ]),
          const SizedBox(height: 8),
          Text('${dormName(dorms, listing.fromDormId)}  →  ${_targets(dorms, listing)}', style: const TextStyle(fontWeight: FontWeight.w700)),
          if (matches.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(children: [const Icon(Icons.auto_awesome, color: AppColors.success, size: 18), const SizedBox(width: 6), Expanded(child: Text('Birebir becayiş eşleşmesi bulundu! (${matches.length})', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w800)))]),
          ],
          if (!compact)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                icon: const Icon(Icons.archive_outlined),
                label: const Text('Arşivle'),
                onPressed: () async {
                  if (!await confirm(context, 'İlan arşivlensin mi?')) return;
                  if (!context.mounted) return;
                  if (await run(context, () => ref.read(communityRepoProvider).archiveSwap(listing.id), success: 'İlan arşivlendi')) {
                    ref.invalidate(mySwapProvider);
                    ref.invalidate(swapListingsProvider);
                  }
                },
              ),
            ),
        ]),
      ),
    );
  }
}

final _matchesProvider = FutureProvider.autoDispose.family<List<SwapListing>, String>((ref, id) => ref.watch(communityRepoProvider).swapMatches(id));

class MySwapScreen extends ConsumerWidget {
  const MySwapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(mySwapProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Aktif Becayiş İlanım')),
      body: AsyncView<SwapListing?>(
        value: mine,
        onRetry: () => ref.invalidate(mySwapProvider),
        builder: (l) {
          if (l == null) {
            return EmptyState(message: 'Aktif becayiş ilanın yok.', icon: Icons.swap_horiz_rounded, action: FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(160, 44)), onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => const SwapFormScreen()));
              ref.invalidate(mySwapProvider);
            }, child: const Text('İlan Aç')));
          }
          final matches = ref.watch(_matchesProvider(l.id)).value ?? [];
          final owners = ref.watch(profilesByIdsProvider(idsKey(matches.map((m) => m.userId)))).value ?? {};
          return ListView(padding: const EdgeInsets.all(16), children: [
            MySwapCard(listing: l),
            if (matches.isNotEmpty) ...[
              const SectionTitle('Eşleşen ilanlar', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
              for (final m in matches) Padding(padding: const EdgeInsets.only(bottom: 10), child: SwapCard(l: m, owner: owners[m.userId], mineFromDorm: l.fromDormId)),
            ],
          ]);
        },
      ),
    );
  }
}

/// Gelen / giden becayiş talepleri
class SwapRequestsScreen extends ConsumerWidget {
  const SwapRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(title: const Text('Eşleşme Talepleri'), bottom: const TabBar(tabs: [Tab(text: 'Gelen'), Tab(text: 'Giden')])),
          body: AsyncView<List<SwapRequest>>(
            value: ref.watch(swapRequestsProvider),
            onRetry: () => ref.invalidate(swapRequestsProvider),
            builder: (all) {
              final me = ref.watch(meProvider).id;
              final incoming = all.where((r) => r.requesterId != me).toList();
              final outgoing = all.where((r) => r.requesterId == me).toList();
              return TabBarView(children: [_RequestList(items: incoming, incoming: true), _RequestList(items: outgoing, incoming: false)]);
            },
          ),
        ),
      );
}

class _RequestList extends ConsumerWidget {
  const _RequestList({required this.items, required this.incoming});
  final List<SwapRequest> items;
  final bool incoming;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) return const EmptyState(message: 'Talep yok.', icon: Icons.inbox_outlined);
    final repo = ref.read(communityRepoProvider);
    final listings = ref.watch(_listingsByIdsProvider(idsKey(items.map((r) => r.listingId)))).value ?? {};
    final people = ref.watch(profilesByIdsProvider(idsKey(items.map((r) => incoming ? r.requesterId : (listings[r.listingId]?.userId ?? ''))))).value ?? {};
    final dorms = ref.watch(dormMapProvider);
    void refresh() => ref.invalidate(swapRequestsProvider);

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final r = items[i];
        final l = listings[r.listingId];
        final person = people[incoming ? r.requesterId : (l?.userId ?? '')];
        return AuraCard(
          tint: Theme.of(context).colorScheme.primary,
          variant: i,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              PersonRow(profile: person),
              if (l != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${dormName(dorms, l.fromDormId)} → ${_targets(dorms, l)}', style: TextStyle(fontSize: 13, color: mutedTextColor(context)))),
              if (r.message != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('“${r.message}”', style: const TextStyle(fontStyle: FontStyle.italic))),
              const SizedBox(height: 8),
              Row(children: [
                Pill(switch (r.status) { 'pending' => 'Bekliyor', 'accepted' => 'Onaylandı', 'rejected' => 'Reddedildi', 'cancelled' => 'İptal', 'completed' => 'Tamamlandı', _ => r.status }, color: switch (r.status) { 'accepted' || 'completed' => AppColors.success, 'rejected' || 'cancelled' => AppColors.danger, _ => AppColors.apricot }),
                const Spacer(),
                Text(timeAgo(r.createdAt), style: TextStyle(fontSize: 11, color: mutedTextColor(context))),
              ]),
              const SizedBox(height: 4),
              Wrap(spacing: 8, children: [
                if (incoming && r.status == 'pending') ...[
                  FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(90, 38)), onPressed: () async {
                    String? cid;
                    if (await run(context, () async => cid = await repo.respondSwap(r.id, true), success: 'Onaylandı, sohbet açıldı')) {
                      refresh();
                      if (cid != null && context.mounted) openChat(context, cid!);
                    }
                  }, child: const Text('Onayla')),
                  OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(90, 38)), onPressed: () async {
                    if (await run(context, () => repo.respondSwap(r.id, false))) refresh();
                  }, child: const Text('Reddet')),
                ],
                if (!incoming && r.status == 'pending')
                  OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(90, 38)), onPressed: () async {
                    if (await run(context, () => repo.cancelSwapRequest(r.id))) refresh();
                  }, child: const Text('Talebi iptal et')),
                if (r.status == 'accepted') ...[
                  FilledButton.tonalIcon(style: FilledButton.styleFrom(minimumSize: const Size(90, 38)), onPressed: () => openChatByRef(context, ref, 'swap', r.listingId), icon: const Icon(Icons.chat_bubble_outline, size: 16), label: const Text('Sohbet')),
                  FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(90, 38)), onPressed: () async {
                    if (!await confirm(context, 'Eşleşme tamamlandı mı?', body: 'Her iki ilan da arşivlenecek.', ok: 'Tamamlandı')) return;
                    if (!context.mounted) return;
                    if (await run(context, () => repo.completeSwap(r.id), success: 'Becayiş tamamlandı 🎉')) {
                      refresh();
                      ref.invalidate(mySwapProvider);
                    }
                  }, child: const Text('Eşleşme Tamamlandı')),
                ],
              ]),
            ]),
          ),
        );
      },
    );
  }
}

final _listingsByIdsProvider = FutureProvider.autoDispose.family<Map<String, SwapListing>, String>(
    (ref, key) => ref.watch(communityRepoProvider).swapListingsByIds(key.isEmpty ? <String>[] : key.split(',')));
