import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

const roomTypes = {'tek': 'Tek kişilik', 'cift': '2 kişilik', 'uc': '3 kişilik', 'dort': '4 kişilik', 'diger': 'Diğer'};
const classLabels = {0: 'Hazırlık', 1: '1. Sınıf', 2: '2. Sınıf', 3: '3. Sınıf', 4: '4. Sınıf', 5: '5. Sınıf', 6: '6. Sınıf', 7: 'Yüksek Lisans', 8: 'Doktora'};

/// İlk kurulum (zorunlu) veya profil düzenleme (edit = true).
class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key, this.edit = false});
  final bool edit;
  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name, _dept, _room;
  int? _year;
  String? _dormId, _blockId, _roomType;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = ref.read(profileProvider).value;
    _name = TextEditingController(text: p?.fullName ?? '');
    _dept = TextEditingController(text: p?.department ?? '');
    _room = TextEditingController(text: p?.roomNo ?? '');
    _year = p?.classYear;
    _dormId = p?.dormitoryId;
    _blockId = p?.blockId;
    _roomType = p?.roomType;
  }

  @override
  void dispose() {
    _name.dispose();
    _dept.dispose();
    _room.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final ok = await run(context, () => ref.read(coreRepoProvider).updateProfile({
          'full_name': _name.text.trim(),
          'department': _dept.text.trim(),
          'class_year': _year,
          'dormitory_id': _dormId,
          'block_id': _blockId,
          'room_type': _roomType,
          'room_no': _room.text.trim().isEmpty ? null : _room.text.trim(),
        }));
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ref.invalidate(profileProvider);
      if (widget.edit) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dorms = ref.watch(dormsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.edit ? 'Profili Düzenle' : 'Profilini Tamamla'),
        actions: [
          if (!widget.edit) TextButton(onPressed: () => ref.read(coreRepoProvider).signOut(), child: const Text('Çıkış')),
        ],
      ),
      body: AsyncView<List<Dormitory>>(
        value: dorms,
        onRetry: () => ref.invalidate(dormsProvider),
        builder: (list) {
          final blocks = _dormId == null ? null : ref.watch(blocksProvider(_dormId!));
          return Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (!widget.edit)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text('Hesabın doğrulandı. Son adım: yurt ve profil bilgilerini seç. Yalnızca seçtiğin yurda ait duyuru ve menüleri göreceksin.'),
                ),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Ad Soyad'),
                validator: (v) => (v ?? '').trim().length < 3 ? 'Ad soyad girin' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _dept,
                decoration: const InputDecoration(labelText: 'Bölüm'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Bölüm girin' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _year,
                decoration: const InputDecoration(labelText: 'Sınıf'),
                items: [for (final e in classLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => setState(() => _year = v),
                validator: (v) => v == null ? 'Sınıf seçin' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _dormId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Kaldığın yurt'),
                items: [for (final d in list) DropdownMenuItem(value: d.id, child: Text('${d.name} (${d.typeLabel})', overflow: TextOverflow.ellipsis))],
                onChanged: (v) => setState(() {
                  _dormId = v;
                  _blockId = null;
                }),
                validator: (v) => v == null ? 'Yurt seçin' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                key: ValueKey(_dormId),
                initialValue: _blockId,
                decoration: InputDecoration(labelText: 'Blok', helperText: blocks?.isLoading == true ? 'Bloklar yükleniyor…' : null),
                items: [for (final b in blocks?.value ?? <DormBlock>[]) DropdownMenuItem(value: b.id, child: Text(b.name))],
                onChanged: (v) => setState(() => _blockId = v),
                validator: (v) => _dormId != null && (blocks?.value?.isNotEmpty ?? false) && v == null ? 'Blok seçin' : null,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _roomType,
                    decoration: const InputDecoration(labelText: 'Oda tipi (isteğe bağlı)'),
                    items: [for (final e in roomTypes.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                    onChanged: (v) => setState(() => _roomType = v),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: TextFormField(controller: _room, decoration: const InputDecoration(labelText: 'Oda no')),
                ),
              ]),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Kaydet'),
              ),
            ]),
          );
        },
      ),
    );
  }
}
