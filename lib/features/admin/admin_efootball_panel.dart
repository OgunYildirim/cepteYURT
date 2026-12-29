import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../modules/efootball_store.dart';
import 'admin_trust_score_sheet.dart';

/// Admin paneli içindeki eFootball Turnuva Yönetim ekranı.
/// Ayarlar, katılımcılar, zıt sonuçlar (itirazlar) ve şikayetleri ayrı sekmelerde sunar.
class AdminEfootballScreen extends ConsumerStatefulWidget {
  const AdminEfootballScreen({super.key});

  @override
  ConsumerState<AdminEfootballScreen> createState() => _AdminEfootballScreenState();
}

class _AdminEfootballScreenState extends ConsumerState<AdminEfootballScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _subtitleCtrl;
  late final TextEditingController _feeCtrl;
  late final TextEditingController _capacityCtrl;
  late final TextEditingController _prize1Ctrl;
  late final TextEditingController _prize2Ctrl;
  late final TextEditingController _prize3Ctrl;

  late bool _isFree;
  late int _prizePlaces;
  String _participantQuery = '';

  @override
  void initState() {
    super.initState();
    final t = ref.read(efootballProvider);
    _titleCtrl = TextEditingController(text: t.title);
    _subtitleCtrl = TextEditingController(text: t.subtitle);
    _feeCtrl = TextEditingController(text: t.isFree ? '' : t.entryFeeLabel);
    _capacityCtrl = TextEditingController(text: '${t.capacity}');
    _prize1Ctrl = TextEditingController(text: t.prize1);
    _prize2Ctrl = TextEditingController(text: t.prize2);
    _prize3Ctrl = TextEditingController(text: t.prize3);
    _isFree = t.isFree;
    _prizePlaces = t.prizePlaces.clamp(1, 3);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    _feeCtrl.dispose();
    _capacityCtrl.dispose();
    _prize1Ctrl.dispose();
    _prize2Ctrl.dispose();
    _prize3Ctrl.dispose();
    super.dispose();
  }

  Future<void> _openTrustPenaltyForPlayer({
    required String userId,
    required String userName,
    required String sourceType,
    required String sourceId,
    required String defaultReason,
  }) async {
    final profiles = ref.read(adminProfilesProvider).value ?? const <Profile>[];
    final currentScore = profiles.where((p) => p.id == userId).map((p) => p.trustScore).firstOrNull ?? 100;
    await showAdminTrustScoreSheet(
      context,
      ref,
      userId: userId,
      userName: userName,
      currentScore: currentScore,
      sourceType: sourceType,
      sourceId: sourceId,
      defaultReason: defaultReason,
    );
  }

  void _toast(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? AppColors.danger : AppColors.primary,
      ),
    );
  }

  void _saveSettings() {
    final cap = int.tryParse(_capacityCtrl.text.trim());
    if (cap == null || cap < 2 || cap > 256) {
      _toast('Kontenjan 2 ile 256 arasında bir sayı olmalıdır.', isError: true);
      return;
    }
    if (!_isFree && _feeCtrl.text.trim().isEmpty) {
      _toast('Ücretli turnuva için katılım ücreti giriniz.', isError: true);
      return;
    }
    if (_prize1Ctrl.text.trim().isEmpty) {
      _toast('1. sıra ödülünü boş bırakamazsınız.', isError: true);
      return;
    }
    ref.read(efootballProvider.notifier).updateSettings(
          title: _titleCtrl.text.trim().isEmpty ? null : _titleCtrl.text.trim(),
          subtitle: _subtitleCtrl.text.trim().isEmpty ? null : _subtitleCtrl.text.trim(),
          isFree: _isFree,
          entryFeeLabel: _isFree ? 'ÜCRETSİZ' : _feeCtrl.text.trim(),
          capacity: cap,
          prizePlaces: _prizePlaces,
          prize1: _prize1Ctrl.text.trim(),
          prize2: _prize2Ctrl.text.trim(),
          prize3: _prize3Ctrl.text.trim(),
        );
    _toast('eFootball turnuva ayarları güncellendi.');
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(efootballProvider);
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final allMatches = t.rounds.expand((r) => r).toList();
    final disputes = allMatches.where((m) => m.dispute && !m.decided).toList();
    final reports = <({EfMatch match, String reporterId, String targetId, String detail})>[];
    for (final m in allMatches) {
      for (final rid in m.reports) {
        final targetId = m.opponentOf(rid) ?? '';
        reports.add((
          match: m,
          reporterId: rid,
          targetId: targetId,
          detail: m.reportDetails[rid] ?? 'Sebep belirtilmedi.',
        ));
      }
    }

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        body: Column(
          children: [
            AuraModuleHeader(
              title: 'eFootball Turnuva Yönetimi',
              style: AuraStyle.centerArch,
              seedColor: seedColor,
            ),
            Material(
              color: Theme.of(context).colorScheme.surface,
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                tabs: [
                  const Tab(text: 'Ayarlar'),
                  Tab(text: 'Katılımcılar (${t.players.length})'),
                  Tab(
                    child: _TabBadgeLabel(
                      label: 'Zıt Sonuçlar',
                      count: disputes.length,
                      color: AppColors.danger,
                    ),
                  ),
                  Tab(
                    child: _TabBadgeLabel(
                      label: 'Şikayetler',
                      count: reports.length,
                      color: AppColors.apricot,
                    ),
                  ),
                  Tab(text: 'Kazananlar (${t.pastChampions.length})'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _buildSettingsTab(t),
                  _buildParticipantsTab(t),
                  _buildDisputesTab(t, disputes),
                  _buildReportsTab(t, reports),
                  _buildChampionsTab(t),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsTab(EfTournament t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _AdminSectionCard(
          title: 'Turnuva Bilgileri & Ücret',
          icon: Icons.tune_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Turnuva Başlığı',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _subtitleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Alt Açıklama',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ücretsiz Turnuva', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  _isFree
                      ? 'Öğrenciler ücret ödemeden katılır.'
                      : 'Katılım ücretli olarak gösterilir.',
                ),
                value: _isFree,
                onChanged: (v) => setState(() => _isFree = v),
              ),
              if (!_isFree) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _feeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Katılım Ücreti (ör. 50 ₺)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _capacityCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Kontenjan (Katılımcı Sayısı)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final cap in const [8, 16, 32, 64])
                    ChoiceChip(
                      label: Text('$cap Kişi'),
                      selected: _capacityCtrl.text.trim() == '$cap',
                      onSelected: (_) => setState(() => _capacityCtrl.text = '$cap'),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _AdminSectionCard(
          title: 'Ödül Dağılımı',
          icon: Icons.emoji_events_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Ödül Verilecek İlk Kaç Derece?',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 1, label: Text('Sadece 1.')),
                  ButtonSegment(value: 2, label: Text('İlk 2')),
                  ButtonSegment(value: 3, label: Text('İlk 3')),
                ],
                selected: {_prizePlaces},
                onSelectionChanged: (s) => setState(() => _prizePlaces = s.first),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _prize1Ctrl,
                decoration: const InputDecoration(
                  labelText: '1. Sıra Ödülü (ör. 2.000 ₺)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (_prizePlaces >= 2) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _prize2Ctrl,
                  decoration: const InputDecoration(
                    labelText: '2. Sıra Ödülü (ör. 1.000 ₺)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              if (_prizePlaces >= 3) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _prize3Ctrl,
                  decoration: const InputDecoration(
                    labelText: '3. Sıra Ödülü (ör. 500 ₺)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.save_rounded),
                label: const Text('Ayarları Kaydet'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _AdminSectionCard(
          title: 'Turnuva Akışı',
          icon: Icons.account_tree_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.started
                    ? 'Durum: Eşleşmeler Başladı (${t.players.length}/${t.capacity})'
                    : 'Durum: Kayıtlar Açık (${t.players.length}/${t.capacity})',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (!t.started) ...[
                FilledButton.tonalIcon(
                  onPressed: t.players.length < 2
                      ? null
                      : () {
                          final err = ref.read(efootballProvider.notifier).startBracket();
                          _toast(err ?? '1. Tur eşleşmeleri başlatıldı (Maç günü: yarın).', isError: err != null);
                        },
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text('Mevcut Katılımcılarla Başlat (${t.players.length}/${t.capacity})'),
                ),
                const SizedBox(height: 8),
              ] else ...[
                for (var r = 0; r < t.rounds.length; r++)
                  if (t.isRoundStarted(r))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '• ${t.roundName(r)}: ${efDateLabel(t.matchDay(r))}',
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                if (t.nextPendingRound() case final nextR?) ...[
                  const SizedBox(height: 8),
                  Builder(builder: (context) {
                    final ready = t.canStartRound(nextR);
                    final now = DateTime.now();
                    final today = DateTime(now.year, now.month, now.day);
                    final tomorrow = today.add(const Duration(days: 1));
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton.icon(
                          onPressed: !ready
                              ? null
                              : () async {
                                  final chosen = await showDialog<DateTime>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text('${t.roundName(nextR)} Turunu Başlat'),
                                      content: Text(
                                        '${t.roundName(nextR)} maçları hangi gün oynansın? (00:00 sonrası aynı gün önerilir)',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: const Text('Vazgeç'),
                                        ),
                                        OutlinedButton(
                                          onPressed: () => Navigator.pop(ctx, tomorrow),
                                          child: Text('Yarın (${efDateLabel(tomorrow)})'),
                                        ),
                                        FilledButton(
                                          onPressed: () => Navigator.pop(ctx, today),
                                          child: Text('Bugün (${efDateLabel(today)})'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (chosen == null) return;
                                  final err = ref.read(efootballProvider.notifier).startNextRound(nextR, day: chosen);
                                  _toast(
                                    err ?? '${t.roundName(nextR)} başlatıldı ve oyunculara bildirim gönderildi.',
                                    isError: err != null,
                                  );
                                },
                          icon: const Icon(Icons.play_circle_outline_rounded),
                          label: Text('${t.roundName(nextR)} Turunu Başlat'),
                        ),
                        if (!ready)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Önce ${t.roundName(nextR - 1)} turundaki tüm maçlar ve itirazlar sonuçlanmalıdır.',
                              style: const TextStyle(fontSize: 11.5, color: AppColors.apricot, fontWeight: FontWeight.w600),
                            ),
                          ),
                      ],
                    );
                  }),
                  const SizedBox(height: 8),
                ],
              ],
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Turnuvayı Sıfırla'),
                      content: const Text(
                        'Tüm katılımcılar, eşleşmeler, zıt sonuçlar ve şikayetler temizlenecek. Emin misiniz?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Vazgeç'),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                          onPressed: () => Navigator.pop(ctx, true),
                          child: const Text('Sıfırla'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) {
                    ref.read(efootballProvider.notifier).resetTournament();
                    _toast('Turnuva sıfırlandı.');
                  }
                },
                icon: const Icon(Icons.restart_alt_rounded),
                label: const Text('Turnuvayı Sıfırla'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantsTab(EfTournament t) {
    final q = _participantQuery.trim().toLowerCase();
    final filtered = t.players.where((p) {
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) || p.gamerTag.toLowerCase().contains(q);
    }).toList();

    final eliminated = <String>{};
    for (final m in t.rounds.expand((r) => r)) {
      if (!m.decided) continue;
      if (m.homeId != null && m.homeId != kEfBye && m.winnerId != m.homeId) {
        eliminated.add(m.homeId!);
      }
      if (m.awayId != null && m.awayId != kEfBye && m.winnerId != m.awayId) {
        eliminated.add(m.awayId!);
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Ad veya eFootball kullanıcı adı ara...',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onChanged: (v) => setState(() => _participantQuery = v),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('Kayıtlı katılımcı bulunamadı.'))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final p = filtered[index];
                    final isChamp = t.championId == p.userId;
                    final isOut = eliminated.contains(p.userId);
                    final statusLabel = isChamp ? 'Şampiyon' : (isOut ? 'Elendi' : 'Aktif');
                    final statusColor = isChamp
                        ? AppColors.apricot
                        : (isOut ? AppColors.danger : AppColors.primary);
                    return Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: statusColor.withValues(alpha: 0.15),
                          foregroundColor: statusColor,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text('eFootball: ${p.gamerTag}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                            if (!t.started) ...[
                              const SizedBox(width: 2),
                              IconButton(
                                tooltip: 'Güven Skoru İşlemi',
                                icon: const Icon(Icons.shield_outlined, size: 19, color: AppColors.apricot),
                                onPressed: () {
                                  final prof = ref.read(adminProfilesProvider).value?.where((u) => u.id == p.userId).firstOrNull;
                                  showAdminTrustScoreSheet(
                                    context,
                                    ref,
                                    userId: p.userId,
                                    userName: p.name,
                                    currentScore: prof?.trustScore ?? 100,
                                    sourceType: 'efootball_participant',
                                    sourceId: p.userId,
                                    defaultReason: 'eFootball sahte/uygunsuz kullanıcı adı (${p.gamerTag})',
                                  );
                                },
                              ),
                              IconButton(
                                tooltip: 'Katılımcıyı Çıkar',
                                icon: const Icon(Icons.person_remove_outlined, color: AppColors.danger),
                                onPressed: () {
                                  final err = ref.read(efootballProvider.notifier).removePlayer(p.userId);
                                  _toast(err ?? '${p.name} turnuvadan çıkarıldı.', isError: err != null);
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildChampionsTab(EfTournament t) {
    if (t.pastChampions.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Henüz tamamlanan turnuva şampiyonu yok. Final maçı sonuçlandığında 1. olan oyuncu burada listelenir.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: t.pastChampions.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final c = t.pastChampions[i];
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.apricot.withValues(alpha: 0.16),
              child: const Text('🥇', style: TextStyle(fontSize: 18)),
            ),
            title: Text(
              c.gamerTag.isNotEmpty ? '@${c.gamerTag}' : c.name,
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
            subtitle: Text(
              '${c.tournamentTitle} • ${c.name} • ${efDateLabel(c.finishedAt)}',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: IconButton(
              tooltip: 'Kaydı Sil',
              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
              onPressed: () {
                ref.read(efootballProvider.notifier).removePastChampion(c.id);
                _toast('Kazanan kaydı silindi.');
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildDisputesTab(EfTournament t, List<EfMatch> disputes) {
    if (disputes.isEmpty) {
      return const Center(
        child: Text('Bekleyen zıt sonuç / itiraz bulunmuyor.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: disputes.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final m = disputes[i];
        final home = t.player(m.homeId);
        final away = t.player(m.awayId);
        final homeVote = m.votes[m.homeId];
        final awayVote = m.votes[m.awayId];
        String voteText(String? votedId) {
          if (votedId == null) return 'Oy vermedi';
          final p = t.player(votedId);
          return p != null ? '${p.name} kazandı' : votedId;
        }

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${t.roundName(m.round)} • Maç #${m.index + 1} • ${efDateLabel(t.matchDay(m.round))}',
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'SS: ${m.evidence.length}/2',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _PlayerVoteRow(
                  role: 'Ev Sahibi',
                  name: home?.name ?? '—',
                  gamerTag: home?.gamerTag ?? '—',
                  vote: voteText(homeVote),
                  hasEvidence: m.homeId != null && m.evidence.contains(m.homeId),
                  evidenceUrl: m.homeId != null ? m.evidenceUrls[m.homeId] : null,
                ),
                const Divider(height: 16),
                _PlayerVoteRow(
                  role: 'Misafir',
                  name: away?.name ?? '—',
                  gamerTag: away?.gamerTag ?? '—',
                  vote: voteText(awayVote),
                  hasEvidence: m.awayId != null && m.evidence.contains(m.awayId),
                  evidenceUrl: m.awayId != null ? m.evidenceUrls[m.awayId] : null,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (m.homeId != null)
                      FilledButton.tonal(
                        onPressed: () {
                          final err = ref.read(efootballProvider.notifier).staffResolve(m.id, m.homeId!);
                          _toast(err ?? '${home?.name ?? 'Ev sahibi'} galip ilan edildi.', isError: err != null);
                        },
                        child: Text('${home?.name ?? 'Ev Sahibi'} Kazandı'),
                      ),
                    if (m.awayId != null)
                      FilledButton.tonal(
                        onPressed: () {
                          final err = ref.read(efootballProvider.notifier).staffResolve(m.id, m.awayId!);
                          _toast(err ?? '${away?.name ?? 'Misafir'} galip ilan edildi.', isError: err != null);
                        },
                        child: Text('${away?.name ?? 'Misafir'} Kazandı'),
                      ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                      onPressed: () {
                        final err = ref.read(efootballProvider.notifier).staffResolve(m.id, kEfBye);
                        _toast(err ?? 'Her iki oyuncu da elendi.', isError: err != null);
                      },
                      child: const Text('İkisi de Elendi'),
                    ),
                    if (m.homeId != null)
                      OutlinedButton.icon(
                        onPressed: () => _openTrustPenaltyForPlayer(
                          userId: m.homeId!,
                          userName: home?.name ?? 'Ev Sahibi',
                          sourceType: 'efootball_dispute',
                          sourceId: m.id,
                          defaultReason: 'eFootball zıt sonuç ihlali (Maç #${m.index + 1})',
                        ),
                        icon: const Icon(Icons.gavel_rounded, size: 16),
                        label: Text('Puan: ${home?.name ?? 'Ev Sahibi'}'),
                      ),
                    if (m.awayId != null)
                      OutlinedButton.icon(
                        onPressed: () => _openTrustPenaltyForPlayer(
                          userId: m.awayId!,
                          userName: away?.name ?? 'Misafir',
                          sourceType: 'efootball_dispute',
                          sourceId: m.id,
                          defaultReason: 'eFootball zıt sonuç ihlali (Maç #${m.index + 1})',
                        ),
                        icon: const Icon(Icons.gavel_rounded, size: 16),
                        label: Text('Puan: ${away?.name ?? 'Misafir'}'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReportsTab(
    EfTournament t,
    List<({EfMatch match, String reporterId, String targetId, String detail})> reports,
  ) {
    if (reports.isEmpty) {
      return const Center(
        child: Text('Bekleyen şikayet kaydı bulunmuyor.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final item = reports[i];
        final m = item.match;
        final reporter = t.player(item.reporterId);
        final target = t.player(item.targetId);

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.apricot.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${t.roundName(m.round)} • Maç #${m.index + 1} • ${efDateLabel(t.matchDay(m.round))}',
                        style: const TextStyle(
                          color: AppColors.apricot,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (m.decided)
                      const Text(
                        'Maç Sonuçlandı',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Şikayet Eden: ${reporter?.name ?? item.reporterId} (@${reporter?.gamerTag ?? '—'})',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  'Şikayet Edilen: ${target?.name ?? item.targetId} (@${target?.gamerTag ?? '—'})',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.danger),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.detail,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                if (m.reportEvidenceUrls[item.reporterId] != null) ...[
                  const SizedBox(height: 10),
                  _AdminEvidenceThumb(
                    label: 'Şikayet Kanıtı (SS)',
                    url: m.reportEvidenceUrls[item.reporterId]!,
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!m.decided && m.homeId != null && m.awayId != null) ...[
                      FilledButton.tonal(
                        onPressed: () {
                          final err = ref.read(efootballProvider.notifier).staffResolve(m.id, item.reporterId);
                          _toast(err ?? '${reporter?.name ?? 'Şikayet eden'} galip ilan edildi.', isError: err != null);
                        },
                        child: Text('${reporter?.name ?? 'Şikayet Eden'} Kazandı'),
                      ),
                      if (item.targetId.isNotEmpty)
                        OutlinedButton(
                          onPressed: () {
                            final err = ref.read(efootballProvider.notifier).staffResolve(m.id, item.targetId);
                            _toast(err ?? '${target?.name ?? 'Rakip'} galip ilan edildi.', isError: err != null);
                          },
                          child: Text('${target?.name ?? 'Rakip'} Kazandı'),
                        ),
                    ],
                    OutlinedButton.icon(
                      onPressed: () {
                        final err = ref.read(efootballProvider.notifier).dismissReport(m.id, item.reporterId);
                        _toast(err ?? 'Şikayet kapatıldı.', isError: err != null);
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                      label: const Text('Şikayeti Kapat'),
                    ),
                    if (item.targetId.isNotEmpty)
                      OutlinedButton.icon(
                        onPressed: () => _openTrustPenaltyForPlayer(
                          userId: item.targetId,
                          userName: target?.name ?? 'Şikayet Edilen',
                          sourceType: 'efootball_report',
                          sourceId: m.id,
                          defaultReason: 'eFootball şikayet ihlali: ${item.detail}',
                        ),
                        icon: const Icon(Icons.gavel_rounded, size: 16),
                        label: const Text('Puan: Şikayet Edilen'),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => _openTrustPenaltyForPlayer(
                        userId: item.reporterId,
                        userName: reporter?.name ?? 'Şikayet Eden',
                        sourceType: 'efootball_false_report',
                        sourceId: m.id,
                        defaultReason: 'Asılsız / kötü niyetli turnuva şikayeti (Maç #${m.index + 1})',
                      ),
                      icon: const Icon(Icons.warning_amber_rounded, size: 16),
                      label: const Text('Puan: Asılsız Şikayetçi'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AdminSectionCard extends StatelessWidget {
  const _AdminSectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _PlayerVoteRow extends StatelessWidget {
  const _PlayerVoteRow({
    required this.role,
    required this.name,
    required this.gamerTag,
    required this.vote,
    required this.hasEvidence,
    this.evidenceUrl,
  });

  final String role;
  final String name;
  final String gamerTag;
  final String vote;
  final bool hasEvidence;
  final String? evidenceUrl;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$role: $name (@$gamerTag)',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text('Bildirim: $vote', style: const TextStyle(fontSize: 12.5)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: (hasEvidence ? AppColors.primary : AppColors.apricot).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                hasEvidence ? 'SS Yüklendi' : 'SS Yok',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: hasEvidence ? AppColors.primary : AppColors.apricot,
                ),
              ),
            ),
          ],
        ),
        if (evidenceUrl != null) ...[
          const SizedBox(height: 8),
          _AdminEvidenceThumb(label: '$role SS Kanıtı', url: evidenceUrl!),
        ],
      ],
    );
  }
}

class _AdminEvidenceThumb extends StatelessWidget {
  const _AdminEvidenceThumb({required this.label, required this.url});

  final String label;
  final String url;

  Widget _buildImage({double? height, BoxFit fit = BoxFit.cover}) {
    if (url.startsWith('data:image/')) {
      return Image.memory(base64Decode(url.split(',').last), height: height, width: double.infinity, fit: fit);
    }
    if (url.startsWith('http')) {
      return Image.network(url, height: height, width: double.infinity, fit: fit, cacheWidth: height == null ? null : 600);
    }
    return Container(
      height: height ?? 90,
      alignment: Alignment.center,
      child: Text(url, style: const TextStyle(fontSize: 11.5)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => showDialog<void>(
        context: context,
        builder: (d) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBar(
                title: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                automaticallyImplyLeading: false,
                actions: [IconButton(onPressed: () => Navigator.pop(d), icon: const Icon(Icons.close))],
              ),
              InteractiveViewer(
                minScale: 1,
                maxScale: 4,
                child: _buildImage(fit: BoxFit.contain),
              ),
            ],
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            _buildImage(height: 110),
            Container(
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.zoom_in_rounded, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text('Büyüt', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TabBadgeLabel extends StatelessWidget {
  const _TabBadgeLabel({
    required this.label,
    required this.count,
    required this.color,
  });

  final String label;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (count == 0) return Text(label);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}
