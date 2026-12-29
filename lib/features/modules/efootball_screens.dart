import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../data/repos.dart';
import '../auth/auth_motion.dart';
import 'arena_ui.dart';
import 'efootball_store.dart';

const _kEfBg = Color(0xFF060A4F);
const _kEfCard = Color(0xFF0B136B);
const _kEfRoyal = Color(0xFF0B22B8);
const _kEfCyan = Color(0xFF00E5FF);
const _kEfMagenta = Color(0xFFFF2E93);

ThemeData _efootballTheme(BuildContext context) {
  final base = ThemeData.dark(useMaterial3: true);
  final whiteText = base.textTheme.apply(bodyColor: Colors.white, displayColor: Colors.white);
  return base.copyWith(
    scaffoldBackgroundColor: _kEfBg,
    cardColor: _kEfCard,
    dividerColor: Colors.white.withValues(alpha: 0.14),
    textTheme: whiteText,
    primaryTextTheme: whiteText,
    colorScheme: base.colorScheme.copyWith(
      primary: _kEfCyan,
      onPrimary: const Color(0xFF04083B),
      secondary: _kEfMagenta,
      surface: _kEfCard,
      onSurface: Colors.white,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _kEfCyan,
        foregroundColor: const Color(0xFF04083B),
        textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: _kEfCyan,
        side: BorderSide(color: _kEfCyan.withValues(alpha: 0.5)),
      ),
    ),
  );
}

Widget _efThemedScope(BuildContext context, Widget child) => Theme(
      data: _efootballTheme(context),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: child,
      ),
    );

void showEfRules(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: _kEfBg,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => _efThemedScope(
      ctx,
      DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (ctx, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          const Row(children: [
            Icon(Icons.gavel_rounded, color: AppColors.apricot),
            SizedBox(width: 10),
            Expanded(
              child: Text('TURNUVA KURALLARI', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: 0.8)),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            'Başvuran her oyuncu bu kuralları kabul etmiş sayılır.',
            style: TextStyle(color: mutedTextColor(ctx), fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          const ArenaRulesList(sections: efootballRuleSections),
        ],
      ),
    ),
    ),
  );
}

/// eFootball turnuvası detay ekranı: Genel • Eşleşmeler (eleme ağacı) • Maçım.
class EfootballTournamentScreen extends ConsumerStatefulWidget {
  const EfootballTournamentScreen({super.key});

  @override
  ConsumerState<EfootballTournamentScreen> createState() => _EfootballTournamentScreenState();
}

class _EfootballTournamentScreenState extends ConsumerState<EfootballTournamentScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 3,
    vsync: this,
    animationDuration: const Duration(milliseconds: 420),
  );
  int _tabIndex = 0;
  bool _showBracketCurtain = false;
  Timer20? _timer;

  bool get _isLiveBinding =>
      !WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (mounted && _tabIndex != _tabs.index) {
        final next = _tabs.index;
        setState(() {
          _tabIndex = next;
          if (next == 1 && _isLiveBinding && !MediaQuery.disableAnimationsOf(context)) {
            _showBracketCurtain = true;
          }
        });
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(efootballProvider.notifier).tick();
    });
    _timer = Timer20(() {
      if (mounted) ref.read(efootballProvider.notifier).tick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  void _msg(String? err, [String? ok]) {
    if (!mounted) return;
    if (err != null) {
      toast(context, err, error: true);
    } else if (ok != null) {
      toast(context, ok);
    }
  }

  Future<void> _openApply() async {
    final me = ref.read(meProvider);
    final tag = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _kEfBg,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => _efThemedScope(
        ctx,
        const _EfApplySheet(),
      ),
    );
    if (tag == null || !mounted) return;
    final err = ref.read(efootballProvider.notifier).register(
          userId: me.id,
          name: me.fullName ?? 'Öğrenci',
          gamerTag: tag,
        );
    _msg(err, 'Başvurun alındı! Kontenjan dolunca eşleşmeler başlayacak.');
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(efootballProvider);
    final me = ref.watch(meProvider);
    final registered = t.isRegistered(me.id);

    final hasActiveMatch = t.currentMatchOf(me.id)?.isPlayable == true;

    return _efThemedScope(
      context,
      Stack(children: [
        Scaffold(
      backgroundColor: _kEfBg,
      body: Column(children: [
        AnimatedBuilder(
          animation: _tabs.animation ?? _tabs,
          builder: (context, _) {
            final animVal = _tabs.animation?.value ?? _tabs.index.toDouble();
            final bracketBlend = (1.0 - (animVal - 1.0).abs()).clamp(0.0, 1.0);
            final activeSeed = Color.lerp(_kEfRoyal, const Color(0xFF041ED6), bracketBlend)!;
            final outerBg = Color.lerp(_kEfBg, const Color(0xFF021094), bracketBlend)!;
            final barBg = Color.lerp(_kEfCard, const Color(0xFF051BBF), bracketBlend)!;
            final barBorder = Color.lerp(
              _kEfCyan.withValues(alpha: 0.34),
              Colors.white.withValues(alpha: 0.28),
              bracketBlend,
            )!;
            final unselectedFg = Colors.white.withValues(alpha: 0.72);
            final pillStart = Color.lerp(const Color(0xFF0099FF), const Color(0xFF1447FF), bracketBlend)!;
            final pillEnd = Color.lerp(_kEfMagenta, _kEfCyan, bracketBlend)!;

            return ColoredBox(
              color: outerBg,
              child: Column(children: [
                AuraHeader(
                  style: AuraStyle.diagonalGlow,
                  seedColor: activeSeed,
                  child: Row(children: [
                    IconButton(
                      tooltip: 'Geri',
                      icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                      onPressed: () => Navigator.maybePop(context),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/images/efootball_logo.png',
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.sports_soccer_rounded, color: Colors.white, size: 24),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          t.title.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15.5, letterSpacing: 0.6, color: Colors.white),
                        ),
                        Text(
                          t.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: 0.82)),
                        ),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'Kurallar',
                      icon: const Icon(Icons.gavel_rounded, color: Colors.amberAccent),
                      onPressed: () => showEfRules(context),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: barBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: barBorder, width: 1.1),
                      boxShadow: [
                        BoxShadow(
                          color: activeSeed.withValues(alpha: 0.14 + 0.16 * bracketBlend),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TabBar(
                      controller: _tabs,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [pillStart, pillEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: pillEnd.withValues(alpha: 0.38),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: unselectedFg,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                      labelStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.45, fontSize: 12),
                      unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.3, fontSize: 11.5),
                      tabs: [
                        const Tab(
                          height: 40,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.emoji_events_outlined, size: 15),
                            SizedBox(width: 5),
                            Flexible(child: Text('GENEL', overflow: TextOverflow.ellipsis)),
                          ]),
                        ),
                        const Tab(
                          height: 40,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.account_tree_rounded, size: 15),
                            SizedBox(width: 5),
                            Flexible(child: Text('EŞLEŞMELER', overflow: TextOverflow.ellipsis)),
                          ]),
                        ),
                        Tab(
                          height: 40,
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.sports_esports_rounded, size: 15),
                            const SizedBox(width: 5),
                            const Flexible(child: Text('MAÇIM', overflow: TextOverflow.ellipsis)),
                            if (hasActiveMatch) ...[
                              const SizedBox(width: 5),
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Colors.amberAccent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ]),
                        ),
                      ],
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 420),
            switchInCurve: const Interval(0.22, 1, curve: Curves.easeOutCubic),
            switchOutCurve: const Interval(0.60, 1, curve: Curves.easeInCubic),
            transitionBuilder: (child, anim) => MotionReveal(
              presence: anim,
              from: Offset(0, child.key == ValueKey(_tabIndex) ? 0.08 : -0.05),
              child: ScaleTransition(
                scale: anim.drive(Tween<double>(begin: 0.97, end: 1)),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey(_tabIndex),
              child: switch (_tabIndex) {
                1 => const _BracketTab(),
                2 => _MyMatchTab(onApply: _openApply),
                _ => _GeneralTab(onMsg: _msg),
              },
            ),
          ),
        ),
      ]),
      bottomNavigationBar: (!registered && !t.started)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _openApply,
                  icon: const Icon(Icons.flag_rounded),
                  label: const Text('BAŞVUR'),
                ),
              ),
            )
          : null,
        ),
        if (_showBracketCurtain)
          Positioned.fill(
            child: _EfootballCurtainOverlay(
              title: 'EŞLEŞMELER',
              subtitle: 'FİNAL YOLU • 1v1 ELEME',
              onFinished: () {
                if (mounted) setState(() => _showBracketCurtain = false);
              },
            ),
          ),
      ]),
    );
  }
}

