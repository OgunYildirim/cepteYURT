import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../data/repos.dart';
import '../../models/models.dart';
import 'shared.dart';

class Extra {
  const Extra(this.key, this.label, {this.options, this.number = false});
  final String key, label;
  final List<String>? options;
  final bool number;
}

/// Her ilan türünün form alanları ve metinleri
class PostConfig {
  const PostConfig({
    required this.title,
    required this.icon,
    required this.color,
    required this.titleLabel,
    required this.joinLabel,
    this.categoryLabel = 'Kategori',
    this.categories = const [],
    this.hasPrice = false,
    this.freeLabel = 'Ücretsiz',
    this.capacityLabel,
    this.startLabel,
    this.extras = const [],
    this.photos = false,
    this.approval = false,
    this.hint = '',
  });

  final String title, titleLabel, joinLabel, categoryLabel, freeLabel, hint;
  final IconData icon;
  final Color color;
  final List<String> categories;
  final bool hasPrice, photos, approval;
  final String? capacityLabel, startLabel;
  final List<Extra> extras;
}

const postConfigs = <PostKind, PostConfig>{
  PostKind.secondHand: PostConfig(
    title: 'İkinci El & Eşya Devri', icon: Icons.sell_outlined, color: Color(0xFFDB2777),
    titleLabel: 'Ürün adı', joinLabel: 'İletişime Geç', approval: true, photos: true, hasPrice: true, freeLabel: 'Ücretsiz devir',
    categories: ['Mini Buzdolabı', 'Kettle / Elektronik', 'Masa Lambası', 'Ders Kitabı', 'Mobilya', 'Diğer'],
    hint: 'Mezun olan veya ayrılan öğrenciler eşyalarını satabilir ya da ücretsiz devredebilir.',
  ),
  PostKind.ride: PostConfig(
    title: 'Yol Arkadaşı', icon: Icons.local_taxi_outlined, color: Color(0xFFCA8A04),
    titleLabel: 'Nereye? (örn. MAŞTİ Otogar)', joinLabel: 'Katıl', categoryLabel: 'Güzergah tipi',
    categories: ['Otogar (MAŞTİ)', 'Havalimanı', 'Kampüs', 'Diğer'],
    capacityLabel: 'Aranan yol arkadaşı sayısı', startLabel: 'Kalkış zamanı',
    extras: [Extra('fare', 'Tahmini taksi ücreti (₺)', number: true)],
    hint: 'Tarih ve saat bazlı taksi paylaşımı. Katılanlar ilan sohbetine eklenir.',
  ),
  PostKind.groupOrder: PostConfig(
    title: 'Ortak Sipariş', icon: Icons.shopping_bag_outlined, color: Color(0xFFEA580C),
    titleLabel: 'Nereden sipariş? (restoran / market)', joinLabel: 'Siparişe Katıl', categories: ['Yemek', 'Market', 'Diğer'],
    capacityLabel: 'Aranan kişi sayısı', startLabel: 'Sipariş saati',
    extras: [Extra('min_cart', 'Minimum sepet tutarı (₺)', number: true)],
    hint: 'Aynı yurttaki öğrencilerle minimum sepet tutarını tamamla, teslimat ücretini böl.',
  ),
  PostKind.borrow: PostConfig(
    title: 'Ödünç & Acil İhtiyaç', icon: Icons.handshake_outlined, color: Color(0xFF0D9488),
    titleLabel: 'İhtiyaç duyulan eşya', joinLabel: 'Bende Var', approval: true, categoryLabel: 'Eşya türü',
    categories: ['Ütü', 'Şarj aleti / kablo', 'Hesap makinesi', 'Priz çoklayıcı', 'Diğer'],
    extras: [Extra('return_time', 'Tahmini iade süresi (örn. 2 saat / bu akşam)'), Extra('urgency', 'Aciliyet notu')],
    hint: 'İlanlar 24 saat sonra otomatik olarak yayından kalkar.',
  ),
  PostKind.cargo: PostConfig(
    title: 'Kargo Yardımlaşma', icon: Icons.inventory_2_outlined, color: Color(0xFF4F46E5),
    titleLabel: 'Başlık (örn. Yarın gelecek kargo)', joinLabel: 'Ben Alabilirim', approval: true, categoryLabel: 'Kargo firması',
    categories: ['Aras Kargo', 'Yurtiçi Kargo', 'MNG Kargo', 'PTT Kargo', 'Trendyol Express', 'Diğer'],
    extras: [
      Extra('window', 'Tahmini teslim saat aralığı (örn. 14:00–17:00)'),
      Extra('size', 'Paket boyutu', options: ['Küçük', 'Orta', 'Ağır']),
      Extra('point', 'Blok / teslim noktası'),
    ],
    hint: 'Teslimat kodu yalnızca onayladığın kişiyle özel sohbette paylaşılır; ilanda görünmez.',
  ),
  PostKind.game: PostConfig(
    title: 'Oyun & Spor', icon: Icons.sports_soccer_outlined, color: Color(0xFF16A34A),
    titleLabel: 'Etkinlik başlığı (örn. Halı saha, kaleci aranıyor)', joinLabel: 'Katıl', categoryLabel: 'Etkinlik türü',
    categories: ['Halı Saha', 'Okey / Kutu Oyunu', 'Masa Tenisi', 'FIFA / Konsol'],
    capacityLabel: 'Eksik kişi sayısı', startLabel: 'Başlangıç saati',
    extras: [Extra('location', 'Konum')],
    hint: 'Kontenjan dolunca veya saat geçince oda otomatik listeden kalkar.',
  ),
  PostKind.skill: PostConfig(
    title: 'Yurt İçi Yetenek & Destek', icon: Icons.volunteer_activism_outlined, color: Color(0xFF9333EA),
    titleLabel: 'Başlık', joinLabel: 'İletişime Geç', approval: true, hasPrice: true, freeLabel: 'Ücretsiz',
    categories: ['Kişisel Bakım', 'Teknoloji', 'Akademik', 'Diğer'],
    extras: [Extra('type', 'İlan tipi', options: ['Yardım edebilirim', 'Yardım arıyorum'])],
    hint: 'Her ilanda Ücretsiz veya Cep Harçlığı / Sembolik Ücret etiketi belirtilir.',
  ),
};

