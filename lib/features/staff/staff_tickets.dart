import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/tickets_screens.dart';
import 'staff_shell.dart';

/// 1. Gelen Talepler — kategori, blok ve duruma göre filtreleme
class StaffTicketsTab extends ConsumerStatefulWidget {
  const StaffTicketsTab({super.key, required this.isAdmin});
  final bool isAdmin;
  @override
  ConsumerState<StaffTicketsTab> createState() => _StaffTicketsTabState();
}

class _StaffTicketsTabState extends ConsumerState<StaffTicketsTab> {
  String _group = 'Hepsi';
  String? _category, _block;
  String _query = '';

  static const _groups = ['Hepsi', 'Bekleyen', 'İşlemde', 'Çözüldü'];

  bool _matchGroup(Ticket t) => switch (_group) {
        'Bekleyen' => t.status == TicketStatus.iletildi,
        'İşlemde' => t.status == TicketStatus.inceleniyor || t.status == TicketStatus.islemeAlindi,
        'Çözüldü' => t.status == TicketStatus.cozuldu,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final dormId = ref.watch(staffDormProvider);
    final q = _query.trim().toLowerCase();
    return AsyncView<List<Ticket>>(
      value: ref.watch(staffTicketsProvider),
      onRetry: () => ref.invalidate(staffTicketsProvider),
      builder: (all) {
        // Yönetici seçili yurdun, memur zaten kendi yurdunun taleplerini görür
        final scoped = widget.isAdmin ? all.where((t) => true).toList() : all;
        final cats = {...scoped.map((t) => t.category)}.toList()..sort();
        final blocks = {...scoped.map((t) => t.blockName).whereType<String>()}.toList()..sort();
        final list = scoped
            .where(_matchGroup)
            .where((t) => _category == null || t.category == _category)
            .where((t) => _block == null || t.blockName == _block)
            .where((t) => q.isEmpty || t.description.toLowerCase().contains(q) || (t.roomNo ?? '').toLowerCase().contains(q) || (t.requesterName ?? '').toLowerCase().contains(q))
            .toList();
        final pending = scoped.where((t) => t.status == TicketStatus.iletildi).length;

        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(staffTicketsProvider),
          child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Row(children: [
                _Stat('Bekleyen', pending, AppColors.apricot),
                const SizedBox(width: 8),
                _Stat('İşlemde', scoped.where((t) => t.status == TicketStatus.inceleniyor || t.status == TicketStatus.islemeAlindi).length, Colors.blue),
                const SizedBox(width: 8),
                _Stat('Çözüldü', scoped.where((t) => t.status == TicketStatus.cozuldu).length, AppColors.success),
              ]),
            ),
            const SizedBox(height: 8),
            ChipBar<String>(options: _groups, selected: _group, onSelected: (v) => setState(() => _group = v), label: (s) => s),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'Oda no, öğrenci adı veya açıklama ara…',
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  suffixIcon: _query.isEmpty ? null : IconButton(icon: const Icon(Icons.clear), onPressed: () => setState(() => _query = '')),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
              child: Row(children: [
                Expanded(child: _Dropdown(hint: 'Kategori', value: _category, items: cats, onChanged: (v) => setState(() => _category = v))),
                const SizedBox(width: 8),
                Expanded(child: _Dropdown(hint: 'Blok', value: _block, items: blocks, onChanged: (v) => setState(() => _block = v))),
              ]),
            ),
            if (list.isEmpty) const Padding(padding: EdgeInsets.all(40), child: EmptyState(message: 'Bu filtrede talep yok.', icon: Icons.assignment_turned_in_outlined)),
            for (final t in list)
              TicketTile(
                t: t,
                showRequester: true,
                onTap: () async {
                  await Navigator.push(context, MaterialPageRoute(builder: (_) => TicketDetailScreen(ticket: t, staffView: true)));
                  ref.invalidate(staffTicketsProvider);
                },
              ),
            if (dormId == null) const SizedBox(),
          ]),
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.count, this.color);
  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Text('$count', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ]),
        ),
      );
}

class _Dropdown extends StatelessWidget {
  const _Dropdown({required this.hint, required this.value, required this.items, required this.onChanged});
  final String hint;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String?>(
        initialValue: items.contains(value) ? value : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: hint, isDense: true),
        items: [DropdownMenuItem<String?>(value: null, child: Text('Tümü')), for (final i in items) DropdownMenuItem(value: i, child: Text(i, overflow: TextOverflow.ellipsis))],
        onChanged: onChanged,
      );
}