class _EfApplySheet extends StatefulWidget {
  const _EfApplySheet();

  @override
  State<_EfApplySheet> createState() => _EfApplySheetState();
}

class _EfApplySheetState extends State<_EfApplySheet> {
  final _tagCtrl = TextEditingController();
  bool _accepted = false;

  @override
  void dispose() {
    _tagCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.85,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          children: [
            const Row(children: [
              Icon(Icons.flag_rounded, color: _kEfCyan),
              SizedBox(width: 10),
              Text('TURNUVAYA BAŞVUR', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: 0.8)),
            ]),
            const SizedBox(height: 14),
            ArenaPanel(
              borderColor: _kEfMagenta.withValues(alpha: 0.65),
              padding: const EdgeInsets.all(14),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.warning_amber_rounded, color: _kEfMagenta),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(Arena.rich(
                    context,
                    '!!Turnuva boyunca başka bir kullanıcı adı ile giriş yapamazsınız.!! '
                    'Kullanıcı adınız **eşleştiğiniz rakibe gösterilecektir**.',
                    size: 13,
                  )),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _tagCtrl,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: 'eFootball Kullanıcı Adı',
                hintText: 'Oyundaki kullanıcı adın',
                prefixIcon: const Icon(Icons.sports_esports_rounded, color: _kEfCyan),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: _kEfCyan.withValues(alpha: 0.45)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _kEfCyan, width: 1.8),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const ArenaRulesList(sections: efootballRuleSections),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: _kEfCyan,
              checkColor: _kEfBg,
              value: _accepted,
              onChanged: (v) => setState(() => _accepted = v ?? false),
              title: const Text('Kuralları okudum ve kabul ediyorum', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: !_accepted
                  ? null
                  : () {
                      final tag = _tagCtrl.text.trim();
                      if (tag.length < 3) {
                        toast(context, 'eFootball kullanıcı adını gir (en az 3 karakter).', error: true);
                        return;
                      }
                      Navigator.pop(context, tag);
                    },
              icon: const Icon(Icons.how_to_reg_rounded),
              label: const Text('BAŞVUR'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Ekran kapanınca `Navigator` rotasından bağımsız ekran görüntüsü seçici.
class ImagePickerHelper {
  static Future<PickedImage?> pickImage() async {
    try {
      final list = await pickImages(max: 1);
      return list.isEmpty ? null : list.first;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> uploadEvidence(PickedImage img, {required String tag}) async {
    try {
      if (AppConfig.isConfigured && Supabase.instance.client.auth.currentUser != null) {
        final c = Supabase.instance.client;
        final uid = c.auth.currentUser!.id;
        final path = '$uid/ef_${tag}_${DateTime.now().millisecondsSinceEpoch}.${img.ext}';
        await c.storage.from('post-images').uploadBinary(path, img.bytes);
        return c.storage.from('post-images').getPublicUrl(path);
      }
    } catch (_) {}
    final mime = img.ext == 'png' ? 'image/png' : 'image/jpeg';
    return 'data:$mime;base64,${base64Encode(img.bytes)}';
  }
}

/// 20 sn'de bir tetiklenen zamanlayıcı sarmalayıcısı (dispose'ta iptal edilir).
class Timer20 {
  Timer20(void Function() onTick) {
    _t = Timer.periodic(const Duration(seconds: 20), (_) => onTick());
  }

  late final Timer _t;
  void cancel() => _t.cancel();
}

class _GeneralTab extends ConsumerWidget {
  const _GeneralTab({required this.onMsg});
  final void Function(String? err, [String? ok]) onMsg;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(efootballProvider);
    final me = ref.watch(meProvider);
    final notifier = ref.read(efootballProvider.notifier);
    final mine = t.player(me.id);
    final ratio = t.capacity == 0 ? 0.0 : (t.players.length / t.capacity).clamp(0.0, 1.0);
    final disputes = t.allMatches.where((m) => m.dispute && !m.decided).toList();
    final muted = mutedTextColor(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        ArenaPanel(
          borderColor: AppColors.apricot.withValues(alpha: 0.4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.emoji_events_rounded, color: AppColors.apricot, size: 20),
              SizedBox(width: 8),
              Text('ÖDÜL HAVUZU', style: TextStyle(color: AppColors.apricot, fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 12)),
            ]),
            const SizedBox(height: 8),
            Text(t.prizeSummary, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5, height: 1.35)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ArenaTag(
                t.categoryBadge.toUpperCase(),
                color: t.isFree ? AppColors.success : AppColors.apricot,
                icon: t.isFree ? Icons.card_giftcard_rounded : Icons.payments_rounded,
              ),
              const ArenaTag('ELEME USULÜ', icon: Icons.account_tree_rounded),
              const ArenaTag('1v1', icon: Icons.sports_esports_rounded),
              ArenaTag('20:00 – 00:00', color: muted, icon: Icons.schedule_rounded),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        ArenaPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('${t.players.length}', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: AppColors.primary, height: 1)),
              Text(' / ${t.capacity}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: muted)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('OYUNCU', style: TextStyle(fontSize: 11, color: muted, fontWeight: FontWeight.w800, letterSpacing: 1)),
              ),
            ]),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Icon(t.started ? Icons.flag_circle_rounded : Icons.hourglass_bottom_rounded, size: 16, color: AppColors.apricot),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  t.started
                      ? 'Eşleşmeler başladı. Eleme ağacını "Eşleşmeler" sekmesinde görebilirsin.'
                      : 'Kontenjan dolunca eşleşmeler başlayacaktır.',
                  style: TextStyle(fontSize: 12.5, color: muted),
                ),
              ),
            ]),
          ]),
        ),
        if (mine != null) ...[
          const SizedBox(height: 12),
          ArenaPanel(
            borderColor: AppColors.success.withValues(alpha: 0.5),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [
                Icon(Icons.verified_rounded, color: AppColors.success),
                SizedBox(width: 8),
                Text('BAŞVURUN ALINDI', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w900, letterSpacing: 0.8)),
              ]),
              const SizedBox(height: 8),
              Text.rich(Arena.rich(context, 'Kayıtlı eFootball adın: **${mine.gamerTag}**', size: 13.5)),
              const SizedBox(height: 4),
              Text.rich(Arena.rich(context, 'Turnuva boyunca **yalnızca bu kullanıcı adı** ile oynayabilirsin.', size: 12.5)),
              if (!t.started) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    if (!await confirm(context, 'Başvurunu geri çekmek istiyor musun?', ok: 'Geri Çek')) return;
                    onMsg(notifier.unregister(me.id), 'Başvurun geri çekildi.');
                  },
                  icon: const Icon(Icons.undo_rounded, size: 18),
                  label: const Text('Başvuruyu Geri Çek'),
                ),
              ],
            ]),
          ),
        ],
        const SizedBox(height: 12),
        ArenaPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.priority_high_rounded, color: AppColors.danger, size: 20),
              SizedBox(width: 6),
              Text('KAÇIRMA!', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w900, letterSpacing: 1)),
            ]),
            const SizedBox(height: 10),
            for (final rule in const [
              'Maç saati **20:00 – 00:00** arası; anlaşılamazsa !!23:30!!.',
              'Oda numarası **8 haneli sayı**; **10–15 dk**, moral !!Mükemmel!!, !!Uzatma & Penaltı AÇIK!!.',
              'Sonuç paneli maçtan **10 dk sonra açılır**, **40 dk sonra kapanır**.',
              'İki taraf da seçim yapmazsa !!ikisi de elenir!!.',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(padding: EdgeInsets.only(top: 5, right: 8), child: Icon(Icons.circle, size: 6, color: AppColors.apricot)),
                  Expanded(child: Text.rich(Arena.rich(context, rule))),
                ]),
              ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () => showEfRules(context),
              icon: const Icon(Icons.gavel_rounded, size: 18),
              label: const Text('Tüm Kuralları Gör'),
            ),
          ]),
        ),
        if (me.isStaff && (!t.started || disputes.isNotEmpty)) ...[
          const SizedBox(height: 12),
          ArenaPanel(
            borderColor: AppColors.apricot.withValues(alpha: 0.4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('YÖNETİCİ ARAÇLARI', style: TextStyle(color: AppColors.apricot, fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 12)),
              if (!t.started) ...[
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => onMsg(notifier.startBracket(), 'Eşleşmeler başlatıldı.'),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: Text('Eşleşmeleri Şimdi Başlat (${t.players.length} oyuncu)'),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await notifier.announceTournament();
                    onMsg(null, 'Turnuva bildirimi tüm öğrencilere gönderildi.');
                  },
                  icon: const Icon(Icons.campaign_rounded, size: 18),
                  label: const Text('Yeni Turnuvayı Öğrencilere Bildir'),
                ),
              ],
              if (disputes.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text('İTİRAZLI MAÇLAR', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.8)),
                for (final m in disputes)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${t.player(m.homeId)?.name ?? '?'}  vs  ${t.player(m.awayId)?.name ?? '?'}  •  SS: ${m.evidence.length}/2  •  Şikayet: ${m.reports.length}',
                          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 6),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final id in [m.homeId!, m.awayId!])
                          ActionChip(
                            label: Text('${t.player(id)?.name ?? id} kazandı'),
                            onPressed: () => onMsg(notifier.staffResolve(m.id, id), 'Karar kaydedildi.'),
                          ),
                        ActionChip(
                          label: const Text('İkisi de elendi'),
                          onPressed: () => onMsg(notifier.staffResolve(m.id, kEfBye), 'Karar kaydedildi.'),
                        ),
                      ]),
                    ]),
                  ),
              ],
            ]),
          ),
        ],
        const SizedBox(height: 12),
        ArenaPanel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Row(children: [
              Icon(Icons.emoji_events_rounded, color: AppColors.apricot, size: 20),
              SizedBox(width: 8),
              Text(
                'Daha Önceki Turnuva Kazananları',
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14.5),
              ),
            ]),
            const SizedBox(height: 10),
            if (t.pastChampions.isEmpty)
              Text(
                'Henüz tamamlanan turnuva yok. İlk şampiyon final maçının ardından burada listelenecek.',
                style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
              )
            else
              for (var i = 0; i < t.pastChampions.length; i++) ...[
                if (i > 0) Divider(height: 14, color: subtleBorderColor(context)),
                Row(children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.apricot.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Text('🥇', style: TextStyle(fontSize: 16)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        t.pastChampions[i].gamerTag.isNotEmpty
                            ? '@${t.pastChampions[i].gamerTag}'
                            : t.pastChampions[i].name,
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13.5),
                      ),
                      Text(
                        '${t.pastChampions[i].tournamentTitle} • ${efDateLabel(t.pastChampions[i].finishedAt)}',
                        style: TextStyle(fontSize: 11.5, color: muted),
                      ),
                    ]),
                  ),
                  const ArenaTag('1. Şampiyon', color: AppColors.apricot),
                ]),
              ],
          ]),
        ),
      ],
    );
  }
}