/// Genel ilan listesi (ikinci el, yol arkadaşı, ortak sipariş, ödünç, kargo, oyun, yetenek)
class PostsScreen extends ConsumerStatefulWidget {
  const PostsScreen({super.key, required this.kind, this.embedded = false});
  final PostKind kind;
  final bool embedded;
  @override
  ConsumerState<PostsScreen> createState() => _PostsScreenState();
}

class _PostsScreenState extends ConsumerState<PostsScreen> {
  String _cat = 'Tümü';
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final cfg = postConfigs[widget.kind]!;
    final posts = ref.watch(postsProvider(widget.kind));
    final cats = ['Tümü', ...cfg.categories];
    final q = _query.trim().toLowerCase();

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: Text(cfg.title)),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: widget.embedded ? 56 : 0),
        child: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => PostFormScreen(kind: widget.kind)));
            ref.invalidate(postsProvider(widget.kind));
          },
          icon: const Icon(Icons.add),
          label: const Text('İlan Ver'),
        ),
      ),
      body: AsyncView<List<Post>>(
        value: posts,
        onRetry: () => ref.invalidate(postsProvider(widget.kind)),
        builder: (all) {
          final list = all
              .where((p) => _cat == 'Tümü' || p.category == _cat)
              .where((p) => q.isEmpty || p.title.toLowerCase().contains(q) || (p.description ?? '').toLowerCase().contains(q))
              .toList();
          final owners = ref.watch(profilesByIdsProvider(idsKey(list.map((p) => p.userId)))).value ?? {};
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(postsProvider(widget.kind)),
            child: ListView(padding: const EdgeInsets.only(bottom: 96), children: [
              if (cfg.hint.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Text(cfg.hint, style: TextStyle(color: mutedTextColor(context), fontSize: 12))),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: '${cfg.title} içinde ara…',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: _query.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _query = '')),
                  ),
                ),
              ),
              if (cfg.categories.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: ChipBar<String>(options: cats, selected: _cat, onSelected: (v) => setState(() => _cat = v), label: (s) => s)),
              if (list.isEmpty) const Padding(padding: EdgeInsets.all(40), child: EmptyState(message: 'Henüz ilan yok. İlk ilanı sen ver!', icon: Icons.inbox_outlined)),
              for (final p in list)
                Padding(padding: const EdgeInsets.fromLTRB(16, 10, 16, 0), child: PostCard(p: p, owner: owners[p.userId])),
            ]),
          );
        },
      ),
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({super.key, required this.p, this.owner, this.showOwner = true});
  final Post p;
  final PublicProfile? owner;
  final bool showOwner;

  @override
  Widget build(BuildContext context) {
    final cfg = postConfigs[p.kind]!;
    return AuraCard(
      tint: Theme.of(context).colorScheme.primary,
      variant: p.id.hashCode.abs(),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailScreen(p: p, owner: owner))),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (p.photoUrls.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(p.photoUrls.first, width: 72, height: 72, cacheWidth: 240, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox(width: 72, height: 72, child: Icon(Icons.image_not_supported_outlined)))),
            ),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 4, children: [
                if (p.category != null) Pill(p.category!, color: cfg.color),
                if (p.isFree) const Pill('Ücretsiz', color: AppColors.success) else if (p.price != null) Pill(fmtPrice(p.price!), color: AppColors.apricot),
                if (p.capacity != null) Pill('${p.joinedCount}/${p.capacity} kişi', color: Colors.blueGrey, icon: Icons.group_outlined),
                if (p.startsAt != null) Pill(fmtDateTime(p.startsAt!), color: Colors.blue, icon: Icons.schedule),
                if (p.blockName != null) Pill(p.blockName!, color: Colors.grey),
              ]),
              if (showOwner) ...[const SizedBox(height: 8), PersonRow(profile: owner, dense: true)],
            ]),
          ),
        ]),
      ),
    );
  }
}

