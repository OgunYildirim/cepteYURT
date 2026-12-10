import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../data/repos.dart';
import '../../models/models.dart';
import '../modules/announcements_screen.dart';

const announcementCategories = ['Genel', 'Kesinti', 'Kayıt / İzin', 'Yemekhane', 'Güvenlik', 'Etkinlik'];

/// 2. Duyuru & Tesis Yönetimi
class StaffAnnouncementsTab extends ConsumerStatefulWidget {
  const StaffAnnouncementsTab({super.key, required this.dormId});
  final String dormId;
  @override
  ConsumerState<StaffAnnouncementsTab> createState() => _StaffAnnouncementsTabState();
}

class _StaffAnnouncementsTabState extends ConsumerState<StaffAnnouncementsTab> {
  bool _laundry = false;

  @override
  Widget build(BuildContext context) => Scaffold(
        floatingActionButton: _laundry
            ? null
            : FloatingActionButton.extended(
                onPressed: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementFormScreen(dormId: widget.dormId)));
                  ref.invalidate(announcementsProvider(widget.dormId));
                },
                icon: const Icon(Icons.add),
                label: const Text('Yeni Duyuru'),
              ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SegmentedButton<bool>(
              segments: const [ButtonSegment(value: false, label: Text('Duyurular'), icon: Icon(Icons.campaign_outlined)), ButtonSegment(value: true, label: Text('Çamaşır Makineleri'), icon: Icon(Icons.local_laundry_service_outlined))],
              selected: {_laundry},
              onSelectionChanged: (s) => setState(() => _laundry = s.first),
            ),
          ),
          Expanded(child: _laundry ? _LaundryAdmin(dormId: widget.dormId) : _AnnouncementList(dormId: widget.dormId)),
        ]),
      );
}

class _AnnouncementList extends ConsumerWidget {
  const _AnnouncementList({required this.dormId});
  final String dormId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView<List<Announcement>>(
        value: ref.watch(announcementsProvider(dormId)),
        onRetry: () => ref.invalidate(announcementsProvider(dormId)),
        builder: (list) => list.isEmpty
            ? const EmptyState(message: 'Henüz duyuru yayınlanmadı.', icon: Icons.campaign_outlined)
            : ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 96), children: [
                for (final a in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AnnouncementCard(
                      a: a,
                      trailing: PopupMenuButton<String>(
                        onSelected: (v) async {
                          if (v == 'edit') {
                            await Navigator.push(context, MaterialPageRoute(builder: (_) => AnnouncementFormScreen(dormId: dormId, existing: a)));
                            ref.invalidate(announcementsProvider(dormId));
                          } else if (v == 'delete' && await confirm(context, 'Duyuru kaldırılsın mı?', ok: 'Kaldır')) {
                            if (!context.mounted) return;
                            if (await run(context, () => ref.read(coreRepoProvider).deleteAnnouncement(a.id), success: 'Duyuru kaldırıldı')) ref.invalidate(announcementsProvider(dormId));
                          }
                        },
                        itemBuilder: (_) => const [PopupMenuItem(value: 'edit', child: Text('Düzenle')), PopupMenuItem(value: 'delete', child: Text('Kaldır'))],
                      ),
                    ),
                  ),
              ]),
      );
}

class AnnouncementFormScreen extends ConsumerStatefulWidget {
  const AnnouncementFormScreen({super.key, required this.dormId, this.existing});
  final String dormId;
  final Announcement? existing;
  @override
  ConsumerState<AnnouncementFormScreen> createState() => _AnnouncementFormScreenState();
}