// ======================================================================= Eşleşmeler (eleme ağacı)

class _BracketTab extends ConsumerStatefulWidget {
  const _BracketTab();

  @override
  ConsumerState<_BracketTab> createState() => _BracketTabState();
}

class _BracketTabState extends ConsumerState<_BracketTab> {
  final TransformationController _txCtrl = TransformationController();
  double _lastVw = 0;
  double _lastVh = 0;
  int _lastRoundCount = 0;
  bool _userTransformed = false;

  @override
  void dispose() {
    _txCtrl.dispose();
    super.dispose();
  }

  void _fitToViewport(double vw, double vh, double totalW, double totalH) {
    if (vw <= 0 || vh <= 0) return;
    final fitScale = math.min((vw - 16) / totalW, (vh - 16) / totalH).clamp(0.12, 1.0);
    final dx = math.max(8.0, (vw - totalW * fitScale) / 2);
    final dy = math.max(8.0, (vh - totalH * fitScale) / 2);
    _userTransformed = false;
    _txCtrl.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(fitScale, fitScale, 1, 1);
  }

  EfTournament _buildPreview64(String myId, String myName) {
    final p = EfTournament(
      id: 'preview-64',
      title: 'eFootball Mobile Turnuvası',
      subtitle: '64 Kişilik Önizleme',
      prizeSummary: '',
      isFree: true,
      entryFeeLabel: 'ÜCRETSİZ',
      capacity: 64,
    );
    p.register(userId: myId, name: myName, gamerTag: 'SenEF');
    for (var i = 2; i <= 64; i++) {
      p.register(userId: 'prev_$i', name: 'Oyuncu $i', gamerTag: 'Tag$i');
    }
    for (final m in p.rounds[0]) {
      final w = (m.homeId == myId || m.awayId == myId) ? myId : m.homeId!;
      p.staffResolve(m.id, w);
    }
    for (final m in p.rounds[1]) {
      final w = (m.homeId == myId || m.awayId == myId) ? myId : m.homeId!;
      p.staffResolve(m.id, w);
    }
    for (var i = 0; i < 4; i++) {
      final m = p.rounds[2][i];
      final w = (m.homeId == myId || m.awayId == myId) ? myId : m.awayId!;
      p.staffResolve(m.id, w);
    }
    return p;
  }

  @override
  Widget build(BuildContext context) {
    final liveT = ref.watch(efootballProvider);
    final me = ref.watch(meProvider);
    final isPreview = !liveT.started;
    final t = isPreview ? _buildPreview64(me.id, me.fullName ?? 'Sen') : liveT;

    const cw = 166.0;
    const gap = 30.0;
    const ch = 66.0;
    const slot = 80.0;
    const centerW = 190.0;

    final rounds = t.rounds;
    final sideRounds = rounds.length - 1;
    final halfFirstCount = math.max(1, (rounds.first.length / 2).ceil());
    final h = math.max(360.0, halfFirstCount * slot);
    final totalW = sideRounds == 0
        ? centerW
        : (sideRounds * 2) * (cw + gap) + centerW;
    final finalMatch = rounds.last.first;
    final champion = t.championId != null ? t.player(t.championId) : null;

    Widget headerLabel(String text, {bool isCenter = false}) => Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: isCenter ? 12.5 : 11,
            letterSpacing: 1.1,
            color: isCenter ? Colors.amberAccent : Colors.white.withValues(alpha: 0.85),
          ),
        );

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF021094), Color(0xFF0625E3), Color(0xFF0212A3)],
        ),
      ),
      child: Stack(children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 0.85,
                colors: [
                  const Color(0xFF2855FF).withValues(alpha: 0.35),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.emoji_events_rounded, color: Colors.amberAccent, size: 15),
                  SizedBox(width: 6),
                  Text(
                    'FİKSTÜR',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11.5, letterSpacing: 1.1),
                  ),
                ]),
              ),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _fitToViewport(_lastVw, _lastVh, totalW, h + 44),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
                  ),
                  child: const Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.fit_screen_rounded, color: Colors.white, size: 14),
                    SizedBox(width: 5),
                    Text(
                      'Sığdır',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                  ]),
                ),
              ),
            ]),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final vw = constraints.maxWidth;
                final vh = constraints.maxHeight;
                final totalH = h + 44;
                final fitScale = math.min((vw - 16) / totalW, (vh - 16) / totalH).clamp(0.12, 1.0);
                final sizeChanged = (vw - _lastVw).abs() > 1 || (vh - _lastVh).abs() > 1;
                final roundsChanged = rounds.length != _lastRoundCount;
                _lastVw = vw;
                _lastVh = vh;
                _lastRoundCount = rounds.length;
                if (vw > 0 && vh > 0 && (roundsChanged || (sizeChanged && !_userTransformed))) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _fitToViewport(vw, vh, totalW, totalH);
                  });
                }
                return SizedBox.expand(
                  child: InteractiveViewer(
                    transformationController: _txCtrl,
                    constrained: false,
                    panEnabled: true,
                    scaleEnabled: true,
                    panAxis: PanAxis.free,
                    trackpadScrollCausesScale: true,
                    clipBehavior: Clip.hardEdge,
                    boundaryMargin: EdgeInsets.zero,
                    minScale: fitScale,
                    maxScale: 2.5,
                    onInteractionStart: (_) => _userTransformed = true,
                    child: ColoredBox(
                      color: Colors.transparent,
                      child: SizedBox(
                        width: totalW,
                        height: totalH,
                        child: Column(children: [
                        SizedBox(
                          height: 30,
                          child: Row(children: [
                            for (var r = 0; r < sideRounds; r++) ...[
                              SizedBox(width: cw, child: headerLabel(t.roundName(r))),
                              const SizedBox(width: gap),
                            ],
                            SizedBox(width: centerW, child: headerLabel('FİNAL', isCenter: true)),
                            for (var r = sideRounds - 1; r >= 0; r--) ...[
                              const SizedBox(width: gap),
                              SizedBox(width: cw, child: headerLabel(t.roundName(r))),
                            ],
                          ]),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: h,
                          width: totalW,
                          child: Stack(children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _SymmetricBracketLines(
                                  rounds: rounds,
                                  cw: cw,
                                  gap: gap,
                                  centerW: centerW,
                                  h: h,
                                ),
                              ),
                            ),
                            // Sol Kanat (soldan merkeze)
                            for (var r = 0; r < sideRounds; r++)
                              for (var i = 0; i < rounds[r].length ~/ 2; i++)
                                Positioned(
                                  left: r * (cw + gap),
                                  top: (i + 0.5) * h / (rounds[r].length / 2) - ch / 2,
                                  width: cw,
                                  height: ch,
                                  child: _MatchTile(match: rounds[r][i], t: t, myId: me.id),
                                ),
                            // Sağ Kanat (sağdan merkeze)
                            for (var r = sideRounds - 1; r >= 0; r--)
                              for (var i = rounds[r].length ~/ 2; i < rounds[r].length; i++)
                                Positioned(
                                  left: sideRounds * (cw + gap) +
                                      centerW +
                                      gap +
                                      (sideRounds - 1 - r) * (cw + gap),
                                  top: ((i - rounds[r].length ~/ 2) + 0.5) *
                                          h /
                                          (rounds[r].length / 2) -
                                      ch / 2,
                                  width: cw,
                                  height: ch,
                                  child: _MatchTile(match: rounds[r][i], t: t, myId: me.id),
                                ),
                            // Merkez: FİNAL YOLU + FİNAL Maçı
                            Positioned(
                              left: sideRounds * (cw + gap),
                              top: h / 2 - 122,
                              width: centerW,
                              child: Column(mainAxisSize: MainAxisSize.min, children: [
                                const Text(
                                  'FİNAL\nYOLU',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 28,
                                    height: 0.95,
                                    letterSpacing: 1.5,
                                    shadows: [
                                      Shadow(color: Color(0x88000000), blurRadius: 12, offset: Offset(0, 3)),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: centerW,
                                  height: ch + 6,
                                  child: _MatchTile(match: finalMatch, t: t, myId: me.id, isFinal: true),
                                ),
                                if (champion != null) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.amberAccent,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '🏆 ${champion.name}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFF02119E),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ]),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                  ),
                );
              },
            ),
          ),
        ]),
      ]),
    );
  }
}