final _responsesProvider = FutureProvider.autoDispose.family<List<PostResponse>, String>((ref, id) => ref.watch(communityRepoProvider).postResponses(id));
final _myResponseProvider = FutureProvider.autoDispose.family<PostResponse?, String>((ref, id) => ref.watch(communityRepoProvider).myResponse(id));

class PostDetailScreen extends ConsumerWidget {
  const PostDetailScreen({super.key, required this.p, this.owner});
  final Post p;
  final PublicProfile? owner;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cfg = postConfigs[p.kind]!;
    final me = ref.watch(meProvider);
    final isOwner = p.userId == me.id;
    final repo = ref.read(communityRepoProvider);
    final mine = isOwner ? null : ref.watch(_myResponseProvider(p.id));

    return Scaffold(
      appBar: AppBar(title: Text(cfg.title), actions: [if (!isOwner) IconButton(icon: const Icon(Icons.flag_outlined), onPressed: () => reportDialog(context, ref, 'community_post', p.id))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (p.photoUrls.isNotEmpty)
          SizedBox(
            height: 200,
            child: ListView(scrollDirection: Axis.horizontal, children: [for (final u in p.photoUrls) Padding(padding: const EdgeInsets.only(right: 8), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: Image.network(u, height: 200, cacheWidth: 900, fit: BoxFit.cover)))]),
          ),
        const SizedBox(height: 12),
        Text(p.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 4, children: [
          if (p.category != null) Pill(p.category!, color: cfg.color),
          if (p.isFree) const Pill('Ücretsiz', color: AppColors.success) else if (p.price != null) Pill(fmtPrice(p.price!), color: AppColors.apricot),
          if (p.capacity != null) Pill('${p.joinedCount}/${p.capacity} kişi', color: Colors.blueGrey),
          if (p.startsAt != null) Pill(fmtDateTime(p.startsAt!), color: Colors.blue, icon: Icons.schedule),
          if (p.blockName != null) Pill(p.blockName!, color: Colors.grey),
          if (p.expiresAt != null) Pill('Bitiş: ${fmtDateTime(p.expiresAt!)}', color: Colors.grey),
        ]),
        if (p.description != null && p.description!.isNotEmpty) ...[const SizedBox(height: 12), Text(p.description!, style: const TextStyle(fontSize: 15, height: 1.4))],
        const SizedBox(height: 12),
        for (final e in cfg.extras)
          if ((p.payload[e.key] ?? '').toString().isNotEmpty)
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('${e.label}: ${p.payload[e.key]}', style: TextStyle(color: Theme.of(context).colorScheme.onSurface))),
        if (p.kind == PostKind.cargo)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: AuraCard(
              tint: Theme.of(context).colorScheme.primary,
              variant: 1,
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ListTile(
                leading: const Icon(Icons.lock_outline, color: AppColors.primary),
                title: Text(
                  isOwner
                      ? ((p.payload['delivery_code'] ?? '').toString().isNotEmpty
                          ? 'Teslimat kodun kayıtlı (${p.payload['delivery_code']}) — yalnızca onayladığın kişiye özel sohbette gönderilir.'
                          : 'Teslimat kodu girilmedi — onay sonrası özel sohbetten paylaşabilirsin.')
                      : 'Güvenlik: Kargo teslimat kodu ilan ekranında herkese açık görünmez; yalnızca ilan sahibi talebini onayladığında özel sohbetten paylaşılır.',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            ),
          ),
        const Divider(height: 28),
        PersonRow(profile: owner),
        const SizedBox(height: 16),
        if (isOwner) _OwnerPanel(p: p) else if (mine != null) _JoinPanel(p: p, cfg: cfg, response: mine.value, repo: repo),
      ]),
    );
  }
}

