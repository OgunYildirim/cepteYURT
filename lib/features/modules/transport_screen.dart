import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';

/// Ulaşım & Ring Saatleri — sonraki sefere kalan süre
class TransportScreen extends ConsumerStatefulWidget {
  const TransportScreen({super.key});
  @override
  ConsumerState<TransportScreen> createState() => _TransportScreenState();
}

class _TransportScreenState extends ConsumerState<TransportScreen> {
  Timer? _timer;
  late bool _weekend = DateTime.now().weekday >= 6;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dormId = ref.watch(meProvider).dormitoryId!;
    return Scaffold(
      appBar: AppBar(title: const Text('Ulaşım & Ring Saatleri')),
      body: AsyncView<List<TransportRoute>>(
        value: ref.watch(routesProvider(dormId)),
        onRetry: () => ref.invalidate(routesProvider(dormId)),
        builder: (routes) => ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<bool>(
            segments: const [ButtonSegment(value: false, label: Text('Hafta içi')), ButtonSegment(value: true, label: Text('Hafta sonu'))],
            selected: {_weekend},
            onSelectionChanged: (s) => setState(() => _weekend = s.first),
          ),
          const SizedBox(height: 12),
          if (routes.isEmpty) const EmptyState(message: 'Henüz güzergah eklenmedi.', icon: Icons.directions_bus_outlined),
          for (final r in routes) ...[_RouteCard(r: r, weekend: _weekend), const SizedBox(height: 12)],
        ]),
      ),
    );
  }
}

class _RouteCard extends StatelessWidget {
  const _RouteCard({required this.r, required this.weekend});
  final TransportRoute r;
  final bool weekend;

  IconData get _icon => switch (r.kind) { 'tram' => Icons.tram_outlined, 'ring' => Icons.airport_shuttle_outlined, _ => Icons.directions_bus_outlined };

  @override
  Widget build(BuildContext context) {
    final times = weekend ? r.weekend : r.weekday;
    final now = DateTime.now();
    final nowStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    // Kalan süre yalnızca bugünün tipine uyan sekmede gösterilir
    final isToday = weekend == (now.weekday >= 6);
    final next = isToday ? times.where((t) => t.compareTo(nowStr) >= 0).firstOrNull : null;
    String? remaining;
    if (next != null) {
      final parts = next.split(':');
      final dt = DateTime(now.year, now.month, now.day, int.parse(parts[0]), int.parse(parts[1]));
      remaining = fmtDuration(dt.difference(now));
    }

    return Card(
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: CircleAvatar(backgroundColor: AppColors.primary.withValues(alpha: 0.12), child: Icon(_icon, color: AppColors.primary)),
        title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(times.isEmpty ? 'Sefer bilgisi yok' : isToday ? (next == null ? 'Bugünkü seferler bitti' : 'Sonraki sefer $next • $remaining sonra') : '${times.length} sefer'),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (r.direction != null) Text('Yön: ${r.direction}', style: const TextStyle(color: Colors.black54)),
              if (r.stopName != null) Text('Durak: ${r.stopName}', style: const TextStyle(color: Colors.black54)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final t in times)
                  Chip(
                    label: Text(t),
                    visualDensity: VisualDensity.compact,
                    backgroundColor: t == next ? AppColors.primary : null,
                    labelStyle: TextStyle(color: t == next ? Colors.white : null, fontWeight: t == next ? FontWeight.w700 : null),
                  ),
              ]),
            ]),
          ),
        ],
      ),
    );
  }
}
