import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../data/repos.dart';
import '../../models/models.dart';

const faultCategories = ['Isınma', 'Sıcak Su', 'Elektrik', 'İnternet / Wi-Fi', 'Mobilya', 'Temizlik'];
const complaintCategories = ['Yemekhane', 'Güvenlik', 'Ortak Alanlar', 'Yönetim', 'Diğer'];

final ticketEventsProvider = FutureProvider.autoDispose.family<List<TicketEvent>, (String, bool)>((ref, key) {
  final repo = ref.watch(coreRepoProvider);
  return key.$2 ? repo.staffTicketEvents(key.$1) : repo.myTicketEvents(key.$1);
});

/// 4.3 Talep formu
class TicketFormScreen extends ConsumerStatefulWidget {
  const TicketFormScreen({super.key, required this.kind});
  final String kind; // ariza | sikayet
  @override
  ConsumerState<TicketFormScreen> createState() => _TicketFormScreenState();
}

class _TicketFormScreenState extends ConsumerState<TicketFormScreen> {
  final _form = GlobalKey<FormState>();
  final _desc = TextEditingController();
  late final TextEditingController _room;
  String? _category;
  bool _anon = false;
  bool _busy = false;
  final List<PickedImage> _photos = [];

  bool get _isFault => widget.kind == 'ariza';

  @override
  void initState() {
    super.initState();
    _room = TextEditingController(text: ref.read(profileProvider).value?.roomNo ?? '');
  }

  @override
  void dispose() {
    _desc.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final left = 3 - _photos.length;
    if (left <= 0) return;
    try {
      final imgs = await pickImages(max: left);
      setState(() => _photos.addAll(imgs));
    } catch (e) {
      if (mounted) toast(context, 'Fotoğraf seçilemedi: ${errorMessage(e)}', error: true);
    }
  }

  Future<void> _submit(String? blockName) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final ok = await run(
      context,
      () => ref.read(coreRepoProvider).createTicket(
            me: ref.read(meProvider),
            kind: widget.kind,
            category: _category!,
            description: _desc.text.trim(),
            blockName: blockName,
            roomNo: _room.text.trim().isEmpty ? null : _room.text.trim(),
            anonymous: !_isFault && _anon,
            photos: _photos,
          ),
      success: _isFault ? 'Talebin iletildi' : 'Bildirimin memura iletildi',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ref.invalidate(myTicketsProvider);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(meProvider);
    final blocks = ref.watch(blocksProvider(me.dormitoryId!)).value ?? [];
    final blockName = blocks.where((b) => b.id == me.blockId).map((b) => b.name).firstOrNull;
    final cats = _isFault ? faultCategories : complaintCategories;

    return Scaffold(
      appBar: AppBar(title: Text(_isFault ? 'Arıza & Bakım Bildir' : 'Şikayet & Öneri')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          Align(alignment: Alignment.centerLeft, child: Pill(_isFault ? 'Talep Türü: Arıza / Bakım' : 'Talep Türü: Şikayet / Öneri')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [for (final c in cats) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) => setState(() => _category = v),
            validator: (v) => v == null ? 'Kategori seçin' : null,
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: InputDecorator(decoration: const InputDecoration(labelText: 'Blok'), child: Text(blockName ?? '—'))),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _room,
                decoration: InputDecoration(labelText: _isFault ? 'Oda no *' : 'Oda no'),
                validator: (v) => _isFault && (v ?? '').trim().isEmpty ? 'Arıza için oda no zorunlu' : null,
              ),
            ),
          ]),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'Açıklama', alignLabelWithHint: true),
            validator: (v) => (v ?? '').trim().length < 5 ? 'Lütfen sorunu birkaç cümleyle anlatın' : null,
          ),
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
                    Positioned(
                      top: 2,
                      right: 2,
                      child: InkWell(
                        onTap: () => setState(() => _photos.removeAt(i)),
                        child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                      ),
                    ),
                  ]),
                ),
              if (_photos.length < 3)
                InkWell(
                  onTap: _pick,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(border: Border.all(color: subtleBorderColor(context)), borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.add_a_photo_outlined),
                  ),
                ),
            ]),
          ),
          if (!_isFault)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kimliğimi memura gizle'),
              subtitle: const Text('Anonim gönderilen bildirimlerde adın ve oda bilgin görünmez.'),
              value: _anon,
              onChanged: (v) => setState(() => _anon = v),
            ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy ? null : () => _submit(blockName),
            icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.send),
            label: const Text('Gönder'),
          ),
        ]),
      ),
    );
  }
}