class _JoinPanel extends ConsumerWidget {
  const _JoinPanel({required this.p, required this.cfg, required this.response, required this.repo});
  final Post p;
  final PostConfig cfg;
  final PostResponse? response;
  final CommunityRepo repo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (response != null) {
      return Column(children: [
        AuraCard(tint: Theme.of(context).colorScheme.primary, variant: 2, child: Padding(padding: const EdgeInsets.only(top: 10), child: ListTile(leading: Icon(response!.status == 'accepted' ? Icons.check_circle : Icons.hourglass_top, color: response!.status == 'accepted' ? AppColors.success : AppColors.apricot), title: Text(switch (response!.status) { 'accepted' => cfg.approval ? 'Talebin onaylandı' : 'Katıldın', 'rejected' => 'Talebin reddedildi', _ => 'Talebin gönderildi, onay bekleniyor' })))),
        if (response!.status == 'accepted') ...[
          const SizedBox(height: 8),
          FilledButton.icon(onPressed: () => openChatByRef(context, ref, 'post', p.id), icon: const Icon(Icons.chat_bubble_outline), label: const Text('Sohbeti Aç')),
        ],
      ]);
    }
    if (!p.isOpen) return const Text('Bu ilan artık aktif değil.', textAlign: TextAlign.center);
    final full = p.remainingSlots == 0;
    return FilledButton.icon(
      onPressed: full
          ? null
          : () async {
              final c = TextEditingController();
              String? msg = '';
              if (cfg.approval) {
                msg = await showDialog<String>(
                  context: context,
                  builder: (d) => AlertDialog(
                    title: Text(cfg.joinLabel),
                    content: TextField(controller: c, maxLines: 3, decoration: const InputDecoration(hintText: 'İlan sahibine kısa bir not (isteğe bağlı)')),
                    actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('Vazgeç')), FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(80, 40)), onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Gönder'))],
                  ),
                );
              }
              c.dispose();
              if (msg == null || !context.mounted) return;
              String? result;
              final ok = await run(context, () async => result = await repo.joinPost(p.id, msg!.isEmpty ? null : msg));
              if (ok && context.mounted) {
                toast(context, result == 'joined' ? 'Katıldın! İlan sohbetine eklendin.' : 'Talebin ilan sahibine iletildi.');
                ref.invalidate(_myResponseProvider(p.id));
                ref.invalidate(postsProvider(p.kind));
              }
            },
      icon: Icon(cfg.approval ? Icons.send : Icons.group_add_outlined),
      label: Text(full ? 'Kontenjan dolu' : cfg.joinLabel),
    );
  }
}

