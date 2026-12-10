import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

final myMachinesProvider = FutureProvider.autoDispose<Set<String>>((ref) => ref.watch(coreRepoProvider).myActiveMachineIds());

/// 4.5 Canlı Çamaşırhane Takip Ekranı
class LaundryScreen extends ConsumerStatefulWidget {
  const LaundryScreen({super.key});
  @override
  ConsumerState<LaundryScreen> createState() => _LaundryScreenState();
}

class _LaundryScreenState extends ConsumerState<LaundryScreen> {
  Timer? _tick;
  String _filter = 'Tümü';

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _onTap(LaundryMachine m, bool mine) async {
    final repo = ref.read(coreRepoProvider);
    if (mine) {
      if (await confirm(context, '${m.number} numaralı makine', body: 'Çamaşırını aldın mı? Makine boş olarak işaretlenecek.', ok: 'Boşalt')) {
        if (!mounted) return;
        if (await run(context, () => repo.finishLaundry(m.id), success: 'Makine boşaltıldı')) ref.invalidate(myMachinesProvider);
      }
      return;
    }
    if (m.isBroken) return toast(context, 'Bu makine arızalı. Yurt memuru tarafından bakıma alındı.', error: true);
    if (m.status == 'dolu' && !m.isDone) {
      final added = ref.read(laundryAlertsProvider.notifier).toggle(m.id);
      return toast(
        context,
        added
            ? '${m.number} numaralı makine bittiğinde bildirim alacaksın (Kalan: ${fmtDuration(m.remaining ?? Duration.zero)}).'
            : '${m.number} numaralı makine hatırlatıcısı kapatıldı.',
      );
    }
    final minutes = await showModalBottomSheet<int>(context: context, isScrollControlled: true, builder: (_) => _DurationSheet(number: m.number));
    if (minutes == null || !mounted) return;
    if (await run(context, () => repo.startLaundry(m.id, minutes), success: '${m.number} numaralı makine başlatıldı')) ref.invalidate(myMachinesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final dormId = ref.watch(meProvider).dormitoryId!;
    final machines = ref.watch(machinesProvider(dormId));
    final mine = ref.watch(myMachinesProvider).value ?? <String>{};
    final alerts = ref.watch(laundryAlertsProvider);
    ref.listen(machinesProvider(dormId), (_, _) => ref.invalidate(myMachinesProvider));

    return Scaffold(
      appBar: AppBar(title: const Text('Çamaşırhane Takibi (1–17)')),
      body: AsyncView<List<LaundryMachine>>(
        value: machines,
        onRetry: () => ref.invalidate(machinesProvider(dormId)),
        builder: (list) {
          if (list.isEmpty) return const EmptyState(message: 'Bu yurt için makine tanımlanmamış.', icon: Icons.local_laundry_service_outlined);
          final free = list.where((m) => m.isFree || m.isDone).length;
          final busy = list.where((m) => m.status == 'dolu' && !m.isDone).length;
          final broken = list.where((m) => m.isBroken).length;
          final myActive = list.where((m) => mine.contains(m.id)).firstOrNull;
          final filtered = list.where((m) => switch (_filter) {
                'Boş' => m.isFree || m.isDone,
                'Dolu' => m.status == 'dolu' && !m.isDone,
                'Arızalı' => m.isBroken,
                _ => true,
              }).toList();

          return ListView(padding: const EdgeInsets.all(16), children: [
            if (myActive != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: AppColors.primary, child: Icon(Icons.local_laundry_service, color: Colors.white)),
                    title: Text('Aktif Makinen: #${myActive.number}', style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(myActive.isDone ? 'Yıkama tamamlandı, çamaşırını alabilirsin!' : 'Kalan süre: ${fmtDuration(myActive.remaining ?? Duration.zero)}'),
                    trailing: FilledButton.tonal(
                      style: FilledButton.styleFrom(minimumSize: const Size(80, 36)),
                      onPressed: () => _onTap(myActive, true),
                      child: const Text('Boşalt'),
                    ),
                  ),
                ),
              ),
            Row(children: [
              _Legend(color: AppColors.success, text: 'Boş ($free)'),
              _Legend(color: AppColors.apricot, text: 'Dolu ($busy)'),
              _Legend(color: AppColors.danger, text: 'Arızalı ($broken)'),
              const Spacer(),
              Pill('1 Makine Hak', color: AppColors.primary, icon: Icons.verified_user_outlined),
            ]),
            const SizedBox(height: 10),
            ChipBar<String>(
              options: const ['Tümü', 'Boş', 'Dolu', 'Arızalı'],
              selected: _filter,
              onSelected: (v) => setState(() => _filter = v),
              label: (s) => s,
            ),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.92),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final m = filtered[i];
                return _MachineTile(
                  m: m,
                  mine: mine.contains(m.id),
                  alerted: alerts.contains(m.id),
                  onTap: () => _onTap(m, mine.contains(m.id)),
                );
              },
            ),
            const SizedBox(height: 16),
            const Text(
              '• Boş makineye dokunarak yıkama süresini başlatabilirsin.\n'
              '• Dolu makineye dokunarak “Bittiğinde Bildir” hatırlatıcısı kurabilirsin.\n'
              '• Kötüye kullanım koruması gereği aynı anda en fazla 1 makine kilitlenebilir.',
              style: TextStyle(color: Colors.black54, fontSize: 12, height: 1.4),
            ),
          ]);
        },
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});
  final Color color;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Row(children: [Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)), const SizedBox(width: 4), Text(text, style: const TextStyle(fontSize: 12))]),
      );
}