class _SymmetricBracketLines extends CustomPainter {
  _SymmetricBracketLines({
    required this.rounds,
    required this.cw,
    required this.gap,
    required this.centerW,
    required this.h,
  });

  final List<List<EfMatch>> rounds;
  final double cw;
  final double gap;
  final double centerW;
  final double h;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7;

    final sideRounds = rounds.length - 1;
    if (sideRounds <= 0) return;

    // Sol kanat bağlantıları
    for (var r = 0; r < sideRounds; r++) {
      final halfN = rounds[r].length ~/ 2;
      final x1 = r * (cw + gap) + cw;
      final x2 = (r + 1) * (cw + gap);
      final mid = x1 + gap / 2;
      if (r < sideRounds - 1) {
        for (var i = 0; i < halfN; i++) {
          final y = (i + 0.5) * h / halfN;
          final ty = ((i ~/ 2) + 0.5) * h / (halfN ~/ 2);
          canvas.drawPath(
            Path()
              ..moveTo(x1, y)
              ..lineTo(mid, y)
              ..lineTo(mid, ty)
              ..lineTo(x2, ty),
            p,
          );
        }
      } else {
        // Yarı final -> Merkez final kartı
        final y = h / 2;
        canvas.drawLine(Offset(x1, y), Offset(x2, y), p);
      }
    }

    // Sağ kanat bağlantıları (sağdan sola merkeze)
    final rightStart = sideRounds * (cw + gap) + centerW + gap;
    for (var r = 0; r < sideRounds; r++) {
      final halfN = rounds[r].length ~/ 2;
      final colIndexFromLeft = sideRounds - 1 - r;
      final cardLeft = rightStart + colIndexFromLeft * (cw + gap);
      final x1 = cardLeft;
      final x2 = cardLeft - gap;
      final mid = x1 - gap / 2;
      if (r < sideRounds - 1) {
        for (var i = 0; i < halfN; i++) {
          final y = (i + 0.5) * h / halfN;
          final ty = ((i ~/ 2) + 0.5) * h / (halfN ~/ 2);
          canvas.drawPath(
            Path()
              ..moveTo(x1, y)
              ..lineTo(mid, y)
              ..lineTo(mid, ty)
              ..lineTo(x2, ty),
            p,
          );
        }
      } else {
        // Sağ yarı final -> Merkez final kartı
        final y = h / 2;
        canvas.drawLine(Offset(x1, y), Offset(x2, y), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SymmetricBracketLines old) => true;
}

class _MatchTile extends StatelessWidget {
  const _MatchTile({
    required this.match,
    required this.t,
    required this.myId,
    this.isFinal = false,
  });

  final EfMatch match;
  final EfTournament t;
  final String myId;
  final bool isFinal;

  String _name(String? id) {
    if (id == null) return '—';
    if (id == kEfBye) return 'BAY';
    return t.player(id)?.name ?? 'Oyuncu';
  }

  Widget _row(BuildContext context, String? id, {required bool isHome}) {
    final win = match.decided && match.winnerId == id && id != null && id != kEfBye;
    final lose = match.decided && !win;
    final isMe = id == myId;
    final baseText = (lose || id == null || id == kEfBye)
        ? Colors.white.withValues(alpha: 0.45)
        : Colors.white;
    final roleColor = isMe
        ? const Color(0xFF021094)
        : (win ? const Color(0xFF69F0AE) : Colors.white.withValues(alpha: 0.72));

    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: isMe
            ? BoxDecoration(
                color: Colors.amberAccent,
                borderRadius: BorderRadius.circular(7),
              )
            : (win
                ? BoxDecoration(
                    color: const Color(0xFF00E676).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(7),
                  )
                : null),
        child: Row(children: [
          Icon(
            isHome ? Icons.home_rounded : Icons.flight_rounded,
            size: 12.5,
            color: roleColor,
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              _name(id),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: win || isMe ? FontWeight.w900 : FontWeight.w700,
                color: isMe
                    ? const Color(0xFF021094)
                    : (win ? const Color(0xFF69F0AE) : baseText),
              ),
            ),
          ),
          if (isMe)
            const Padding(
              padding: EdgeInsets.only(left: 2),
              child: Icon(Icons.star_rounded, size: 13, color: Color(0xFF021094)),
            ),
          if (win)
            Icon(
              Icons.check_circle_rounded,
              size: 13,
              color: isMe ? const Color(0xFF021094) : const Color(0xFF69F0AE),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final involvesMe = match.involves(myId);
    final mine = match.isPlayable && involvesMe;
    final decided = match.decided;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (mine) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => EfootballMatchRoomScreen(matchId: match.id)));
          } else {
            _showInfo(context);
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            color: involvesMe
                ? const Color(0xFF1A45FF)
                : (isFinal ? const Color(0xFF0D30EB) : const Color(0xFF0A24C4)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: involvesMe
                  ? Colors.amberAccent
                  : (isFinal
                      ? Colors.amberAccent.withValues(alpha: 0.78)
                      : (decided
                          ? const Color(0xFF69F0AE).withValues(alpha: 0.5)
                          : Colors.white.withValues(alpha: 0.22))),
              width: involvesMe ? 2.4 : (isFinal ? 1.6 : 1),
            ),
            boxShadow: [
              BoxShadow(
                color: involvesMe
                    ? Colors.amberAccent.withValues(alpha: 0.5)
                    : Colors.black.withValues(alpha: 0.22),
                blurRadius: involvesMe ? 14 : 8,
                spreadRadius: involvesMe ? 1 : 0,
                offset: involvesMe ? Offset.zero : const Offset(0, 3),
              ),
            ],
          ),
          child: Column(children: [
            _row(context, match.homeId, isHome: true),
            Divider(height: 2, color: Colors.white.withValues(alpha: 0.14)),
            _row(context, match.awayId, isHome: false),
          ]),
        ),
      ),
    );
  }

  void _showInfo(BuildContext context) {
    final muted = mutedTextColor(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: _kEfBg,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => _efThemedScope(
        ctx,
        Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.roundName(match.round), style: const TextStyle(color: _kEfCyan, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(height: 10),
          Text('${_name(match.homeId)}  vs  ${_name(match.awayId)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
          const SizedBox(height: 8),
          if (match.agreedAt != null)
            Text('Maç saati: ${efDateLabel(match.agreedAt!)} ${efTimeLabel(match.agreedAt!)}', style: TextStyle(color: muted))
          else if (match.isPlayable)
            Text('Maç saati henüz belirlenmedi • Tur günü: ${efDateLabel(t.matchDay(match.round))}', style: TextStyle(color: muted)),
          if (match.decided) ...[
            const SizedBox(height: 8),
            Text(
              match.winnerId == kEfBye ? 'Sonuç: iki oyuncu da elendi' : 'Kazanan: ${_name(match.winnerId)}',
              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.success),
            ),
            if (match.resultNote.isNotEmpty) Text(match.resultNote, style: TextStyle(color: muted, fontSize: 12.5)),
          ],
        ]),
      ),
      ),
    );
  }
}

