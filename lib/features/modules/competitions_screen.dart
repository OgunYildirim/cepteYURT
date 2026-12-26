import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import 'competitions_store.dart';

/// Tek Aktif Etkinlik Odası — Ücretsiz (Kahoot) veya Ücretli Turnuva (IBAN / Elden onay) ve dönemsel takvim.
class CompetitionRoomScreen extends ConsumerWidget {
  const CompetitionRoomScreen({super.key});

  Future<void> _copyText(BuildContext context, String label, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    toast(context, '$label kopyalandı: $text');
  }

  Future<void> _handleJoin(BuildContext context, WidgetRef ref, CompetitionEvent event) async {
    final me = ref.read(meProvider);
    final notifier = ref.read(competitionsProvider.notifier);

    // Ücretsiz ve takma ad gerektirmeyen etkinliklerde (örn. Kahoot) tek tıkla kayıt.
    if (event.isFree && !event.requiresGamerTag) {
      final entry = await notifier.register(
        userId: me.id,
        userName: me.fullName ?? 'Öğrenci',
      );
      if (!context.mounted) return;
      toast(context, 'Katılımın onaylandı! Oda kodun: ${entry.code}');
      return;
    }

    final tagCtrl = TextEditingController();
    var method = PaymentMethod.iban;

    final confirmed = await showModalBottomSheet<({String tag, PaymentMethod method})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    event.isFree ? 'Yarışmaya Katıl' : 'Ön Kayıt Oluştur',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${event.title} • ${event.dateLabel} ${event.timeLabel} (${event.categoryBadge})',
                    style: TextStyle(color: mutedTextColor(ctx), fontSize: 12.5),
                  ),
                  if (event.requiresGamerTag) ...[
                    const SizedBox(height: 16),
                    TextField(
                      controller: tagCtrl,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        labelText: event.gamerTagLabel,
                        hintText: event.gamerTagHint,
                        prefixIcon: const Icon(Icons.sports_esports_outlined),
                      ),
                    ),
                  ],
                  if (!event.isFree) ...[
                    const SizedBox(height: 14),
                    Text(
                      'Ödeme & Onay Yöntemi',
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    _MethodOptionTile(
                      selected: method == PaymentMethod.iban,
                      icon: Icons.account_balance_outlined,
                      title: '1. Yöntem: IBAN / FAST ile Havale',
                      subtitle: 'Başvuru kodunu açıklamaya yaz, banka üzerinden gönder. Yönetici onaylayınca odan açılır.',
                      onTap: () => setSheetState(() => method = PaymentMethod.iban),
                    ),
                    const SizedBox(height: 8),
                    _MethodOptionTile(
                      selected: method == PaymentMethod.cash,
                      icon: Icons.handshake_outlined,
                      title: '2. Yöntem: Yurtta Elden / Temsilci Onayı',
                      subtitle: 'Kontenjanın 24 saat ayrılır. Temsilciye kodu söyleyip elden teslim ettiğinde onaylanır.',
                      onTap: () => setSheetState(() => method = PaymentMethod.cash),
                    ),
                  ],
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () {
                      final tag = tagCtrl.text.trim();
                      if (event.requiresGamerTag && tag.length < 2) {
                        toast(ctx, 'Lütfen oyun kullanıcı adını veya ID’ni gir.', error: true);
                        return;
                      }
                      Navigator.pop(ctx, (tag: tag, method: method));
                    },
                    icon: const Icon(Icons.confirmation_number_outlined),
                    label: Text(event.isFree ? 'Katılımı Onayla' : 'Ön Kayıt & Başvuru Kodu Al'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    tagCtrl.dispose();
    if (confirmed == null) return;
    final entry = await notifier.register(
      userId: me.id,
      userName: me.fullName ?? 'Öğrenci',
      gamerTag: confirmed.tag,
      method: confirmed.method,
    );
    if (!context.mounted) return;
    toast(
      context,
      event.isFree
          ? 'Katılımın onaylandı! Kodun: ${entry.code}'
          : 'Ön kaydın oluşturuldu! Başvuru kodun: ${entry.code}',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final me = ref.watch(meProvider);
    final comp = ref.watch(competitionsProvider);
    final event = comp.activeEvent;
    final muted = mutedTextColor(context);

    final eventEntries = comp.entries.where((e) => e.competitionId == event.id).toList();
    final myEntry = eventEntries.where((e) => e.userId == me.id).firstOrNull;
    final occupiedCount = eventEntries.where((e) => e.status != EntryStatus.rejected).length;
    final fillRatio = event.maxParticipants <= 0 ? 0.0 : (occupiedCount / event.maxParticipants).clamp(0.0, 1.0);
    final accentTint = event.isFree ? AppColors.primary : AppColors.apricot;

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 36),
        children: [
          AuraHeader(
            style: AuraStyle.centerArch,
            seedColor: seedColor,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconButton(
                  tooltip: 'Geri',
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                const Expanded(
                  child: Text(
                    'Yarışma Odası',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 19, color: Colors.white),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.emoji_events_rounded, size: 14, color: Colors.amberAccent),
                    const SizedBox(width: 5),
                    Text(
                      event.categoryBadge,
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ]),
                ),
              ]),
              const Padding(
                padding: EdgeInsets.only(left: 12, top: 6),
                child: Text(
                  'Her 3 haftada tek bir oyun, tek bir oda: admin tarafından canlı güncellenir.',
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 12),

          // 1. AKTİF ETKİNLİK ODASI KARTI
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AuraCard(
              tint: accentTint,
              variant: 0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: event.isFree
                              ? const [AppColors.primary, Color(0xFF0EA5E9)]
                              : const [AppColors.apricot, Color(0xFFF59E0B)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        event.isFree ? Icons.quiz_rounded : Icons.sports_esports_rounded,
                        color: Colors.white,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5),
                            ),
                          ),
                          Pill(event.categoryBadge, color: accentTint),
                        ]),
                        const SizedBox(height: 4),
                        Text(
                          '${event.dateLabel} • Saat: ${event.timeLabel}  |  ${event.formatLabel}',
                          style: TextStyle(fontSize: 12.2, color: muted, fontWeight: FontWeight.w600),
                        ),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 14),

                  // Katılım & Ödül kutuları
                  Row(children: [
                    Expanded(
                      child: _InfoBox(
                        icon: event.isFree ? Icons.card_giftcard_rounded : Icons.payments_outlined,
                        tint: AppColors.primary,
                        label: 'Katılım',
                        value: event.isFree ? 'Ücretsiz' : event.entryFeeLabel,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: _InfoBox(
                        icon: Icons.emoji_events_outlined,
                        tint: AppColors.apricot,
                        label: 'Ödül Dağılımı',
                        value: event.prizeSummary,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),

                  // Kontenjan barı
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Oda Kontenjanı', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: muted)),
                    Text(
                      '$occupiedCount / ${event.maxParticipants} Katılımcı',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: fillRatio,
                      minHeight: 8,
                      backgroundColor: accentTint.withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(accentTint),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Oda kuralları
                  for (final rule in event.rules)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 3),
                          child: Icon(Icons.check_circle_outline_rounded, size: 14, color: AppColors.primary),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(rule, style: TextStyle(fontSize: 12.2, color: muted, height: 1.35)),
                        ),
                      ]),
                    ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // 2. KAYIT DURUMU & ÖDEME / ONAY AKIŞI
          if (comp.loaded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: switch (myEntry?.status) {
                null => AuraCard(
                    tint: accentTint,
                    variant: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(
                          event.isFree ? 'Ücretsiz Katıl ve Ödül Şansı Yakala' : 'Turnuvaya Katılmak İçin Ön Kayıt Oluştur',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          event.isFree
                              ? 'Kahoot yarışması ücretsiz ve ödüllüdür; takma ad girmeden tek dokunuşla yerini ayırtabilirsin.'
                              : 'Oyun kullanıcı adını gir, sana özel başvuru kodunu al. IBAN açıklamasına kodunu yazarak veya yurtta elden ödeyerek kaydını tamamla.',
                          style: TextStyle(fontSize: 12.2, color: muted, height: 1.35),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => _handleJoin(context, ref, event),
                          icon: Icon(event.isFree ? Icons.bolt_rounded : Icons.how_to_reg_rounded),
                          label: Text(event.isFree ? 'Ücretsiz Katıl' : 'Ön Kayıt Yap'),
                        ),
                      ]),
                    ),
                  ),
                EntryStatus.pending => _PendingEntryCard(
                    entry: myEntry!,
                    event: event,
                    onCopyCode: () => _copyText(context, 'Başvuru kodu', myEntry.code),
                    onCopyIban: () => _copyText(context, 'IBAN', event.iban),
                    onMarkPaid: () => ref.read(competitionsProvider.notifier).markPaid(myEntry.id),
                    onCancel: () => ref.read(competitionsProvider.notifier).cancelEntry(myEntry.id),
                  ),
                EntryStatus.approved => _ApprovedEntryCard(
                    entry: myEntry!,
                    event: event,
                    onCancel: event.isFree ? () => ref.read(competitionsProvider.notifier).cancelEntry(myEntry.id) : null,
                  ),
                EntryStatus.rejected => AuraCard(
                    tint: AppColors.danger,
                    variant: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          const Icon(Icons.cancel_outlined, color: AppColors.danger),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text('Ön Kayıt Onaylanmadı', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                          ),
                          Pill(myEntry!.code, color: AppColors.danger),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          'Ödeme doğrulaması tamamlanamadığı için başvurun iptal edildi. Dilersen yeniden ön kayıt oluşturabilirsin.',
                          style: TextStyle(fontSize: 12.2, color: muted),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton(
                          onPressed: () => _handleJoin(context, ref, event),
                          child: const Text('Yeniden Ön Kayıt Yap'),
                        ),
                      ]),
                    ),
                  ),
              },
            ),

          // 3. YÖNETİCİ / TEMSİLCİ ONAY PANELİ (Personel & Admin görür)
          if (me.isStaff) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AuraCard(
                tint: AppColors.info,
                variant: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.verified_user_outlined, color: AppColors.info, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Temsilci / Yönetici Onay Paneli',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                        ),
                      ),
                      Pill('${eventEntries.length} Başvuru', color: AppColors.info),
                    ]),
                    const SizedBox(height: 6),
                    Text(
                      'IBAN açıklaması veya elden teslim edilen başvuru kodunu eşleştirip tek tıkla onayla.',
                      style: TextStyle(fontSize: 12, color: muted),
                    ),
                    const SizedBox(height: 10),
                    if (eventEntries.isEmpty)
                      Text('Henüz bekleyen veya kayıtlı başvuru yok.', style: TextStyle(fontSize: 12.5, color: muted))
                    else
                      for (final e in eventEntries)
                        Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.4)),
                          ),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Text(e.code, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                                  const SizedBox(width: 8),
                                  Pill(
                                    event.isFree
                                        ? 'Ücretsiz'
                                        : (e.method == PaymentMethod.iban ? 'IBAN' : 'Elden'),
                                    color: e.method == PaymentMethod.iban ? AppColors.info : AppColors.apricot,
                                  ),
                                  if (e.markedPaid && !event.isFree) ...[
                                    const SizedBox(width: 6),
                                    const Pill('Ödedi İşaretli', color: AppColors.primary),
                                  ],
                                ]),
                                const SizedBox(height: 2),
                                Text(
                                  e.gamerTag.isEmpty ? e.userName : '${e.userName} • Oyun ID: ${e.gamerTag}',
                                  style: TextStyle(fontSize: 12, color: muted),
                                ),
                              ]),
                            ),
                            if (e.status == EntryStatus.pending) ...[
                              IconButton(
                                tooltip: 'Onayla',
                                icon: const Icon(Icons.check_circle_rounded, color: AppColors.primary),
                                onPressed: () => ref.read(competitionsProvider.notifier).setEntryStatus(e.id, EntryStatus.approved),
                              ),
                              IconButton(
                                tooltip: 'Reddet',
                                icon: const Icon(Icons.cancel_rounded, color: AppColors.danger),
                                onPressed: () => ref.read(competitionsProvider.notifier).setEntryStatus(e.id, EntryStatus.rejected),
                              ),
                            ] else
                              Pill(
                                e.status == EntryStatus.approved ? 'Onaylı' : 'Reddedildi',
                                color: e.status == EntryStatus.approved ? AppColors.primary : AppColors.danger,
                              ),
                          ]),
                        ),
                  ]),
                ),
              ),
            ),
          ],

          // 4. SIRADAKİ DÖNEM TAKVİMİ
          const SizedBox(height: 18),
          const SectionTitle('Sıradaki Dönem Takvimi', icon: Icons.event_note_outlined),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: AuraCard(
              tint: AppColors.info,
              variant: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(children: [
                  for (var i = 0; i < comp.upcoming.length; i++) ...[
                    if (i > 0) Divider(height: 20, color: Theme.of(context).dividerColor.withValues(alpha: 0.35)),
                    _UpcomingRow(item: comp.upcoming[i]),
                  ],
                ]),
              ),
            ),
          ),

          if (comp.winners.isNotEmpty) ...[
            const SizedBox(height: 18),
            const SectionTitle('Son Yarışma Kazananları', icon: Icons.military_tech_outlined),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AuraCard(
                tint: AppColors.apricot,
                variant: 5,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(children: [
                    for (var i = 0; i < comp.winners.length; i++) ...[
                      if (i > 0) Divider(height: 18, color: Theme.of(context).dividerColor.withValues(alpha: 0.35)),
                      Row(children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: AppColors.apricot.withValues(alpha: 0.16),
                          child: Text(
                            '${comp.winners[i].rank}.',
                            style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.apricot, fontSize: 13),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(comp.winners[i].name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                            if (comp.winners[i].dormName.isNotEmpty)
                              Text(comp.winners[i].dormName, style: TextStyle(fontSize: 11.5, color: muted)),
                          ]),
                        ),
                        Pill(comp.winners[i].reward, color: AppColors.apricot),
                      ]),
                    ],
                  ]),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.icon,
    required this.tint,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color tint;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tint.withValues(alpha: 0.22)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 14, color: tint),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: muted, fontWeight: FontWeight.w600),
            ),
          ),
        ]),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
      ]),
    );
  }
}