class _OwnerPanel extends ConsumerWidget {
  const _OwnerPanel({required this.p});
  final Post p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final responses = ref.watch(_responsesProvider(p.id));
    final repo = ref.read(communityRepoProvider);
    final people = ref.watch(profilesByIdsProvider(idsKey(responses.value?.map((r) => r.userId) ?? []))).value ?? {};
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionTitle('Gelen talepler / katılımcılar', padding: EdgeInsets.only(bottom: 8)),
      AsyncView<List<PostResponse>>(
        value: responses,
        onRetry: () => ref.invalidate(_responsesProvider(p.id)),
        builder: (list) => list.isEmpty
            ? Padding(padding: const EdgeInsets.all(12), child: Text('Henüz talep yok.', style: TextStyle(color: mutedTextColor(context))))
            : Column(children: [
                for (final r in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: AuraCard(
                      tint: Theme.of(context).colorScheme.primary,
                      variant: r.userId.hashCode.abs(),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 18, 12, 12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        PersonRow(profile: people[r.userId]),
                        if (r.message != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text('“${r.message}”', style: const TextStyle(fontStyle: FontStyle.italic))),
                        const SizedBox(height: 6),
                        if (r.status == 'pending')
                          Row(children: [
                            FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(90, 38)), onPressed: () async {
                              String? cid;
                              final code = p.kind == PostKind.cargo ? p.payload['delivery_code']?.toString() : null;
                              if (await run(context, () async => cid = await repo.respondPost(p.id, r.userId, true, cargoDeliveryCode: code), success: code != null && code.isNotEmpty ? 'Onaylandı ve teslimat kodu özel sohbetten paylaşıldı' : 'Onaylandı')) {
                                ref.invalidate(_responsesProvider(p.id));
                                ref.invalidate(postsProvider(p.kind));
                                if (cid != null && context.mounted) openChat(context, cid!);
                              }
                            }, child: const Text('Onayla')),
                            const SizedBox(width: 8),
                            OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(90, 38)), onPressed: () async {
                              if (await run(context, () => repo.respondPost(p.id, r.userId, false))) ref.invalidate(_responsesProvider(p.id));
                            }, child: const Text('Reddet')),
                          ])
                        else
                          Pill(r.status == 'accepted' ? 'Onaylandı' : 'Reddedildi', color: r.status == 'accepted' ? AppColors.success : AppColors.danger),
                      ]),
                    ),
                    ),
                  ),
              ]),
      ),
      if (responses.value?.any((r) => r.status == 'accepted') == true)
        OutlinedButton.icon(onPressed: () => openChatByRef(context, ref, 'post', p.id), icon: const Icon(Icons.chat_bubble_outline), label: const Text('Sohbeti Aç')),
      const SizedBox(height: 16),
      Row(children: [
        if (p.status == 'open')
          Expanded(child: OutlinedButton.icon(onPressed: () async {
            if (await run(context, () => repo.closePost(p.id), success: 'İlan kapatıldı')) {
              ref.invalidate(postsProvider(p.kind));
              ref.invalidate(myPostsProvider);
              if (context.mounted) Navigator.pop(context);
            }
          }, icon: const Icon(Icons.check), label: const Text('Kapat'))),
        const SizedBox(width: 8),
        Expanded(child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () async {
            if (!await confirm(context, 'İlan silinsin mi?', ok: 'Sil')) return;
            if (!context.mounted) return;
            if (await run(context, () => repo.deletePost(p.id), success: 'İlan silindi')) {
              ref.invalidate(postsProvider(p.kind));
              ref.invalidate(myPostsProvider);
              if (context.mounted) Navigator.pop(context);
            }
          },
          icon: const Icon(Icons.delete_outline),
          label: const Text('Sil'),
        )),
      ]),
    ]);
  }
}