class _AnnouncementFormScreenState extends ConsumerState<AnnouncementFormScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _title = TextEditingController(text: widget.existing?.title);
  late final TextEditingController _body = TextEditingController(text: widget.existing?.body);
  late String _category = widget.existing?.category ?? 'Genel';
  late bool _urgent = widget.existing?.isUrgent ?? false;
  late bool _featured = widget.existing?.isFeatured ?? false;
  late final Set<String> _blocks = {...?widget.existing?.targetBlockIds};
  PickedImage? _image;
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blocks = ref.watch(blocksProvider(widget.dormId)).value ?? [];
    final isNew = widget.existing == null;
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'Yeni Duyuru' : 'Duyuruyu Düzenle')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _title, decoration: const InputDecoration(labelText: 'Başlık'), validator: (v) => (v ?? '').trim().length < 3 ? 'Başlık girin' : null),
          const SizedBox(height: 12),
          TextFormField(controller: _body, maxLines: 6, decoration: const InputDecoration(labelText: 'İçerik', alignLabelWithHint: true), validator: (v) => (v ?? '').trim().isEmpty ? 'İçerik girin' : null),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: announcementCategories.contains(_category) ? _category : 'Genel',
            decoration: const InputDecoration(labelText: 'Kategori'),
            items: [for (final c in announcementCategories) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) => setState(() => _category = v ?? 'Genel'),
          ),
          const SectionTitle('Hedef Kitle', padding: EdgeInsets.fromLTRB(0, 20, 0, 8)),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChoiceChip(label: const Text('Tüm Yurt'), selected: _blocks.isEmpty, onSelected: (_) => setState(_blocks.clear)),
            for (final b in blocks) FilterChip(label: Text(b.name), selected: _blocks.contains(b.id), onSelected: (s) => setState(() => s ? _blocks.add(b.id) : _blocks.remove(b.id))),
          ]),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              final imgs = await pickImages(max: 1);
              if (imgs.isNotEmpty) setState(() => _image = imgs.first);
            },
            icon: const Icon(Icons.image_outlined),
            label: Text(_image != null ? 'Görsel seçildi ✓' : widget.existing?.imageUrl != null ? 'Görseli değiştir' : 'Görsel ekle'),
          ),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Öne çıkar'), subtitle: const Text('Ana sayfadaki slider’da gösterilir'), value: _featured, onChanged: (v) => setState(() => _featured = v)),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Acil bildirim gönder'), subtitle: const Text('Kırmızı “ACİL” etiketiyle öne çıkar'), value: _urgent, onChanged: (v) => setState(() => _urgent = v)),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    if (!_form.currentState!.validate()) return;
                    setState(() => _busy = true);
                    final ok = await run(
                      context,
                      () => ref.read(coreRepoProvider).saveAnnouncement(id: widget.existing?.id, dormId: widget.dormId, title: _title.text.trim(), body: _body.text.trim(), category: _category, urgent: _urgent, featured: _featured, blockIds: _blocks.toList(), image: _image, existingImage: widget.existing?.imageUrl),
                      success: isNew ? 'Duyuru yayınlandı, öğrencilere bildirim gitti' : 'Duyuru güncellendi',
                    );
                    if (!context.mounted) return;
                    setState(() => _busy = false);
                    if (ok) Navigator.pop(context);
                  },
            icon: const Icon(Icons.send),
            label: Text(isNew ? 'Yayınla' : 'Kaydet'),
          ),
        ]),
      ),
    );
  }
}

class _LaundryAdmin extends ConsumerWidget {
  const _LaundryAdmin({required this.dormId});
  final String dormId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView<List<LaundryMachine>>(
        value: ref.watch(machinesProvider(dormId)),
        onRetry: () => ref.invalidate(machinesProvider(dormId)),
        builder: (list) => list.isEmpty
            ? const EmptyState(message: 'Bu yurt için makine tanımlı değil.', icon: Icons.local_laundry_service_outlined)
            : ListView(padding: const EdgeInsets.all(16), children: [
                const Text('Arızalanan makineyi “Arızalı” olarak işaretleyin; bakım sonrası tekrar “Boş” durumuna alın.', style: TextStyle(color: Colors.black54, fontSize: 12)),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final m = list[i];
                    final color = m.isBroken ? AppColors.danger : (m.status == 'dolu' && !m.isDone) ? AppColors.apricot : AppColors.success;
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        final broken = m.isBroken;
                        if (await confirm(context, '${m.number} numaralı makine', body: broken ? 'Bakım tamamlandı, “Boş” yapılsın mı?' : 'Arızalı olarak işaretlensin mi?', ok: broken ? 'Boş Yap' : 'Arızalı Yap')) {
                          if (!context.mounted) return;
                          await run(context, () => ref.read(coreRepoProvider).staffSetMachine(m.id, broken ? 'bos' : 'arizali'));
                        }
                      },
                      child: Container(
                        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14), border: Border.all(color: color.withValues(alpha: 0.5))),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text('${m.number}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
                          Text(m.isBroken ? 'Arızalı' : m.status == 'dolu' && !m.isDone ? 'Dolu' : 'Boş', style: TextStyle(fontSize: 11, color: color)),
                        ]),
                      ),
                    );
                  },
                ),
              ]),
      );
}