class _MachineTile extends StatelessWidget {
  const _MachineTile({required this.m, required this.mine, this.alerted = false, required this.onTap});
  final LaundryMachine m;
  final bool mine, alerted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    late Color color;
    late String text;
    if (m.isBroken) {
      color = AppColors.danger;
      text = 'Arızalı';
    } else if (m.isDone) {
      color = AppColors.success;
      text = mine ? 'Bitti • Al' : 'Bitti';
    } else if (m.status == 'dolu') {
      color = AppColors.apricot;
      text = 'Kalan:\n${fmtDuration(m.remaining ?? Duration.zero)}';
    } else {
      color = AppColors.success;
      text = 'Boş';
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: mine ? AppColors.primary : color.withValues(alpha: 0.5), width: mine ? 2.5 : 1),
        ),
        child: Stack(children: [
          Center(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(m.isBroken ? Icons.build_outlined : Icons.local_laundry_service_outlined, color: color, size: 22),
              Text('#${m.number}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
              Text(text, textAlign: TextAlign.center, style: TextStyle(fontSize: 10.5, color: color, fontWeight: FontWeight.w700, height: 1.15)),
              if (mine) const Text('Benim', style: TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.w800)),
            ]),
          ),
          if (alerted)
            const Positioned(
              top: 6,
              right: 6,
              child: Icon(Icons.notifications_active, size: 15, color: AppColors.primary),
            ),
        ]),
      ),
    );
  }
}

class _DurationSheet extends StatefulWidget {
  const _DurationSheet({required this.number});
  final int number;
  @override
  State<_DurationSheet> createState() => _DurationSheetState();
}

class _DurationSheetState extends State<_DurationSheet> {
  int _hours = 1;
  int _minutes = 0;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${widget.number} numaralı makine', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Program süresini seç'),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (final p in const [(0, 30), (0, 45), (1, 0), (1, 30), (2, 0)])
              ActionChip(label: Text(p.$1 == 0 ? '${p.$2} dk' : p.$2 == 0 ? '${p.$1} sa' : '${p.$1} sa ${p.$2} dk'), onPressed: () => setState(() {
                    _hours = p.$1;
                    _minutes = p.$2;
                  })),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _hours,
                key: ValueKey('h$_hours'),
                decoration: const InputDecoration(labelText: 'Saat'),
                items: [for (var h = 0; h <= 4; h++) DropdownMenuItem(value: h, child: Text('$h sa'))],
                onChanged: (v) => setState(() => _hours = v ?? 0),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _minutes,
                key: ValueKey('m$_minutes'),
                decoration: const InputDecoration(labelText: 'Dakika'),
                items: [for (var m = 0; m < 60; m += 5) DropdownMenuItem(value: m, child: Text('$m dk'))],
                onChanged: (v) => setState(() => _minutes = v ?? 0),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _hours * 60 + _minutes < 10 ? null : () => Navigator.pop(context, _hours * 60 + _minutes),
            child: const Text('Başlat'),
          ),
        ]),
      );
}
