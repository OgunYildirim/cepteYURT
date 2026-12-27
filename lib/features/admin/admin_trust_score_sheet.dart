import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core.dart';
import '../../data/providers.dart';

/// Adminin kullanıcı liyakat puanını (güven skorunu) esnek tutarla düşürmesi/artırması,
/// onay önizlemesi görmesi ve geçmiş hatalı işlemleri tek dokunuşla geri alması için yönetim penceresi.
Future<void> showAdminTrustScoreSheet(
  BuildContext context,
  WidgetRef ref, {
  required String userId,
  required String userName,
  required int currentScore,
  String sourceType = 'manual',
  String? sourceId,
  String? defaultReason,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => _AdminTrustScoreSheet(
      userId: userId,
      userName: userName,
      currentScore: currentScore,
      sourceType: sourceType,
      sourceId: sourceId,
      defaultReason: defaultReason,
    ),
  );
}

class _AdminTrustScoreSheet extends ConsumerStatefulWidget {
  const _AdminTrustScoreSheet({
    required this.userId,
    required this.userName,
    required this.currentScore,
    required this.sourceType,
    this.sourceId,
    this.defaultReason,
  });

  final String userId;
  final String userName;
  final int currentScore;
  final String sourceType;
  final String? sourceId;
  final String? defaultReason;

  @override
  ConsumerState<_AdminTrustScoreSheet> createState() => _AdminTrustScoreSheetState();
}

class _AdminTrustScoreSheetState extends ConsumerState<_AdminTrustScoreSheet> {
  bool _isPenalty = true;
  late final TextEditingController _amountCtrl = TextEditingController(text: '10');
  late final TextEditingController _reasonCtrl = TextEditingController(text: widget.defaultReason ?? '');
  bool _confirmed = false;
  bool _busy = false;
  late int _liveScore = widget.currentScore;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  int get _delta {
    final amt = int.tryParse(_amountCtrl.text.trim()) ?? 0;
    if (amt <= 0) return 0;
    return _isPenalty ? -amt : amt;
  }

  int get _previewScore => (_liveScore + _delta).clamp(0, 100);