// ======================================================================= Maçım

class _MyMatchTab extends ConsumerWidget {
  const _MyMatchTab({required this.onApply});
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(efootballProvider);
    final me = ref.watch(meProvider);
    final registered = t.isRegistered(me.id);
    final muted = mutedTextColor(context);

    Widget info(IconData icon, Color color, String title, String body, {Widget? action}) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ArenaPanel(
              borderColor: color.withValues(alpha: 0.45),
              child: Column(children: [
                Icon(icon, color: color, size: 44),
                const SizedBox(height: 10),
                Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 6),
                Text(body, textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 13)),
                if (action != null) ...[const SizedBox(height: 14), action],
              ]),
            ),
          ],
        );

    if (!registered) {
      return info(
        Icons.flag_rounded,
        AppColors.primary,
        'Henüz bu turnuvada değilsin',
        t.started ? 'Eşleşmeler başladı; başvurular kapandı.' : 'Alttaki Başvur butonundan kullanıcı adını kaydederek katılabilirsin.',
      );
    }
    if (!t.started) {
      return info(
        Icons.hourglass_bottom_rounded,
        AppColors.apricot,
        'Eşleşmeni bekliyorsun',
        'Kontenjan dolunca eşleşmeler başlayacaktır. (${t.players.length}/${t.capacity})',
      );
    }
    if (t.championId == me.id) {
      return info(Icons.emoji_events_rounded, AppColors.apricot, 'ŞAMPİYONSUN! 🏆', 'Tebrikler, turnuvayı kazandın. Ödül için yönetici seninle iletişime geçecek.');
    }
    final current = t.currentMatchOf(me.id);
    if (current == null) {
      final last = t.lastMatchOf(me.id);
      return info(
        Icons.sentiment_dissatisfied_rounded,
        AppColors.danger,
        'Turnuvadan elendin',
        last?.resultNote.isNotEmpty == true ? last!.resultNote : 'Katılımın için teşekkürler, bir sonraki turnuvada görüşürüz!',
        action: last == null
            ? null
            : OutlinedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EfootballMatchRoomScreen(matchId: last.id))),
                child: const Text('Son Maçımı Gör'),
              ),
      );
    }
    final opp = t.player(current.opponentOf(me.id));
    if (!current.isPlayable) {
      return info(
        Icons.hourglass_bottom_rounded,
        AppColors.apricot,
        '${t.roundName(current.round)} • Rakip bekleniyor',
        'Önceki turdaki maçların sonuçlanması bekleniyor.',
      );
    }
    return ListView(padding: const EdgeInsets.all(16), children: [
      ArenaPanel(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EfootballMatchRoomScreen(matchId: current.id))),
        borderColor: AppColors.primary.withValues(alpha: 0.55),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            ArenaTag(t.roundName(current.round), color: AppColors.apricot, icon: Icons.flag_rounded),
            const Spacer(),
            ArenaTag(current.homeId == me.id ? 'EV SAHİBİ' : 'MİSAFİR', color: AppColors.primary),
          ]),
          const SizedBox(height: 14),
          Text('${t.player(me.id)?.name ?? 'Sen'}  vs  ${opp?.name ?? 'Rakip'}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          const SizedBox(height: 6),
          Text(
            current.agreedAt != null
                ? 'Maç saati: ${efDateLabel(current.agreedAt!)} ${efTimeLabel(current.agreedAt!)}'
                : 'Maç saatini ayarla • Tur günü: ${efDateLabel(t.matchDay(current.round))}',
            style: TextStyle(color: muted),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EfootballMatchRoomScreen(matchId: current.id))),
            child: const Text('MAÇ ODASINA GİT'),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.danger,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: const Size(0, 30),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Maçtan Çekil'),
                    content: const Text(
                      'Maçtan çekilirseniz maçı hükmen kaybetmiş sayılırsınız, onaylıyor musunuz?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Vazgeç'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Onayla'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  final err = ref.read(efootballProvider.notifier).withdrawFromMatch(current.id, me.id);
                  if (context.mounted) {
                    toast(context, err ?? 'Maçtan çekildin; rakibin üst tura çıktı.', error: err != null);
                  }
                }
              },
              child: const Text('Maçtan çekil'),
            ),
          ),
        ]),
      ),
    ]);
  }
}

// ======================================================================= Maç Odası

class EfootballMatchRoomScreen extends ConsumerStatefulWidget {
  const EfootballMatchRoomScreen({super.key, required this.matchId});
  final String matchId;
  @override
  ConsumerState<EfootballMatchRoomScreen> createState() => _EfootballMatchRoomScreenState();
}