class PostFormScreen extends ConsumerStatefulWidget {
  const PostFormScreen({super.key, required this.kind});
  final PostKind kind;
  @override
  ConsumerState<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends ConsumerState<PostFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _capacity = TextEditingController(text: '1');
  final _cargoCode = TextEditingController();
  final Map<String, TextEditingController> _extra = {};
  final Map<String, String?> _extraOpt = {};
  String? _category;
  bool _free = false;
  DateTime? _start;
  final List<PickedImage> _photos = [];
  bool _busy = false;

  PostConfig get cfg => postConfigs[widget.kind]!;

  @override
  void initState() {
    super.initState();
    for (final e in cfg.extras) {
      if (e.options == null) _extra[e.key] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _capacity.dispose();
    _cargoCode.dispose();
    for (final c in _extra.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickStart() async {
    final now = DateTime.now();
    final d = await showDatePicker(context: context, initialDate: _start ?? now, firstDate: now.subtract(const Duration(hours: 1)), lastDate: now.add(const Duration(days: 60)), locale: const Locale('tr', 'TR'));
    if (d == null || !mounted) return;
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_start ?? now));
    if (t == null) return;
    setState(() => _start = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (cfg.startLabel != null && _start == null) return toast(context, '${cfg.startLabel} seçin.', error: true);
    final me = ref.read(meProvider);
    final blocks = ref.read(blocksProvider(me.dormitoryId!)).value ?? [];
    final blockName = blocks.where((b) => b.id == me.blockId).map((b) => b.name).firstOrNull;
    final payload = <String, dynamic>{};
    for (final e in cfg.extras) {
      final v = e.options != null ? _extraOpt[e.key] : _extra[e.key]!.text.trim();
      if (v != null && v.isNotEmpty) payload[e.key] = e.number ? (num.tryParse(v.replaceAll(',', '.')) ?? v) : v;
    }
    if (widget.kind == PostKind.cargo && _cargoCode.text.trim().isNotEmpty) {
      payload['delivery_code'] = _cargoCode.text.trim();
    }
    setState(() => _busy = true);
    final ok = await run(
      context,
      () => ref.read(communityRepoProvider).createPost(
            kind: widget.kind,
            dormId: me.dormitoryId!,
            blockName: blockName,
            title: _title.text.trim(),
            description: _desc.text.trim().isEmpty ? null : _desc.text.trim(),
            category: _category,
            price: cfg.hasPrice && !_free ? double.tryParse(_price.text.replaceAll(',', '.')) : null,
            isFree: cfg.hasPrice && _free,
            capacity: cfg.capacityLabel == null ? null : int.tryParse(_capacity.text),
            startsAt: _start,
            payload: payload,
            photos: _photos,
          ),
      success: 'İlanın yayında',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text('${cfg.title} — İlan Ver')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            TextFormField(controller: _title, decoration: InputDecoration(labelText: cfg.titleLabel), validator: (v) => (v ?? '').trim().length < 3 ? 'En az 3 karakter' : null),
            if (cfg.categories.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: InputDecoration(labelText: cfg.categoryLabel),
                items: [for (final c in cfg.categories) DropdownMenuItem(value: c, child: Text(c))],
                onChanged: (v) => setState(() => _category = v),
                validator: (v) => v == null ? 'Seçim yapın' : null,
              ),
            ],
            if (cfg.capacityLabel != null) ...[
              const SizedBox(height: 12),
              TextFormField(controller: _capacity, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: cfg.capacityLabel), validator: (v) => (int.tryParse(v ?? '') ?? 0) < 1 ? 'En az 1' : null),
            ],
            if (cfg.startLabel != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(onPressed: _pickStart, icon: const Icon(Icons.schedule), label: Text(_start == null ? cfg.startLabel! : '${cfg.startLabel}: ${fmtDateTime(_start!)}'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52))),
            ],
            for (final e in cfg.extras) ...[
              const SizedBox(height: 12),
              if (e.options != null)
                DropdownButtonFormField<String>(
                  initialValue: _extraOpt[e.key],
                  decoration: InputDecoration(labelText: e.label),
                  items: [for (final o in e.options!) DropdownMenuItem(value: o, child: Text(o))],
                  onChanged: (v) => setState(() => _extraOpt[e.key] = v),
                )
              else
                TextFormField(controller: _extra[e.key], keyboardType: e.number ? TextInputType.number : TextInputType.text, decoration: InputDecoration(labelText: e.label)),
            ],
            if (cfg.hasPrice) ...[
              SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(cfg.freeLabel), value: _free, onChanged: (v) => setState(() => _free = v)),
              if (!_free) TextFormField(controller: _price, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: widget.kind == PostKind.skill ? 'Cep harçlığı / sembolik ücret (₺)' : 'Fiyat (₺)'), validator: (v) => !_free && double.tryParse((v ?? '').replaceAll(',', '.')) == null ? 'Geçerli bir tutar girin' : null),
            ],
            if (widget.kind == PostKind.cargo) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _cargoCode,
                decoration: const InputDecoration(
                  labelText: 'Teslimat Kodu (İsteğe bağlı — ilanda gizlenir)',
                  helperText: 'Yalnızca onayladığın gönüllüye özel sohbetten otomatik gönderilir.',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(controller: _desc, maxLines: 4, decoration: const InputDecoration(labelText: 'Açıklama', alignLabelWithHint: true)),
            if (cfg.photos) ...[
              const SizedBox(height: 12),
              Text('Fotoğraf (en fazla 3)', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              SizedBox(
                height: 90,
                child: ListView(scrollDirection: Axis.horizontal, children: [
                  for (var i = 0; i < _photos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(children: [
                        ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(_photos[i].bytes, width: 90, height: 90, fit: BoxFit.cover)),
                        Positioned(top: 2, right: 2, child: InkWell(onTap: () => setState(() => _photos.removeAt(i)), child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)))),
                      ]),
                    ),
                  if (_photos.length < 3)
                    InkWell(
                      onTap: () async {
                        final imgs = await pickImages(max: 3 - _photos.length);
                        setState(() => _photos.addAll(imgs));
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(width: 90, height: 90, decoration: BoxDecoration(border: Border.all(color: subtleBorderColor(context)), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.add_a_photo_outlined)),
                    ),
                ]),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(onPressed: _busy ? null : _submit, child: const Text('Yayınla')),
          ]),
        ),
      );
}

/// Profil → ilanlarım
class MyPostsScreen extends ConsumerWidget {
  const MyPostsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('İlanlarım')),
        body: AsyncView<List<Post>>(
          value: ref.watch(myPostsProvider),
          onRetry: () => ref.invalidate(myPostsProvider),
          builder: (list) => list.isEmpty
              ? const EmptyState(message: 'Henüz ilan vermedin.', icon: Icons.sell_outlined)
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final p in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Stack(children: [
                        PostCard(p: p, showOwner: false),
                        Positioned(right: 10, top: 8, child: Pill(p.isOpen ? 'Açık' : 'Kapalı', color: p.isOpen ? AppColors.success : Colors.grey)),
                      ]),
                    ),
                ]),
        ),
      );
}