  @override
  Widget build(BuildContext context) {
    final logsAsync = ref.watch(userTrustScoreLogsProvider(widget.userId));
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final muted = mutedTextColor(context);
    final preview = _previewScore;
    final willRestrict = preview <= 50;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: (_liveScore <= 50 ? AppColors.danger : AppColors.primary).withValues(alpha: 0.14),
                  child: Icon(
                    Icons.verified_user_outlined,
                    color: _liveScore <= 50 ? AppColors.danger : AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Liyakat Puanı Yönetimi',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        '${widget.userName} • Mevcut Skor: $_liveScore/100',
                        style: TextStyle(fontSize: 12.5, color: muted, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, icon: Icon(Icons.remove_circle_outline, size: 17), label: Text('Puan Düşür')),
                ButtonSegment(value: false, icon: Icon(Icons.add_circle_outline, size: 17), label: Text('Puan İade / Artır')),
              ],
              selected: {_isPenalty},
              onSelectionChanged: (s) => setState(() {
                _isPenalty = s.first;
                _confirmed = false;
              }),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final v in const [5, 10, 15, 25, 50])
                  ChoiceChip(
                    label: Text(_isPenalty ? '-$v' : '+$v', style: const TextStyle(fontWeight: FontWeight.w700)),
                    selected: _amountCtrl.text.trim() == '$v',
                    onSelected: (_) => setState(() {
                      _amountCtrl.text = '$v';
                      _confirmed = false;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() => _confirmed = false),
              decoration: InputDecoration(
                labelText: _isPenalty ? 'Düşülecek Puan (Admin Kararı)' : 'Eklenecek Puan',
                hintText: 'Örn. 10, 20, 35...',
                prefixIcon: Icon(_isPenalty ? Icons.trending_down_rounded : Icons.trending_up_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _reasonCtrl,
              maxLines: 2,
              maxLength: 240,
              decoration: const InputDecoration(
                labelText: 'İşlem Sebebi (Zorunlu)',
                hintText: 'Örn. Asılsız şikayet / Maç skoru hilesi / İnceleme sonrası iade...',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (willRestrict ? AppColors.danger : AppColors.primary).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: (willRestrict ? AppColors.danger : AppColors.primary).withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'Önizleme: $_liveScore → $preview / 100',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          color: willRestrict ? AppColors.danger : AppColors.primary,
                        ),
                      ),
                      const Spacer(),
                      if (willRestrict)
                        const Pill('Okuyucu Modu (≤50)', color: AppColors.danger),
                    ],
                  ),
                  if (willRestrict) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Bu işlemden sonra kullanıcının puanı 50 ve altında olacağı için yalnızca okuyucu modunda kalacak (yorum, ilan, mesaj, turnuva kilitlenir).',
                      style: TextStyle(fontSize: 11.5, color: muted),
                    ),
                  ],
                ],
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _confirmed,
              onChanged: (v) => setState(() => _confirmed = v ?? false),
              title: const Text(
                'Puan değişikliğini ve sebebini onaylıyorum',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _isPenalty ? AppColors.danger : AppColors.primary,
              ),
              onPressed: (_busy || !_confirmed || _delta == 0)
                  ? null
                  : () async {
                      if (_reasonCtrl.text.trim().length < 3) {
                        toast(context, 'Lütfen en az 3 karakterlik sebep yazın.', error: true);
                        return;
                      }
                      setState(() => _busy = true);
                      try {
                        final next = await ref.read(coreRepoProvider).adminAdjustTrustScore(
                              userId: widget.userId,
                              delta: _delta,
                              reason: _reasonCtrl.text.trim(),
                              sourceType: widget.sourceType,
                              sourceId: widget.sourceId,
                            );
                        ref.invalidate(userTrustScoreLogsProvider(widget.userId));
                        ref.invalidate(adminProfilesProvider);
                        ref.invalidate(profileProvider);
                        if (!context.mounted) return;
                        setState(() {
                          _liveScore = next;
                          _confirmed = false;
                          _busy = false;
                        });
                        toast(context, 'Güven skoru $next/100 olarak güncellendi.');
                      } catch (e) {
                        if (!context.mounted) return;
                        setState(() => _busy = false);
                        toast(context, errorMessage(e), error: true);
                      }
                    },
              icon: _busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check_rounded, size: 18),
              label: Text(_isPenalty ? 'Puanı Düşür' : 'Puanı Güncelle'),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 6),
            const Text('Geçmiş İşlemler & Hata Geri Alma', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            const SizedBox(height: 8),
            logsAsync.when(
              loading: () => const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Text(errorMessage(e), style: TextStyle(fontSize: 12, color: muted)),
              data: (logs) {
                if (logs.isEmpty) {
                  return Text('Henüz puan değişikliği kaydı yok.', style: TextStyle(fontSize: 12.5, color: muted));
                }
                return Column(
                  children: [
                    for (final log in logs.take(6))
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: Pill(
                          log.delta > 0 ? '+${log.delta}' : '${log.delta}',
                          color: log.delta > 0 ? AppColors.success : AppColors.danger,
                        ),
                        title: Text(
                          '${log.oldScore} → ${log.newScore} • ${log.reason}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            decoration: log.reverted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Text(
                          '${fmtDateTime(log.createdAt)}${log.reverted ? ' • Geri alındı' : ''}',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                        trailing: (log.reverted || log.sourceType == 'revert')
                            ? null
                            : TextButton(
                                onPressed: _busy
                                    ? null
                                    : () async {
                                        setState(() => _busy = true);
                                        try {
                                          final next = await ref.read(coreRepoProvider).adminRevertTrustScoreLog(log.id);
                                          ref.invalidate(userTrustScoreLogsProvider(widget.userId));
                                          ref.invalidate(adminProfilesProvider);
                                          ref.invalidate(profileProvider);
                                          if (!context.mounted) return;
                                          setState(() {
                                            _liveScore = next;
                                            _busy = false;
                                          });
                                          toast(context, 'İşlem geri alındı (Skor: $next/100).');
                                        } catch (e) {
                                          if (!context.mounted) return;
                                          setState(() => _busy = false);
                                          toast(context, errorMessage(e), error: true);
                                        }
                                      },
                                child: const Text('Geri Al'),
                              ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