class _EfootballMatchRoomScreenState extends ConsumerState<EfootballMatchRoomScreen> {
  Timer20? _timer;
  final _roomCtrl = TextEditingController();
  DateTime? _picked;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(efootballProvider.notifier).tick();
    });
    _timer = Timer20(() {
      if (mounted) {
        ref.read(efootballProvider.notifier).tick();
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _roomCtrl.dispose();
    super.dispose();
  }

  void _msg(String? err, [String? ok]) {
    if (!mounted) return;
    if (err != null) {
      toast(context, err, error: true);
    } else if (ok != null) {
      toast(context, ok);
    }
  }

  Future<List<DateTime>?> _pickTimes(EfTournament t, EfMatch m, {required int min, required int max, required String title, required String subtitle}) {
    final selected = <int>{};
    final slots = t.slotsFor(m.round);
    return showModalBottomSheet<List<DateTime>>(
      context: context,
      backgroundColor: _kEfBg,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => _efThemedScope(
        ctx,
        StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: 0.5)),
            const SizedBox(height: 4),
            Text(subtitle, style: TextStyle(color: mutedTextColor(ctx), fontSize: 12.5)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (var i = 0; i < slots.length; i++)
                FilterChip(
                  selected: selected.contains(i),
                  showCheckmark: false,
                  selectedColor: _kEfCyan,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: selected.contains(i) ? Colors.white : Theme.of(ctx).colorScheme.onSurface,
                  ),
                  label: Text(efTimeLabel(slots[i])),
                  onSelected: (v) => setSheet(() {
                    if (v) {
                      if (selected.length < max) selected.add(i);
                    } else {
                      selected.remove(i);
                    }
                  }),
                ),
            ]),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: selected.length < min
                  ? null
                  : () => Navigator.pop(ctx, [for (final i in (selected.toList()..sort())) slots[i]]),
              child: Text('GÖNDER (${selected.length}/$max)'),
            ),
          ]),
        ),
      ),
      ),
    );
  }

  Widget _step(int no, String title, Widget child, {bool locked = false, Color color = AppColors.primary}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: ArenaPanel(
          borderColor: locked ? subtleBorderColor(context) : color.withValues(alpha: 0.4),
          child: Opacity(
            opacity: locked ? 0.55 : 1,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: color,
                  child: Text('$no', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.6, fontSize: 14))),
                if (locked) Icon(Icons.lock_rounded, size: 16, color: mutedTextColor(context)),
              ]),
              const SizedBox(height: 12),
              child,
            ]),
          ),
        ),
      );

  Widget _timeChips(List<DateTime> times, {bool selectable = false}) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final tm in times)
          selectable
              ? ChoiceChip(
                  selected: _picked?.isAtSameMomentAs(tm) ?? false,
                  showCheckmark: false,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: (_picked?.isAtSameMomentAs(tm) ?? false) ? Colors.white : Theme.of(context).colorScheme.onSurface,
                  ),
                  label: Text(efTimeLabel(tm)),
                  onSelected: (_) => setState(() => _picked = tm),
                )
              : ArenaTag(efTimeLabel(tm), icon: Icons.schedule_rounded),
      ]);

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(efootballProvider);
    final me = ref.watch(meProvider);
    final notifier = ref.read(efootballProvider.notifier);
    final m = t.matchById(widget.matchId);
    final muted = mutedTextColor(context);

    if (m == null || !m.isPlayable || !m.involves(me.id)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Maç Odası')),
        body: const Center(child: Text('Bu maça erişimin yok.')),
      );
    }

    final now = DateTime.now();
    final actorId = me.id;
    final oppId = m.opponentOf(actorId)!;
    final isHome = m.homeId == actorId;
    final meP = t.player(actorId);
    final opp = t.player(oppId);
    final agreed = m.agreedAt;
    final openAt = t.voteOpenAt(m);
    final closeAt = t.voteCloseAt(m);
    final voteOpen = agreed != null && !now.isBefore(openAt!) && now.isBefore(closeAt!) && !m.decided;

    // ---- 1. Maç saati
    Widget timeStep;
    if (agreed != null) {
      final primaryAt = m.rematchCount > 0 && m.firstAgreedAt != null ? m.firstAgreedAt! : agreed;
      final secondAt = m.roomCodeAt ?? agreed;
      timeStep = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(efTimeLabel(primaryAt), style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: AppColors.primary, height: 1)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Text(efDateLabel(primaryAt), style: TextStyle(fontSize: 15, color: muted, fontWeight: FontWeight.w800)),
          ),
          if (m.rematchCount > 0) ...[
            const Spacer(),
            ArenaTag(
              '2. Maç Saati: ${efTimeLabel(secondAt)}',
              color: AppColors.apricot,
              icon: Icons.replay_rounded,
            ),
          ],
        ]),
        const SizedBox(height: 8),
        if (m.autoScheduled)
          const ArenaTag('OTOMATİK ATANDI • 23:30', color: AppColors.apricot, icon: Icons.auto_mode_rounded),
        if (!m.decided && now.isBefore(agreed))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Maça kalan: ${efCountdown(agreed.difference(now))}', style: TextStyle(color: muted, fontWeight: FontWeight.w700)),
          ),
      ]);
    } else if (!t.isRoundStarted(m.round)) {
      timeStep = Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.apricot.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.apricot.withValues(alpha: 0.35)),
        ),
        child: Row(children: [
          const Icon(Icons.hourglass_top_rounded, color: AppColors.apricot, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${t.roundName(m.round)} henüz yönetici tarafından başlatılmadı. Başlatıldığında bildirim alacak ve maç saatini seçebileceksin.',
              style: TextStyle(fontSize: 12.5, color: muted, height: 1.35),
            ),
          ),
        ]),
      );
    } else if (m.proposerId == null) {
      timeStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text.rich(Arena.rich(
          context,
          'Tur günü **${efDateLabel(t.matchDay(m.round))}** için **3 farklı saat** öner. '
          'Ortak saat bulunamazsa **22:00**\'de maç otomatik !!23:30!!\'a atanır.',
        )),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () async {
            final times = await _pickTimes(t, m, min: 3, max: 3, title: 'MAÇ SAATİ ÖNER', subtitle: '20:00 – 23:30 arasından tam 3 saat seç.');
            if (times == null) return;
            _msg(notifier.proposeTimes(m.id, actorId, times), 'Saat önerilerin rakibe gönderildi.');
          },
          icon: const Icon(Icons.schedule_send_rounded),
          label: const Text('MAÇ SAATİ AYARLA'),
        ),
      ]);
    } else if (m.counter.isEmpty) {
      if (m.proposerId == actorId) {
        timeStep = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Önerdiğin saatler — rakibin yanıtı bekleniyor:', style: TextStyle(color: muted, fontSize: 12.5)),
          const SizedBox(height: 8),
          _timeChips(m.proposed),
        ]);
      } else {
        timeStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Rakibin önerdiği saatlerden birini seç:', style: TextStyle(color: muted, fontSize: 12.5)),
          const SizedBox(height: 8),
          _timeChips(m.proposed, selectable: true),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _picked == null
                ? null
                : () {
                    _msg(notifier.acceptTime(m.id, actorId, _picked!), 'Maç saati kesinleşti!');
                    _picked = null;
                  },
            child: const Text('SEÇ VE ONAYLA'),
          ),
          if (!m.counterUsed) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final times = await _pickTimes(t, m, min: 1, max: 3, title: 'FARKLI SAAT ÖNER', subtitle: 'Yalnızca 1 kez karşı teklif hakkın var.');
                if (times == null) return;
                _msg(notifier.counterPropose(m.id, actorId, times), 'Karşı teklifin gönderildi.');
              },
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              label: const Text('Farklı Saat Öner (1 hak)'),
            ),
          ],
        ]);
      }
    } else {
      if (m.proposerId == actorId) {
        timeStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Rakibin karşı teklifinden birini seç:', style: TextStyle(color: muted, fontSize: 12.5)),
          const SizedBox(height: 8),
          _timeChips(m.counter, selectable: true),
          const SizedBox(height: 8),
          Text.rich(Arena.rich(context, 'Kabul etmezsen **22:00**\'de maç otomatik !!23:30!!\'a atanır.', size: 12)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _picked == null
                ? null
                : () {
                    _msg(notifier.acceptTime(m.id, actorId, _picked!), 'Maç saati kesinleşti!');
                    _picked = null;
                  },
            child: const Text('SEÇ VE ONAYLA'),
          ),
        ]);
      } else {
        timeStep = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Karşı teklifin gönderildi — yanıt bekleniyor:', style: TextStyle(color: muted, fontSize: 12.5)),
          const SizedBox(height: 8),
          _timeChips(m.counter),
        ]);
      }
    }

    // ---- 2. Oda
    Widget roomStep;
    if (agreed == null) {
      roomStep = Text('Maç saati belirlenince açılır.', style: TextStyle(color: muted));
    } else if (m.roomCode.isNotEmpty) {
      roomStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('ODA NUMARASI', style: TextStyle(color: muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
              Text(m.roomCode, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 2, color: AppColors.apricot)),
            ]),
          ),
          IconButton(
            tooltip: 'Kopyala',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: m.roomCode));
              if (context.mounted) toast(context, 'Oda numarası kopyalandı');
            },
            icon: const Icon(Icons.copy_rounded),
          ),
        ]),
        if (!m.decided && m.rematchCount < 1) ...[
          const SizedBox(height: 10),
          Divider(height: 1, color: subtleBorderColor(context)),
          const SizedBox(height: 10),
          if (m.rematchRequestedBy == null)
            OutlinedButton.icon(
              onPressed: () async {
                if (!await confirm(
                  context,
                  'Bağlantı kopması veya karşılıklı anlaşma ile tekrar maç istemek istiyor musun? Rakibin onaylarsa yeni oda kurulur.',
                  ok: 'İstek Gönder',
                )) {
                  return;
                }
                _msg(notifier.requestRematch(m.id, actorId), 'Tekrar maç isteği rakibine gönderildi.');
              },
              icon: const Icon(Icons.replay_rounded, size: 18),
              label: const Text('Bağlantı Koptu • Tekrar Maç İste'),
            )
          else if (m.rematchRequestedBy == actorId)
            const ArenaTag('Tekrar maç isteği gönderildi • Rakip onayı bekleniyor', color: AppColors.apricot, icon: Icons.hourglass_top_rounded)
          else ...[
            Text.rich(Arena.rich(context, '**Rakibin tekrar maç talep etti** (bağlantı kopması / karşılıklı inisiyatif). Kabul edersen yeni 8 haneli oda kurulur.')),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _msg(notifier.respondRematch(m.id, actorId, true), 'Tekrar maç onaylandı! Yeni oda numarası girilebilir.'),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: const Text('Kabul Et'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _msg(notifier.respondRematch(m.id, actorId, false), 'Tekrar maç reddedildi; mevcut sonuç geçerli.'),
                  child: const Text('Reddet'),
                ),
              ),
            ]),
          ],
          if (m.awayId == actorId && !m.dispute) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () async {
                final ok = await confirm(
                  context,
                  'Oda kodu geçersiz veya oda kurulmamışsa eFootball "Oda bulunamadı" ekran görüntüsünü (SS) yükleyerek itiraz açabilirsin.',
                  ok: 'SS Seç ve İtiraz Et',
                );
                if (!ok || !mounted) return;
                final img = await ImagePickerHelper.pickImage();
                if (img == null || !mounted) return;
                final url = await ImagePickerHelper.uploadEvidence(img, tag: 'invalid_room_${m.id}');
                if (!context.mounted) return;
                if (url == null || url.isEmpty) {
                  return toast(context, 'Ekran görüntüsü yüklenemedi, tekrar dene.', error: true);
                }
                _msg(
                  notifier.disputeInvalidRoom(m.id, actorId, screenshotUrl: url),
                  'Geçersiz oda itirazın ekran görüntüsüyle yöneticiye iletildi.',
                );
              },
              icon: const Icon(Icons.gpp_maybe_outlined, size: 18),
              label: const Text('Oda Geçersiz / Bulunamadı İtirazı (SS Zorunlu)'),
            ),
          ],
        ],
      ]);
    } else if (isHome) {
      roomStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text.rich(Arena.rich(
          context,
          'Sen **Ev Sahibisin**. Saatten itibaren en geç !!10 dakika!! içinde **8 haneli** oda numarasını gir. '
          'Süre **10–15 dk**, moraller !!Mükemmel!!, !!Uzatmalar ve Penaltılar AÇIK!! olmalı.',
        )),
        const SizedBox(height: 10),
        if (now.isBefore(agreed))
          Text('Oda numarası ${efTimeLabel(agreed)} saatinde girilebilir.', style: TextStyle(color: muted, fontSize: 12.5))
        else ...[
          TextField(
            controller: _roomCtrl,
            keyboardType: TextInputType.number,
            maxLength: 8,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: '8 Haneli Oda Numarası',
              hintText: 'Örn. 12345678',
              prefixIcon: Icon(Icons.meeting_room_rounded),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () {
              final err = notifier.setRoomCode(m.id, actorId, _roomCtrl.text);
              _msg(err, '8 haneli oda numarası rakibine iletildi.');
              if (err == null) _roomCtrl.clear();
            },
            child: const Text('ODA NUMARASINI GÖNDER'),
          ),
        ],
      ]);
    } else {
      final forfeitAt = agreed.add(const Duration(minutes: kEfForfeitMin));
      roomStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Odayı Ev Sahibi kuracak; kod buraya düşecek.', style: TextStyle(color: muted)),
        if (!now.isBefore(forfeitAt) && !m.decided) ...[
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, side: const BorderSide(color: AppColors.danger)),
            onPressed: () async {
              if (!await confirm(context, 'Ev sahibi odayı kurmadı ve hükmen galibiyet istiyorsun. Onaylıyor musun?', ok: 'Onayla')) return;
              _msg(notifier.claimForfeit(m.id, actorId), 'Hükmen galibiyet kaydedildi.');
            },
            icon: const Icon(Icons.flag_rounded, size: 18),
            label: const Text('Ev Sahibi Odayı Kurmadı • Hükmen Galibiyet'),
          ),
        ],
      ]);
    }

    // ---- 3. Sonuç
    Widget resultStep;
    if (m.decided) {
      final iWon = m.winnerId == actorId;
      final both = m.winnerId == kEfBye;
      resultStep = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(
            both ? Icons.cancel_rounded : (iWon ? Icons.emoji_events_rounded : Icons.sentiment_dissatisfied_rounded),
            color: both ? AppColors.danger : (iWon ? AppColors.success : AppColors.danger),
            size: 30,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              both ? 'İki oyuncu da elendi' : (iWon ? 'KAZANDIN! Sonraki tura yükseldin.' : 'Bu maçı kaybettin; turnuvadan elendin.'),
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15, color: both ? AppColors.danger : (iWon ? AppColors.success : AppColors.danger)),
            ),
          ),
        ]),
        if (m.resultNote.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(m.resultNote, style: TextStyle(color: muted, fontSize: 12.5))),
      ]);
    } else if (agreed == null) {
      resultStep = Text('Maç saati belirlenince açılır.', style: TextStyle(color: muted));
    } else if (m.dispute) {
      final iUploaded = m.evidence.contains(actorId);
      final myEvidenceUrl = m.evidenceUrls[actorId];
      final isInvalidRoom = m.invalidRoomBy != null;
      resultStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text.rich(Arena.rich(
          context,
          isInvalidRoom
              ? '!!Geçersiz oda kodu itirazı açıldı.!! Yönetici yüklenen ekran görüntüsünü (SS) inceleyip karar verecek.'
              : '!!Seçimleriniz birbirine zıt.!! Maç geçmişini gösteren **ekran görüntüsünü (SS)** yüklemen zorunludur. '
                  'Ekran görüntüsündeki oyuncu kullanıcı adı profildeki kullanıcı adıyla **uyuşmalı**, aksi halde !!diskalifiye!! olursun. Sonucu yönetici belirler.',
        )),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: iUploaded
              ? null
              : () async {
                  final img = await ImagePickerHelper.pickImage();
                  if (img == null || !mounted) return;
                  final url = await ImagePickerHelper.uploadEvidence(img, tag: 'dispute_${m.id}');
                  if (!mounted) return;
                  _msg(notifier.uploadEvidence(m.id, actorId, screenshotUrl: url), 'Ekran görüntüsü kaydedildi.');
                },
          icon: Icon(iUploaded ? Icons.check_rounded : Icons.upload_rounded),
          label: Text(iUploaded ? 'EKRAN GÖRÜNTÜSÜ YÜKLENDİ' : 'EKRAN GÖRÜNTÜSÜ YÜKLE'),
        ),
        if (myEvidenceUrl != null) ...[
          const SizedBox(height: 8),
          _EfEvidencePreview(url: myEvidenceUrl),
        ],
        const SizedBox(height: 6),
        Text('Yönetici incelemesi bekleniyor • Yüklenen SS: ${m.evidence.length}/2', style: TextStyle(color: muted, fontSize: 12)),
      ]);
    } else if (now.isBefore(openAt!)) {
      final rematchNote = m.rematchCount > 0 ? ' (tekrar maç nedeniyle +10 dk uzatıldı)' : '';
      resultStep = Text.rich(Arena.rich(
        context,
        'Oylama paneli **${efTimeLabel(openAt)}** saatinde açılır ve **${efTimeLabel(closeAt!)}** saatinde kapanır$rematchNote.',
      ));
    } else if (voteOpen) {
      final myVote = m.votes[actorId];
      final rematchNote = m.rematchCount > 0 ? ' • Tekrar maç +10 dk' : '';
      resultStep = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text.rich(Arena.rich(
          context,
          'Panel **${efTimeLabel(closeAt)}** saatinde kapanır (kalan ${efCountdown(closeAt.difference(now))}$rematchNote). '
          'İşaretleme **senin sorumluluğundadır**; !!hileli bildirim kalıcı yasak!! sebebidir.',
        )),
        const SizedBox(height: 12),
        if (myVote == null) ...[
          FilledButton.icon(
            onPressed: () => _msg(notifier.vote(m.id, actorId, actorId), 'Seçimin kaydedildi.'),
            style: FilledButton.styleFrom(backgroundColor: AppColors.success),
            icon: const Icon(Icons.emoji_events_rounded),
            label: const Text('BEN KAZANDIM'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _msg(notifier.vote(m.id, actorId, oppId), 'Seçimin kaydedildi.'),
            icon: const Icon(Icons.handshake_rounded, size: 18),
            label: const Text('RAKİP KAZANDI'),
          ),
        ] else
          ArenaTag(myVote == actorId ? 'Seçimin: Ben kazandım' : 'Seçimin: Rakip kazandı', color: AppColors.success, icon: Icons.check_circle_rounded),
        if (myVote != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text('Rakibin seçimi bekleniyor…', style: TextStyle(color: muted, fontSize: 12.5))),
      ]);
    } else {
      resultStep = Text('Oylama süresi doldu; sonuç hesaplanıyor…', style: TextStyle(color: muted));
    }

    return _efThemedScope(
      context,
      Scaffold(
      backgroundColor: _kEfBg,
      body: Column(children: [
        AuraHeader(
          style: AuraStyle.leftSweep,
          seedColor: _kEfRoyal,
          child: Row(children: [
            const BackButton(color: Colors.white),
            const SizedBox(width: 4),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text(
                  'MAÇ ODASI',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17, letterSpacing: 0.8, color: Colors.white),
                ),
                Text(
                  t.roundName(m.round),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white.withValues(alpha: 0.84)),
                ),
              ]),
            ),
            if (!m.decided)
              IconButton(
                tooltip: 'Rakibi Şikayet Et',
                icon: const Icon(Icons.flag_outlined, color: Colors.white),
                onPressed: () async {
                  final res = await showModalBottomSheet<({String reason, String note, String screenshotUrl})>(
                    context: context,
                    backgroundColor: _kEfBg,
                    isScrollControlled: true,
                    showDragHandle: true,
                    useSafeArea: true,
                    builder: (ctx) => _efThemedScope(
                      ctx,
                      _EfReportSheet(opponentName: opp?.name ?? 'Rakip', matchId: m.id),
                    ),
                  );
                  if (res == null || !mounted) return;
                  _msg(
                    notifier.report(
                      m.id,
                      actorId,
                      reason: res.reason,
                      note: res.note,
                      screenshotUrl: res.screenshotUrl,
                    ),
                    'Şikayetin ekran görüntüsüyle yöneticilere iletildi.',
                  );
                },
              ),
            IconButton(
              tooltip: 'Kurallar',
              icon: const Icon(Icons.gavel_rounded, color: Colors.amberAccent),
              onPressed: () => showEfRules(context),
            ),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
        ArenaPanel(
          borderColor: AppColors.primary.withValues(alpha: 0.45),
          child: Column(children: [
            Row(children: [
              Expanded(child: _Fighter(name: meP?.name ?? 'Sen', tag: isHome ? 'EV SAHİBİ' : 'MİSAFİR', mine: true)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('VS', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: AppColors.apricot, letterSpacing: 2)),
              ),
              Expanded(child: _Fighter(name: opp?.name ?? 'Rakip', tag: isHome ? 'MİSAFİR' : 'EV SAHİBİ', mine: false)),
            ]),
            const SizedBox(height: 14),
            Divider(height: 1, color: subtleBorderColor(context)),
            const SizedBox(height: 12),
            Row(children: [
              const Icon(Icons.sports_esports_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('RAKİBİNİN eFootball ADI', style: TextStyle(color: muted, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1)),
                  Text(opp?.gamerTag ?? '—', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                ]),
              ),
              IconButton(
                tooltip: 'Kopyala',
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: opp?.gamerTag ?? ''));
                  if (context.mounted) toast(context, 'Kullanıcı adı kopyalandı');
                },
                icon: const Icon(Icons.copy_rounded, size: 18),
              ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),
        ArenaPanel(
          borderColor: AppColors.danger.withValues(alpha: 0.45),
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.badge_rounded, color: AppColors.danger, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text.rich(Arena.rich(
                context,
                'Bu maçı **yalnızca kayıtlı adınla** oyna: **${meP?.gamerTag ?? '—'}**. Kullanıcı adı uyuşmazsa !!otomatik diskalifiye!! edilirsin.',
                size: 12.5,
              )),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        _step(1, 'MAÇ SAATİ', timeStep),
        _step(2, 'ODA KURULUMU', roomStep, locked: agreed == null),
        _step(3, 'SONUÇ BİLDİRİMİ', resultStep, locked: agreed == null && !m.decided, color: AppColors.apricot),
      ]),
        ),
      ]),
      ),
    );
  }
}