class MyTicketsScreen extends ConsumerWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Taleplerim')),
        body: AsyncView<List<Ticket>>(
          value: ref.watch(myTicketsProvider),
          onRetry: () => ref.invalidate(myTicketsProvider),
          builder: (list) => list.isEmpty
              ? const EmptyState(message: 'Henüz talep açmadın.', icon: Icons.assignment_outlined)
              : RefreshIndicator(
                  onRefresh: () async => ref.invalidate(myTicketsProvider),
                  child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
                    for (final t in list) TicketTile(t: t, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TicketDetailScreen(ticket: t, staffView: false)))),
                  ]),
                ),
        ),
      );
}

class TicketTile extends StatelessWidget {
  const TicketTile({super.key, required this.t, required this.onTap, this.showRequester = false});
  final Ticket t;
  final VoidCallback onTap;
  final bool showRequester;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    final tint = t.isFault ? Theme.of(context).colorScheme.primary : AppColors.apricot;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: AuraCard(
        tint: tint,
        variant: t.category.length,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(t.isFault ? Icons.build_circle_outlined : Icons.campaign_outlined, size: 20, color: tint),
              const SizedBox(width: 8),
              Expanded(child: Text(t.category, style: const TextStyle(fontWeight: FontWeight.w700))),
              Pill(t.status.label, color: statusColor(t.status.db)),
            ]),
            const SizedBox(height: 6),
            Text(t.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted)),
            const SizedBox(height: 6),
            Text(
              [
                t.kindLabel,
                if (t.blockName != null) t.blockName!,
                if (t.roomNo != null) 'Oda ${t.roomNo}',
                if (showRequester) t.isAnonymous ? 'Anonim' : (t.requesterName ?? ''),
                timeAgo(t.createdAt),
              ].where((s) => s.isNotEmpty).join(' • '),
              style: TextStyle(fontSize: 12, color: muted),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Talep detayı + durum zaman çizelgesi (öğrenci) / yanıt paneli (personel)
class TicketDetailScreen extends ConsumerStatefulWidget {
  const TicketDetailScreen({super.key, required this.ticket, required this.staffView});
  final Ticket ticket;
  final bool staffView;
  @override
  ConsumerState<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends ConsumerState<TicketDetailScreen> {
  final _reply = TextEditingController();
  late TicketStatus _status = widget.ticket.status;
  bool _busy = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    final ok = await run(context, () => ref.read(coreRepoProvider).respondTicket(widget.ticket.id, _status, _reply.text), success: 'Yanıt gönderildi, öğrenciye bildirim gitti');
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      _reply.clear();
      ref.invalidate(ticketEventsProvider((widget.ticket.id, true)));
      ref.invalidate(staffTicketsProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.ticket;
    final events = ref.watch(ticketEventsProvider((t.id, widget.staffView)));
    final current = events.value?.isNotEmpty == true ? events.value!.last.status : t.status;

    return Scaffold(
      appBar: AppBar(title: Text(t.category)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, runSpacing: 6, children: [
          Pill(t.kindLabel),
          Pill(current.label, color: statusColor(current.db)),
          if (t.isAnonymous) const Pill('Anonim', color: Colors.blueGrey, icon: Icons.visibility_off_outlined),
        ]),
        const SizedBox(height: 12),
        Text(t.description, style: const TextStyle(fontSize: 16, height: 1.4)),
        const SizedBox(height: 8),
        Text([
          if (t.blockName != null) t.blockName!,
          if (t.roomNo != null) 'Oda ${t.roomNo}',
          if (widget.staffView && !t.isAnonymous && t.requesterName != null) t.requesterName!,
          fmtDateTime(t.createdAt),
        ].join(' • '), style: TextStyle(color: mutedTextColor(context))),
        if (t.photoUrls.isNotEmpty) ...[
          const SizedBox(height: 12),
          SizedBox(height: 120, child: ListView(scrollDirection: Axis.horizontal, children: [for (final p in t.photoUrls) _SignedPhoto(path: p)])),
        ],
        const SectionTitle('Durum Zaman Çizelgesi', padding: EdgeInsets.fromLTRB(0, 24, 0, 8)),
        _StatusStepper(current: current),
        const SizedBox(height: 12),
        AsyncView<List<TicketEvent>>(
          value: events,
          onRetry: () => ref.invalidate(ticketEventsProvider((t.id, widget.staffView))),
          builder: (list) => Column(children: [
            for (final e in list.reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AuraCard(
                  tint: Theme.of(context).colorScheme.primary,
                  variant: e.id.hashCode.abs(),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: ListTile(
                      leading: Icon(e.isStaff ? Icons.support_agent : Icons.person_outline, color: e.isStaff ? Theme.of(context).colorScheme.primary : mutedTextColor(context)),
                      title: Text(e.message ?? e.status.label),
                      subtitle: Text('${e.isStaff ? 'Yurt Memuru' : 'Öğrenci'} • ${e.status.label} • ${fmtDateTime(e.createdAt)}'),
                    ),
                  ),
                ),
              ),
          ]),
        ),
        if (widget.staffView) ...[
          const SectionTitle('Yanıtla / Durumu Güncelle', padding: EdgeInsets.fromLTRB(0, 24, 0, 8)),
          DropdownButtonFormField<TicketStatus>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Durum'),
            items: [for (final s in TicketStatus.values) DropdownMenuItem(value: s, child: Text(s.label))],
            onChanged: (v) => setState(() => _status = v ?? _status),
          ),
          const SizedBox(height: 12),
          TextField(controller: _reply, maxLines: 3, decoration: const InputDecoration(labelText: 'Öğrenciye resmi yanıt (isteğe bağlı)', alignLabelWithHint: true)),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: _busy ? null : _send, icon: const Icon(Icons.send), label: const Text('Durumu Güncelle ve Gönder')),
        ] else if (current != TicketStatus.cozuldu) ...[
          const SectionTitle('Ek Bilgi / Not Ekle', padding: EdgeInsets.fromLTRB(0, 24, 0, 8)),
          TextField(controller: _reply, maxLines: 2, decoration: const InputDecoration(labelText: 'Memura iletilecek ek not', alignLabelWithHint: true)),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    if (_reply.text.trim().isEmpty) return;
                    setState(() => _busy = true);
                    final ok = await run(
                      context,
                      () => ref.read(coreRepoProvider).addStudentTicketNote(t.id, current, _reply.text),
                      success: 'Ek notun kayda eklendi',
                    );
                    if (!context.mounted) return;
                    setState(() => _busy = false);
                    if (ok) {
                      _reply.clear();
                      ref.invalidate(ticketEventsProvider((t.id, false)));
                    }
                  },
            icon: const Icon(Icons.add_comment_outlined),
            label: const Text('Kayda Not Ekle'),
          ),
        ],
      ]),
    );
  }
}

