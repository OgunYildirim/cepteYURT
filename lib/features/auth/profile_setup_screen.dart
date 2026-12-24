import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../core/gsb_dorm_analyzer.dart';
import '../../core/gsb_wifi_service.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../auth/auth_motion.dart';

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
  bool _userPickedDorm = false;
  bool _autoAppliedOnce = false;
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

  void _applyDetectionIfEligible(DormDetectionResult analysis) {
    if (widget.edit || _userPickedDorm || _autoAppliedOnce || !analysis.detected || _dormId != null) return;
    _autoAppliedOnce = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _userPickedDorm || _dormId != null) return;
      setState(() {
        _dormId = analysis.dormitoryId;
        _blockId = null;
      });
    });
  }

  Widget _buildDormAnalysisCard({
    required AsyncValue<GsbWifiStatus> wifiAsync,
    required DormDetectionResult? analysis,
  }) {
    if (wifiAsync.isLoading && analysis == null) {
      return Card(
        color: AppColors.primary.withValues(alpha: 0.05),
        margin: const EdgeInsets.only(bottom: 12),
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Row(children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'GSB Wi-Fi ve konum sinyalleriyle kaldığınız yurt analiz ediliyor…',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              ),
            ),
          ]),
        ),
      );
    }

    if (analysis == null) return const SizedBox.shrink();

    final Color accent = switch (analysis.confidence) {
      DormDetectionConfidence.high => AppColors.success,
      DormDetectionConfidence.medium => AppColors.primary,
      DormDetectionConfidence.low => AppColors.apricot,
      DormDetectionConfidence.none => Colors.blueGrey,
    };
    final IconData icon = switch (analysis.confidence) {
      DormDetectionConfidence.high => Icons.verified_outlined,
      DormDetectionConfidence.medium => Icons.my_location,
      DormDetectionConfidence.low => Icons.location_searching,
      DormDetectionConfidence.none => Icons.wifi_find,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: accent.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: accent.withValues(alpha: 0.3)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 19, color: accent),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'GSB Wi-Fi Yurt Analizi',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
            ),
            IconButton(
              tooltip: 'Yeniden analiz et',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                setState(() {
                  _autoAppliedOnce = false;
                  if (!_userPickedDorm) {
                    _dormId = null;
                    _blockId = null;
                  }
                });
                ref.invalidate(gsbWifiStatusProvider);
              },
              icon: Icon(Icons.refresh, size: 18, color: accent),
            ),
          ]),
          const SizedBox(height: 4),
          Wrap(spacing: 6, runSpacing: 6, children: [
            Pill(analysis.sourceLabel, color: accent),
            if (analysis.detectedCampusName != null) Pill(analysis.detectedCampusName!, color: accent),
            if (analysis.detected) Pill(analysis.confidenceLabel, color: accent),
          ]),
          const SizedBox(height: 6),
          Text(
            analysis.reason,
            style: TextStyle(fontSize: 12.2, height: 1.35, color: Theme.of(context).colorScheme.onSurface),
          ),
          if (analysis.candidates.length > 1) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final c in analysis.candidates)
                ChoiceChip(
                  label: Text(
                    c.distanceMeters == null ? c.dorm.name : '${c.dorm.name} (~${c.distanceMeters!.round()} m)',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  selected: _dormId == c.dorm.id,
                  onSelected: (_) => setState(() {
                    _userPickedDorm = true;
                    _dormId = c.dorm.id;
                    _blockId = null;
                  }),
                ),
            ]),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dorms = ref.watch(dormsProvider);
    final wifiAsync = widget.edit ? const AsyncValue<GsbWifiStatus>.loading() : ref.watch(gsbWifiStatusProvider);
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
          final wifi = wifiAsync.value;
          final analysis = (!widget.edit && wifi != null)
              ? GsbDormAnalyzer.analyze(
                  dorms: list,
                  portalLastActionsDorm: wifi.portalLastActionsDorm,
                  portalText: wifi.portalText,
                  ssid: wifi.ssid,
                  bssid: wifi.bssid,
                  gatewayIp: wifi.gatewayIp,
                  localIp: wifi.localIp,
                  lat: wifi.lat,
                  lng: wifi.lng,
                )
              : null;
          if (analysis != null) _applyDetectionIfEligible(analysis);

          final profile = ref.read(profileProvider).value;
          final bool lockedByPortalExact = !widget.edit &&
              analysis != null &&
              (analysis.source == DormDetectionSource.portalLastActions ||
                  analysis.source == DormDetectionSource.portal) &&
              analysis.detected &&
              analysis.candidates.length <= 1;
          final bool lockedByPortalCampus = !widget.edit &&
              analysis != null &&
              analysis.source == DormDetectionSource.portalLastActions &&
              analysis.detectedCampusName != null &&
              analysis.candidates.length > 1;
          final bool lockedBySavedGsb =
              widget.edit && (profile?.registeredViaGsb == true) && _dormId != null;
          final bool dormLocked = lockedByPortalExact || lockedBySavedGsb;
          final List<Dormitory> selectableDorms = lockedByPortalCampus
              ? analysis.candidates.map((c) => c.dorm).toList()
              : list;
          final String? lockedDormLabel = list
              .where((d) => d.id == (lockedByPortalExact ? analysis.dormitoryId : _dormId))
              .map((d) => '${d.name} (${d.typeLabel})')
              .firstOrNull;
          final blocks = _dormId == null ? null : ref.watch(blocksProvider(_dormId!));
          return Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(16), children: [
              if (!widget.edit)
                const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Text('Hesabın doğrulandı. Son adım: yurt ve profil bilgilerini tamamla. Yalnızca kaldığın yurda ait duyuru ve menüleri göreceksin.'),
                ),
              if (!widget.edit) _buildDormAnalysisCard(wifiAsync: wifiAsync, analysis: analysis),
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
              if (dormLocked && lockedDormLabel != null)
                TextFormField(
                  key: ValueKey('locked-dorm-$lockedDormLabel'),
                  initialValue: lockedDormLabel,
                  readOnly: true,
                  enabled: false,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Kaldığın yurt (değiştirilemez)',
                    prefixIcon: const Icon(Icons.lock_outline_rounded, color: AppColors.success),
                    helperText: widget.edit
                        ? 'GSB Wi-Fi ile doğrulandı. Değişiklik için becayiş veya memur modülünü kullanın.'
                        : 'GSB Wi-Fi bilgilerinden otomatik çekildi — değiştirilemez.',
                    disabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.success.withValues(alpha: 0.45)),
                    ),
                  ),
                )
              else
                DropdownButtonFormField<String>(
                  key: ValueKey('dorm-${_dormId ?? "none"}'),
                  initialValue: selectableDorms.any((d) => d.id == _dormId) ? _dormId : null,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: lockedByPortalCampus
                        ? 'Blok / Yurt (${analysis.detectedCampusName} — sabit)'
                        : 'Kaldığın yurt',
                    helperText: lockedByPortalCampus
                        ? 'GSB Wi-Fi’den "${analysis.detectedCampusName}" doğrulandı; yalnızca bu kampüsün blokları seçilebilir.'
                        : (!widget.edit && analysis?.detected == true && _dormId == analysis?.dormitoryId)
                            ? '${analysis!.sourceLabel} ile otomatik seçildi — yanlışsa değiştirebilirsiniz.'
                            : null,
                  ),
                  items: [
                    for (final d in selectableDorms)
                      DropdownMenuItem(value: d.id, child: Text('${d.name} (${d.typeLabel})', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setState(() {
                    _userPickedDorm = true;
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
              MotionPrimaryButton(
                state: _busy ? SubmitButtonState.busy : SubmitButtonState.idle,
                onPressed: _busy ? null : _save,
                label: const Text('Kaydet'),
              ),
            ]),
          );
        },
      ),
    );
  }
}