class _EfReportSheet extends StatefulWidget {
  const _EfReportSheet({required this.opponentName, required this.matchId});
  final String opponentName;
  final String matchId;

  @override
  State<_EfReportSheet> createState() => _EfReportSheetState();
}

class _EfReportSheetState extends State<_EfReportSheet> {
  static const _reasons = [
    'Yanlış / hileli skor bildirimi',
    'Farklı eFootball kullanıcı adı ile oynadı',
    'Oda kurallarına uymadı (10–15 dk / Moral / Uzatma)',
    'Odayı kurmadı / maça gelmedi',
    'Küfür veya sportmenlik dışı davranış',
    'Diğer',
  ];

  String _selected = _reasons.first;
  final _noteCtrl = TextEditingController();
  PickedImage? _screenshot;
  bool _uploading = false;

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final muted = mutedTextColor(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            const Icon(Icons.report_gmailerrorred_rounded, color: AppColors.danger, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Rakibi Şikayet Et', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                Text(widget.opponentName, style: TextStyle(fontSize: 12.5, color: muted, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          ArenaPanel(
            borderColor: AppColors.danger.withValues(alpha: 0.4),
            padding: const EdgeInsets.all(11),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Asılsız ve kötü niyetli şikayetler turnuvadan kalıcı yasak sebebidir. İnceleme için ekran görüntüsü (SS) zorunludur.',
                  style: TextStyle(fontSize: 12, color: muted, height: 1.35),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          const Text('Şikayet Sebebi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final r in _reasons)
              ChoiceChip(
                label: Text(r, style: const TextStyle(fontSize: 12.5)),
                selected: _selected == r,
                onSelected: (_) => setState(() => _selected = r),
              ),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _noteCtrl,
            maxLength: 240,
            minLines: 2,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Açıklama (isteğe bağlı)',
              hintText: 'Kısa detay yazabilirsin...',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 10),
          const Text('Kanıt Ekran Görüntüsü (SS) *Zorunlu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 8),
          if (_screenshot != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(_screenshot!.bytes, height: 135, width: double.infinity, fit: BoxFit.cover),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: Colors.black.withValues(alpha: 0.7),
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      iconSize: 15,
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: () => setState(() => _screenshot = null),
                    ),
                  ),
                ),
              ],
            )
          else
            OutlinedButton.icon(
              onPressed: _uploading
                  ? null
                  : () async {
                      final img = await ImagePickerHelper.pickImage();
                      if (img != null && mounted) setState(() => _screenshot = img);
                    },
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Maç / Sohbet Ekran Görüntüsü Yükle'),
            ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: (_screenshot == null || _uploading)
                ? null
                : () async {
                    setState(() => _uploading = true);
                    final url = await ImagePickerHelper.uploadEvidence(_screenshot!, tag: 'report_${widget.matchId}');
                    if (!context.mounted) return;
                    setState(() => _uploading = false);
                    if (url == null) return;
                    Navigator.pop(context, (reason: _selected, note: _noteCtrl.text.trim(), screenshotUrl: url));
                  },
            icon: _uploading
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.send_rounded, size: 18),
            label: Text(_screenshot == null ? 'Önce Ekran Görüntüsü (SS) Yükle' : 'Şikayeti Gönder'),
          ),
        ]),
      ),
    );
  }
}

