import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import 'arena_ui.dart';
import 'competitions_store.dart';
import 'efootball_screens.dart';
import 'efootball_store.dart';

/// Yarışma Arenası: tüm aktif ve yakındaki turnuvaların vitrin ekranı.
class CompetitionsScreen extends ConsumerWidget {
  const CompetitionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ef = ref.watch(efootballProvider);
    final comp = ref.watch(competitionsProvider);
    final me = ref.watch(meProvider);
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final muted = mutedTextColor(context);

    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          AuraHeader(
            style: AuraStyle.centerArch,
            seedColor: seedColor,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                IconButton(
                  tooltip: 'Geri',
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  onPressed: () => Navigator.maybePop(context),
                ),
                const Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      'YARIŞMA ARENASI',
                      style: TextStyle(fontWeight: FontWeight.w900, fontSize: 19, letterSpacing: 1.1, color: Colors.white),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Turnuvaya katıl • Rakiplerini ele • Kupayı kaldır',
                      style: TextStyle(fontSize: 11.5, color: Colors.white70),
                    ),
                  ]),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.65), width: 1.4),
                  ),
                  child: const Icon(Icons.emoji_events_rounded, color: Colors.amberAccent, size: 24),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 14),
          _SectionLabel('AKTİF TURNUVALAR', color: seedColor),
          _ArenaCard(
            icon: Icons.sports_soccer_rounded,
            logoAsset: 'assets/images/efootball_logo.png',
            colors: const [Color(0xFF00E5FF), Color(0xFFFF2E93)],
            efootballTheme: true,
            title: ef.title,
            isFree: ef.isFree,
            feeLabel: ef.entryFeeLabel,
            format: 'ELEME USULÜ • 1v1',
            prize: ef.prizeSummary,
            count: ef.players.length,
            capacity: ef.capacity,
            footnote: ef.started
                ? 'Eşleşmeler başladı • Eleme ağacı herkese açık'
                : 'Kontenjan dolunca eşleşmeler başlayacaktır.',
            joined: ef.isRegistered(me.id),
            onInfo: () => showEfRules(context),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EfootballTournamentScreen())),
          ),
          if (comp.upcoming.isNotEmpty) ...[
            const SizedBox(height: 6),
            _SectionLabel('YAKINDA', color: seedColor),
            for (final u in comp.upcoming)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: ArenaPanel(
                  padding: const EdgeInsets.all(14),
                  child: Row(children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.lock_clock_rounded, color: muted),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(u.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                        const SizedBox(height: 2),
                        Text(u.detail, style: TextStyle(fontSize: 12, color: muted)),
                      ]),
                    ),
                    ArenaTag(u.isFree ? 'ÜCRETSİZ' : 'ÜCRETLİ', color: u.isFree ? AppColors.success : AppColors.apricot),
                  ]),
                ),
              ),
          ],
          const SizedBox(height: 28),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text, {this.color = AppColors.primary});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
        child: Row(children: [
          Container(width: 4, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12.5, letterSpacing: 1.2, color: color)),
        ]),
      );
}

class _ArenaCard extends StatelessWidget {
  const _ArenaCard({
    required this.icon,
    this.logoAsset,
    required this.colors,
    this.efootballTheme = false,
    required this.title,
    required this.isFree,
    required this.feeLabel,
    required this.format,
    required this.prize,
    required this.count,
    required this.capacity,
    required this.footnote,
    required this.joined,
    required this.onTap,
    required this.onInfo,
  });

  final IconData icon;
  final String? logoAsset;
  final List<Color> colors;
  final bool efootballTheme;
  final String title, feeLabel, format, prize, footnote;
  final bool isFree, joined;
  final int count, capacity;
  final VoidCallback onTap, onInfo;

  @override
  Widget build(BuildContext context) {
    final ratio = capacity <= 0 ? 0.0 : (count / capacity).clamp(0.0, 1.0);
    final full = capacity > 0 && count >= capacity;
    final muted = efootballTheme ? Colors.white.withValues(alpha: 0.72) : mutedTextColor(context);
    final primaryAccent = efootballTheme ? const Color(0xFF00E5FF) : colors.first;
    final prizeAccent = efootballTheme ? Colors.amberAccent : AppColors.apricot;

    final cardBody = Stack(children: [
            if (efootballTheme) ...[
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF060A4F), Color(0xFF0D189E), Color(0xFF070C5C)],
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -28,
                top: -28,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [const Color(0xFFFF2E93).withValues(alpha: 0.34), Colors.transparent],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                bottom: -36,
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [const Color(0xFF00E5FF).withValues(alpha: 0.24), Colors.transparent],
                    ),
                  ),
                ),
              ),
            ],
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 6,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: colors, begin: Alignment.topCenter, end: Alignment.bottomCenter),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [BoxShadow(color: primaryAccent.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 3))],
                    ),
                    child: logoAsset != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              logoAsset!,
                              width: 54,
                              height: 54,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(icon, color: Colors.white, size: 30),
                            ),
                          )
                        : Icon(icon, color: Colors.white, size: 30),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          height: 1.2,
                          color: efootballTheme ? Colors.white : null,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        ArenaTag(
                          isFree ? 'ÜCRETSİZ' : 'ÜCRETLİ • $feeLabel',
                          color: isFree
                              ? (efootballTheme ? const Color(0xFF00E5FF) : AppColors.success)
                              : prizeAccent,
                          icon: isFree ? Icons.card_giftcard_rounded : Icons.payments_rounded,
                        ),
                        ArenaTag(format, color: efootballTheme ? const Color(0xFFFF79C6) : muted),
                      ]),
                    ]),
                  ),
                  IconButton(
                    tooltip: 'Kurallar',
                    visualDensity: VisualDensity.compact,
                    onPressed: onInfo,
                    icon: Icon(Icons.info_outline_rounded, color: prizeAccent, size: 22),
                  ),
                ]),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: prizeAccent.withValues(alpha: efootballTheme ? 0.14 : 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: prizeAccent.withValues(alpha: efootballTheme ? 0.38 : 0.25)),
                  ),
                  child: Row(children: [
                    Icon(Icons.emoji_events_rounded, color: prizeAccent, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        prize,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: prizeAccent),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('$count', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: primaryAccent, height: 1)),
                  Text(' / $capacity', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: muted)),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text('KATILIMCI', style: TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  ),
                  const Spacer(),
                  if (full) const ArenaTag('KONTENJAN DOLDU', color: AppColors.danger),
                ]),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: primaryAccent.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation(primaryAccent),
                  ),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Icon(Icons.hourglass_bottom_rounded, size: 13, color: muted),
                  const SizedBox(width: 5),
                  Expanded(child: Text(footnote, style: TextStyle(fontSize: 11.5, color: muted))),
                ]),
                const SizedBox(height: 10),
                Row(children: [
                  if (joined)
                    ArenaTag('BAŞVURDUN', color: primaryAccent, icon: Icons.check_circle_rounded)
                  else
                    const SizedBox.shrink(),
                  const Spacer(),
                  Text(joined ? 'DETAYLAR' : 'DETAY & BAŞVURU', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11.5, letterSpacing: 0.8, color: primaryAccent)),
                  Icon(Icons.chevron_right_rounded, color: primaryAccent, size: 22),
                ]),
              ]),
            ),
          ]);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: ArenaPanel(
        onTap: onTap,
        padding: EdgeInsets.zero,
        borderColor: primaryAccent.withValues(alpha: efootballTheme ? 0.5 : 0.32),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: cardBody,
        ),
      ),
    );
  }
}