class _MethodOptionTile extends StatelessWidget {
  const _MethodOptionTile({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final muted = mutedTextColor(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? primary.withValues(alpha: 0.08) : Colors.transparent,
          border: Border.all(
            color: selected ? primary : Theme.of(context).dividerColor.withValues(alpha: 0.5),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: selected ? primary : muted, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: selected ? primary : null)),
              const SizedBox(height: 3),
              Text(subtitle, style: TextStyle(fontSize: 11.8, color: muted, height: 1.3)),
            ]),
          ),
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? primary : muted,
            size: 20,
          ),
        ]),
      ),
    );
  }
}

class _PendingEntryCard extends StatelessWidget {
  const _PendingEntryCard({
    required this.entry,
    required this.event,
    required this.onCopyCode,
    required this.onCopyIban,
    required this.onMarkPaid,
    required this.onCancel,
  });

  final CompetitionEntry entry;
  final CompetitionEvent event;
  final VoidCallback onCopyCode;
  final VoidCallback onCopyIban;
  final VoidCallback onMarkPaid;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return AuraCard(
      tint: AppColors.apricot,
      variant: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.hourglass_top_rounded, color: AppColors.apricot),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Ön Kayıt Alındı • Onay Bekliyor',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
              ),
            ),
            const Pill('Bekliyor', color: AppColors.apricot),
          ]),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.apricot.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.apricot.withValues(alpha: 0.35)),
            ),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    entry.gamerTag.isEmpty ? 'Başvuru Kodun' : 'Başvuru Kodun (Oyun ID: ${entry.gamerTag})',
                    style: TextStyle(fontSize: 11.5, color: muted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    entry.code,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                  ),
                ]),
              ),
              TextButton.icon(
                onPressed: onCopyCode,
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Kopyala'),
              ),
            ]),
          ),
          const SizedBox(height: 12),

          if (entry.method == PaymentMethod.iban) ...[
            Text('IBAN / FAST Ödeme Bilgileri', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: muted)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Theme.of(context).dividerColor.withValues(alpha: 0.45)),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Alıcı: ${event.ibanHolder}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                const SizedBox(height: 4),
                Row(children: [
                  Expanded(
                    child: Text(event.iban, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  ),
                  IconButton(
                    tooltip: 'IBAN Kopyala',
                    onPressed: onCopyIban,
                    icon: const Icon(Icons.copy_rounded, size: 18),
                  ),
                ]),
                const SizedBox(height: 4),
                Text(
                  'Açıklamaya mutlaka "${entry.code}" yazın. Ödeme kontrol edilince kaydın "Kayıt Onaylandı ✓" olur.',
                  style: TextStyle(fontSize: 12, color: muted, height: 1.35),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: entry.markedPaid ? null : onMarkPaid,
                  icon: Icon(entry.markedPaid ? Icons.check_rounded : Icons.send_rounded, size: 18),
                  label: Text(entry.markedPaid ? 'Ödeme Bildirildi' : 'Ödemeyi Gönderdim'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onCancel,
                child: const Text('İptal'),
              ),
            ]),
          ] else ...[
            Text(
              '2. Yöntem: Yurtta Elden / Temsilci Onayı\nKontenjanın 24 saat senin için ayrıldı. Yurt temsilcisine "${entry.code}" kodunu söyleyerek ödemeyi teslim ettiğinde kaydın onaylanacaktır.',
              style: TextStyle(fontSize: 12.5, color: muted, height: 1.4),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: onCancel,
                child: const Text('Ön Kaydı İptal Et'),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _ApprovedEntryCard extends StatelessWidget {
  const _ApprovedEntryCard({required this.entry, required this.event, this.onCancel});

  final CompetitionEntry entry;
  final CompetitionEvent event;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return AuraCard(
      tint: AppColors.primary,
      variant: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.verified_rounded, color: AppColors.primary, size: 24),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Kayıt Onaylandı ✓',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: AppColors.primary),
              ),
            ),
            Pill(entry.code, color: AppColors.primary),
          ]),
          if (entry.gamerTag.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Oyun İçi Adın: ${entry.gamerTag}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.vpn_key_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  event.roomCodeVisible && event.roomCode.isNotEmpty
                      ? 'Oda PIN: ${event.roomCode}'
                      : 'Oda PIN’i etkinlik saatinde (${event.timeLabel}) burada otomatik açılır.',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: muted),
                ),
              ),
            ]),
          ),
          if (onCancel != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: onCancel, child: const Text('Kaydı İptal Et')),
            ),
          ],
        ]),
      ),
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.item});

  final UpcomingCompetition item;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    final tint = item.isFree ? AppColors.primary : AppColors.apricot;
    return Row(children: [
      Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(color: tint.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
        child: Icon(
          item.isFree ? Icons.quiz_outlined : Icons.sports_esports_outlined,
          color: tint,
          size: 20,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
            const SizedBox(width: 6),
            Pill(item.badge, color: tint),
          ]),
          const SizedBox(height: 3),
          Text('${item.dateLabel} • ${item.detail}', style: TextStyle(fontSize: 11.8, color: muted)),
        ]),
      ),
    ]);
  }
}