class _EfEvidencePreview extends StatelessWidget {
  const _EfEvidencePreview({required this.url});
  final String url;

  @override
  Widget build(BuildContext context) {
    Widget img;
    if (url.startsWith('data:image/')) {
      final b64 = url.split(',').last;
      img = Image.memory(base64Decode(b64), height: 110, width: double.infinity, fit: BoxFit.cover);
    } else if (url.startsWith('http')) {
      img = Image.network(url, height: 110, width: double.infinity, fit: BoxFit.cover, cacheWidth: 600);
    } else {
      return const SizedBox.shrink();
    }
    return ClipRRect(borderRadius: BorderRadius.circular(12), child: img);
  }
}

class _Fighter extends StatelessWidget {
  const _Fighter({required this.name, required this.tag, required this.mine});
  final String name;
  final String tag;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final c = mine ? AppColors.primary : AppColors.apricot;
    return Column(children: [
      CircleAvatar(
        radius: 26,
        backgroundColor: c.withValues(alpha: 0.14),
        child: Text(
          name.isEmpty ? '?' : name[0].toUpperCase(),
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 22, color: c),
        ),
      ),
      const SizedBox(height: 8),
      Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
      const SizedBox(height: 4),
      ArenaTag(tag, color: c),
    ]);
  }
}

/// Giriş ekranındaki kayan perde geçişinin eFootball temalı **Eşleşmeler** uyarlaması.
class _EfootballCurtainOverlay extends StatefulWidget {
  const _EfootballCurtainOverlay({
    required this.title,
    required this.subtitle,
    required this.onFinished,
  });

  final String title;
  final String subtitle;
  final VoidCallback onFinished;

  @override
  State<_EfootballCurtainOverlay> createState() => _EfootballCurtainOverlayState();
}

class _EfootballCurtainOverlayState extends State<_EfootballCurtainOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _ctrl.forward().whenComplete(_finish);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    if (mounted) widget.onFinished();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AbsorbPointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final v = _ctrl.value;
              final enter = Curves.easeOutCubic.transform((v / 0.26).clamp(0.0, 1.0));
              final exit = Curves.easeInOutCubic.transform(((v - 0.66) / 0.34).clamp(0.0, 1.0));
              final opacity = (1.0 - exit).clamp(0.0, 1.0);
              final liftY = -constraints.biggest.height * 0.14 * exit;

              return Opacity(
                opacity: opacity,
                child: Transform.translate(
                  offset: Offset(0, liftY),
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF04073B), Color(0xFF0B189C), Color(0xFF060B57)],
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned(
                          left: -60 + 30 * enter,
                          top: constraints.maxHeight * 0.16,
                          child: Container(
                            width: 190,
                            height: 190,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [_kEfCyan.withValues(alpha: 0.42), Colors.transparent],
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          right: -50 + 25 * enter,
                          bottom: constraints.maxHeight * 0.18,
                          child: Container(
                            width: 220,
                            height: 220,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [_kEfMagenta.withValues(alpha: 0.42), Colors.transparent],
                              ),
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: 0.88 + 0.12 * enter,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(color: _kEfCyan.withValues(alpha: 0.75), width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _kEfCyan.withValues(alpha: 0.35),
                                      blurRadius: 24,
                                      spreadRadius: 2,
                                    ),
                                    BoxShadow(
                                      color: _kEfMagenta.withValues(alpha: 0.25),
                                      blurRadius: 32,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child: Image.asset(
                                    'assets/images/efootball_logo.png',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.sports_soccer_rounded,
                                      color: Colors.white,
                                      size: 42,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Text(
                                widget.title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.4,
                                  shadows: [
                                    Shadow(color: _kEfCyan, blurRadius: 16),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: _kEfMagenta.withValues(alpha: 0.6)),
                                ),
                                child: Text(
                                  widget.subtitle,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
