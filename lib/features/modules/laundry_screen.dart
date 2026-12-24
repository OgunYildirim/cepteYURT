import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../core/notification_service.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

final myMachinesProvider = FutureProvider.autoDispose<Set<String>>((ref) => ref.watch(coreRepoProvider).myActiveMachineIds());

/// Canlı Çamaşırhane Takip Ekranı — Çamaşır & Kurutma makineleri ayrı,
/// öğrenciler kısıtsız şekilde arızalı işaretleyebilir veya arıza işaretini kaldırabilir.
class LaundryScreen extends ConsumerStatefulWidget {
  const LaundryScreen({super.key});
  @override
  ConsumerState<LaundryScreen> createState() => _LaundryScreenState();
}

class _LaundryScreenState extends ConsumerState<LaundryScreen> {
  Timer? _tick;
  String _kind = 'camasir'; // camasir | kurutma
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
      if (await confirm(context, '${m.kindLabel} #${m.number}', body: 'İşlemin bitti mi? Makine boş olarak işaretlenecek.', ok: 'Boşalt')) {
        if (!mounted) return;
        if (await run(context, () => repo.finishLaundry(m.id), success: 'Makine boşaltıldı')) {
          await LocalNotificationService.cancel(m.id.hashCode);
          ref.invalidate(myMachinesProvider);
        }
      }
      return;
    }

    if (m.isBroken) {
      if (await confirm(
        context,
        '${m.kindLabel} #${m.number} Arızalı',
        body: 'Makine tekrar çalışıyorsa arızalı işaretini kaldırıp boş duruma alabilirsin.',
        ok: 'Arızalıyı Kaldır',
      )) {
        if (!mounted) return;
        await run(context, () => repo.studentSetMachineFault(m.id, broken: false), success: '${m.kindLabel} #${m.number} boş olarak açıldı');
      }
      return;
    }

    if (m.status == 'dolu' && !m.isDone) {
      final action = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${m.kindLabel} #${m.number} • Dolu', style: Theme.of(ctx).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Kalan süre: ${fmtDuration(m.remaining ?? Duration.zero)}', style: TextStyle(color: mutedTextColor(ctx))),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => Navigator.pop(ctx, 'alert'),
              icon: const Icon(Icons.notifications_active_outlined),
              label: Text(ref.read(laundryAlertsProvider).contains(m.id) ? 'Hatırlatıcıyı Kapat' : 'Bittiğinde Bildir'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(ctx, 'fault'),
              icon: const Icon(Icons.build_outlined),
              label: const Text('Arızalı Olarak İşaretle'),
            ),
          ]),
        ),
      );
      if (!mounted || action == null) return;
      if (action == 'alert') {
        final added = ref.read(laundryAlertsProvider.notifier).toggle(m.id);
        toast(
          context,
          added
              ? '${m.kindLabel} #${m.number} bittiğinde bildirim alacaksın.'
              : '${m.kindLabel} #${m.number} hatırlatıcısı kapatıldı.',
        );
      } else if (action == 'fault') {
        await run(context, () => repo.studentSetMachineFault(m.id, broken: true), success: '${m.kindLabel} #${m.number} arızalı işaretlendi');
      }
      return;
    }

    final result = await showModalBottomSheet<({int? minutes, bool fault})>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _DurationSheet(number: m.number, kindLabel: m.kindLabel),
    );
    if (result == null || !mounted) return;
    if (result.fault) {
      await run(context, () => repo.studentSetMachineFault(m.id, broken: true), success: '${m.kindLabel} #${m.number} arızalı işaretlendi');
      return;
    }
    if (result.minutes != null) {
      if (await run(context, () => repo.startLaundry(m.id, result.minutes!), success: '${m.kindLabel} #${m.number} başlatıldı')) {
        await LocalNotificationService.schedule(
          id: m.id.hashCode,
          title: '🧺 ${m.kindLabel} #${m.number} Bitti!',
          body: 'Süren doldu, çamaşırını alabilirsin.',
          scheduledAt: DateTime.now().add(Duration(minutes: result.minutes!)),
          isAlarm: true,
        );
        ref.invalidate(myMachinesProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dormId = ref.watch(meProvider).dormitoryId!;
    final machines = ref.watch(machinesProvider(dormId));
    final mine = ref.watch(myMachinesProvider).value ?? <String>{};
    final alerts = ref.watch(laundryAlertsProvider);
    ref.listen(machinesProvider(dormId), (_, _) => ref.invalidate(myMachinesProvider));

    return Scaffold(
      body: Column(children: [
        AuraModuleHeader(
          title: 'Çamaşırhane Takibi',
          style: AuraStyle.leftSweep,
          seedColor: ref.watch(appearanceProvider).seedColor,
        ),
        Expanded(
          child: AsyncView<List<LaundryMachine>>(
            value: machines,
            onRetry: () => ref.invalidate(machinesProvider(dormId)),
            builder: (allList) {
              if (allList.isEmpty) {
                return const EmptyState(message: 'Bu yurt için makine tanımlanmamış.', icon: Icons.local_laundry_service_outlined);
              }
              final washers = allList.where((m) => !m.isDryer).toList();
              final dryers = allList.where((m) => m.isDryer).toList();
              final list = _kind == 'kurutma' ? dryers : washers;

              final free = list.where((m) => m.isFree || m.isDone).length;
              final busy = list.where((m) => m.status == 'dolu' && !m.isDone).length;
              final broken = list.where((m) => m.isBroken).length;
              final myActive = allList.where((m) => mine.contains(m.id)).firstOrNull;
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
                    child: AuraCard(
                      tint: Theme.of(context).colorScheme.primary,
                      variant: 0,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            child: Icon(myActive.isDryer ? Icons.air_rounded : Icons.local_laundry_service, color: Colors.white),
                          ),
                          title: Text('Aktif Makinen: ${myActive.kindLabel} #${myActive.number}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(myActive.isDone ? 'İşlem tamamlandı, alabilirsin!' : 'Kalan süre: ${fmtDuration(myActive.remaining ?? Duration.zero)}'),
                          trailing: FilledButton.tonal(
                            style: FilledButton.styleFrom(minimumSize: const Size(80, 36)),
                            onPressed: () => _onTap(myActive, true),
                            child: const Text('Boşalt'),
                          ),
                        ),
                      ),
                    ),
                  ),
                SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'camasir',
                      icon: const Icon(Icons.local_laundry_service_outlined, size: 18),
                      label: Text('Çamaşır (${washers.length})'),
                    ),
                    ButtonSegment(
                      value: 'kurutma',
                      icon: const Icon(Icons.air_rounded, size: 18),
                      label: Text('Kurutma (${dryers.length})'),
                    ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (s) => setState(() => _kind = s.first),
                ),
                const SizedBox(height: 12),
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
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: EmptyState(
                      message: _kind == 'kurutma' ? 'Bu filtrede kurutma makinesi yok.' : 'Bu filtrede çamaşır makinesi yok.',
                      icon: _kind == 'kurutma' ? Icons.air_rounded : Icons.local_laundry_service_outlined,
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final cols = constraints.maxWidth >= 600 ? 4 : 3;
                      final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(0.9, 1.3);
                      final extent = 122.0 + (textScale - 1.0).clamp(0.0, 0.35) * 70.0;
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          mainAxisExtent: extent,
                        ),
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
                      );
                    },
                  ),
                const SizedBox(height: 16),
                Text(
                  '• Boş makineye dokunarak süreyi başlatabilir veya arızalı olarak işaretleyebilirsin.\n'
                  '• Arızalı makineye dokunarak arıza işaretini kaldırabilirsin.\n'
                  '• Dolu makineye dokunarak “Bittiğinde Bildir” hatırlatıcısı kurabilirsin.',
                  style: TextStyle(color: mutedTextColor(context), fontSize: 12, height: 1.4),
                ),
              ]);
            },
          ),
        ),
      ]),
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
              Icon(
                m.isBroken
                    ? Icons.build_outlined
                    : (m.isDryer ? Icons.air_rounded : Icons.local_laundry_service_outlined),
                color: color,
                size: 22,
              ),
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
  const _DurationSheet({required this.number, required this.kindLabel});
  final int number;
  final String kindLabel;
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
          Text('${widget.kindLabel} #${widget.number} — Süre Seç', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _hours,
                decoration: const InputDecoration(labelText: 'Saat'),
                items: [for (final h in [0, 1, 2, 3]) DropdownMenuItem(value: h, child: Text('$h saat'))],
                onChanged: (v) => setState(() => _hours = v ?? 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _minutes,
                decoration: const InputDecoration(labelText: 'Dakika'),
                items: [for (final m in [0, 10, 15, 20, 30, 40, 45, 50]) DropdownMenuItem(value: m, child: Text('$m dk'))],
                onChanged: (v) => setState(() => _minutes = v ?? 0),
              ),
            ),
          ]),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              final total = _hours * 60 + _minutes;
              if (total < 10) return toast(context, 'En az 10 dakika seçmelisin.', error: true);
              Navigator.pop(context, (minutes: total, fault: false));
            },
            child: const Text('Makineyi Başlat'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, (minutes: null, fault: true)),
            icon: const Icon(Icons.build_outlined, size: 18),
            label: const Text('Makine Arızalı / Bozuk İşaretle'),
          ),
        ]),
      );
}