class _StatusStepper extends StatelessWidget {
  const _StatusStepper({required this.current});
  final TicketStatus current;

  @override
  Widget build(BuildContext context) {
    final idx = TicketStatus.values.indexOf(current);
    return Row(children: [
      for (var i = 0; i < TicketStatus.values.length; i++) ...[
        Expanded(
          child: Column(children: [
            CircleAvatar(
              radius: 14,
              backgroundColor: i <= idx ? AppColors.primary : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.12),
              child: i <= idx ? const Icon(Icons.check, size: 16, color: Colors.white) : Text('${i + 1}', style: TextStyle(fontSize: 12, color: mutedTextColor(context))),
            ),
            const SizedBox(height: 4),
            Text(TicketStatus.values[i].label, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: i == idx ? FontWeight.w800 : FontWeight.w400)),
          ]),
        ),
      ],
    ]);
  }
}

class _SignedPhoto extends ConsumerWidget {
  const _SignedPhoto({required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: FutureBuilder<String>(
          future: ref.read(coreRepoProvider).signedPhotoUrl(path),
          builder: (_, snap) => ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 120,
              height: 120,
              child: snap.hasData
                  ? InkWell(
                      onTap: () => showDialog(context: context, builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(snap.data!)))),
                      child: Image.network(snap.data!, cacheWidth: 360, fit: BoxFit.cover, errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined)),
                    )
                  : ColoredBox(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08), child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
            ),
          ),
        ),
      );
}
