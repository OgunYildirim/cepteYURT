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

Future<void> showDormChangeRequestSheet(BuildContext context, WidgetRef ref) async {
  final me = ref.read(meProvider);
  final dorms = ref.read(dormsProvider).value ?? const <Dormitory>[];
  final curDorm = dorms.where((d) => d.id == me.dormitoryId).firstOrNull;
  final sameTypeDorms = dorms
      .where((d) => d.id != me.dormitoryId && (curDorm == null || d.type == curDorm.type))
      .toList();

  List<DormChangeRequest> existingReqs = const [];
  try {
    existingReqs = await ref.read(coreRepoProvider).myDormChangeRequests();
  } catch (e) {
    if (context.mounted) {
      toast(context, errorMessage(e), error: true);
    }
    return;
  }
  final pending = existingReqs.where((r) => r.isPending).firstOrNull;
  if (!context.mounted) return;

  final reasonCtrl = TextEditingController();
  String? selectedDormId = sameTypeDorms.isNotEmpty ? sameTypeDorms.first.id : null;
  bool busy = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) {
        final bottom = MediaQuery.of(ctx).viewInsets.bottom;
        final muted = mutedTextColor(ctx);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Yurt Değişikliği Talebi',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                curDorm != null
                    ? 'Mevcut yurdun: ${curDorm.name} (${curDorm.typeLabel})'
                    : 'Mevcut yurt bilgin kayıtlı.',
                style: TextStyle(fontSize: 13, color: muted, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (pending != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.apricot.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.apricot.withValues(alpha: 0.35)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Row(children: [
                      Icon(Icons.hourglass_top_rounded, color: AppColors.apricot, size: 18),
                      SizedBox(width: 6),
                      Text('Bekleyen Talebin Var', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.apricot)),
                    ]),
                    const SizedBox(height: 6),
                    Text(
                      'Talep edilen: ${dorms.where((d) => d.id == pending.requestedDormId).map((d) => d.name).firstOrNull ?? 'Yurt'}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                    const SizedBox(height: 4),
                    Text(pending.reason, style: TextStyle(fontSize: 12.5, color: muted)),
                    const SizedBox(height: 4),
                    Text('Yönetici incelediğinde bildirim alacaksın.', style: TextStyle(fontSize: 11.5, color: muted)),
                  ]),
                ),
                const SizedBox(height: 14),
                FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tamam')),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.info.withValues(alpha: 0.25)),
                  ),
                  child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(Icons.shield_outlined, size: 17, color: AppColors.info),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Güvenlik kuralı gereği yalnızca kendi yurt türündeki (Erkek/Kız) yurtlara talep açabilirsin. Değişiklik yönetici onayından sonra aktif olur.',
                        style: TextStyle(fontSize: 12, height: 1.35),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedDormId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Geçmek İstediğin Yurt'),
                  items: [
                    for (final d in sameTypeDorms)
                      DropdownMenuItem(value: d.id, child: Text('${d.name} (${d.typeLabel})', overflow: TextOverflow.ellipsis)),
                  ],
                  onChanged: (v) => setSt(() => selectedDormId = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 3,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    labelText: 'Değişiklik Sebebi',
                    hintText: 'Örn. Nakil oldum / Yanlış yurt seçmişim...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: (busy || selectedDormId == null)
                      ? null
                      : () async {
                          if (reasonCtrl.text.trim().length < 5) {
                            toast(ctx, 'Lütfen en az 5 karakterlik sebep yaz.', error: true);
                            return;
                          }
                          setSt(() => busy = true);
                          final ok = await run(
                            ctx,
                            () => ref.read(coreRepoProvider).submitDormChangeRequest(
                                  requestedDormId: selectedDormId!,
                                  reason: reasonCtrl.text.trim(),
                                ),
                          );
                          if (!ctx.mounted) return;
                          setSt(() => busy = false);
                          if (ok) {
                            ref.invalidate(myDormChangeRequestsProvider);
                            ref.invalidate(adminDormChangeRequestsProvider);
                            Navigator.pop(ctx);
                            if (context.mounted) {
                              toast(context, 'Yurt değişikliği talebin yöneticiye iletildi.');
                            }
                          }
                        },
                  icon: busy
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.send_rounded, size: 18),
                  label: const Text('Talebi Gönder'),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
  reasonCtrl.dispose();
}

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
          final bool lockedBySavedGsb = widget.edit && _dormId != null;
          final bool dormLocked = lockedByPortalExact || lockedBySavedGsb;
          final List<Dormitory> selectableDorms = lockedByPortalCampus
              ? analysis.candidates.map((c) => c.dorm).toList()
              : list;
          final String? lockedDormLabel = list
              .where((d) => d.id == (lockedByPortalExact ? analysis.dormitoryId : _dormId))
              .map((d) => '${d.name} (${d.typeLabel})')
              .firstOrNull;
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
                decoration: const InputDecoration(labelText: 'Bölüm (isteğe bağlı)'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _year,
                decoration: const InputDecoration(labelText: 'Sınıf (isteğe bağlı)'),
                items: [for (final e in classLabels.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
                onChanged: (v) => setState(() => _year = v),
              ),
              const SizedBox(height: 12),
              if (dormLocked && lockedDormLabel != null)
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: TextFormField(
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
                        helperText: 'Yurt değişikliği için "Talep Et" butonunu kullan.',
                        disabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: AppColors.success.withValues(alpha: 0.45)),
                        ),
                      ),
                    ),
                  ),
                  if (widget.edit) ...[
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: OutlinedButton.icon(
                        onPressed: () => showDormChangeRequestSheet(context, ref),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 17),
                        label: const Text('Talep Et'),
                      ),
                    ),
                  ],
                ])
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
                  width: 130,
                  child: TextFormField(controller: _room, decoration: const InputDecoration(labelText: 'Oda no (isteğe bağlı)')),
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
