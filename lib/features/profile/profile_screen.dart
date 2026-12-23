import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../../models/models.dart';
import '../auth/profile_setup_screen.dart';
import 'appearance_screen.dart';
import '../modules/chat_screens.dart';
import '../modules/leave_screen.dart';
import '../modules/notifications_screen.dart';
import '../modules/posts_screens.dart';
import '../modules/swap_screens.dart';
import '../modules/tickets_screens.dart';

/// Sekme 4 — Profil & Taleplerim
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.onOpenMenu});
  final VoidCallback? onOpenMenu;

  void _push(BuildContext context, Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

  Future<void> _verifyEduDialog(BuildContext context, WidgetRef ref) async {
    final email = TextEditingController();
    final code = TextEditingController();
    bool codeSent = false;
    final repo = ref.read(coreRepoProvider);

    await showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setSt) => AlertDialog(
          title: const Text('Üniversite E-postası (.edu.tr)'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text(
              'Bu adım isteğe bağlıdır. .edu.tr adresini doğrulayarak profilinde doğrulanmış öğrenci rozeti gösterebilirsin.',
              style: TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: email,
              enabled: !codeSent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: '.edu.tr e-postası', hintText: 'ogrenci@inonu.edu.tr'),
            ),
            if (codeSent) ...[
              const SizedBox(height: 10),
              TextField(
                controller: code,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 6,
                decoration: const InputDecoration(labelText: '6 haneli doğrulama kodu', counterText: ''),
              ),
            ],
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Kapat')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(96, 40)),
              onPressed: () async {
                if (!codeSent) {
                  if (await run(c, () => repo.sendEduVerificationOtp(email.text), success: 'Doğrulama kodu gönderildi')) {
                    setSt(() => codeSent = true);
                  }
                } else {
                  if (await run(c, () => repo.confirmEduVerificationOtp(email.text, code.text), success: '.edu.tr doğrulandı')) {
                    ref.invalidate(profileProvider);
                    if (c.mounted) Navigator.pop(c);
                  }
                }
              },
              child: Text(codeSent ? 'Doğrula' : 'Kod Gönder'),
            ),
          ],
        ),
      ),
    );
    email.dispose();
    code.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final dorm = ref.watch(dormMapProvider)[me.dormitoryId];
    final blocks = ref.watch(blocksProvider(me.dormitoryId!)).value ?? [];
    final blockName = blocks.where((b) => b.id == me.blockId).map((b) => b.name).firstOrNull;
    final tickets = ref.watch(myTicketsProvider);

    final themeMode = ref.watch(themeModeProvider);

    final muted = mutedTextColor(context);
    return Scaffold(
      appBar: AppBar(
        leading: onOpenMenu == null
            ? null
            : IconButton(
                tooltip: 'Menü',
                icon: const Icon(Icons.menu_rounded),
                onPressed: onOpenMenu,
              ),
        title: const Text('Profil & Taleplerim', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Görünüm & Ayarlar',
            onPressed: () => _push(context, const AppearanceScreen()),
            icon: const Icon(Icons.palette_outlined),
          ),
          IconButton(
            tooltip: themeMode == ThemeMode.dark ? 'Açık Tema' : 'Koyu Tema',
            onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
            icon: Icon(themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
          IconButton(onPressed: () => _push(context, const ProfileSetupScreen(edit: true)), icon: const Icon(Icons.edit_outlined)),
        ],
      ),
      body: ListView(padding: const EdgeInsets.only(bottom: 72), children: [
        // Dijital öğrenci kartı
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                colors: [AppColors.primary, Color(0xFF284F5B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.badge_outlined, color: Colors.white70),
                const SizedBox(width: 8),
                const Text('DİJİTAL ÖĞRENCİ KARTI', style: TextStyle(color: Colors.white70, letterSpacing: 1.2, fontSize: 11, fontWeight: FontWeight.w700)),
                const Spacer(),
                if (me.isEduVerified)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                    child: const Row(children: [
                      Icon(Icons.verified, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Doğrulanmış (.edu.tr)', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                    ]),
                  )
                else if (me.registeredViaGsb)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(12)),
                    child: const Row(children: [
                      Icon(Icons.wifi, color: Colors.white, size: 14),
                      SizedBox(width: 4),
                      Text('Malatya GSB', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                    ]),
                  ),
              ]),
              const SizedBox(height: 16),
              Text(me.fullName ?? '', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(me.email, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 12),
              Text([me.department ?? '', if (me.classYear != null) classLabels[me.classYear] ?? ''].where((s) => s.isNotEmpty).join(' • '), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text([dorm?.name ?? '', ?blockName, if (me.roomNo != null) 'Oda ${me.roomNo}'].where((s) => s.isNotEmpty).join(' • '), style: const TextStyle(color: Colors.white70)),
            ]),
          ),
        ),

        // İsteğe bağlı .edu.tr doğrulama
        if (!me.isEduVerified)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.school_outlined, color: AppColors.primary),
                title: const Text('Üniversite E-postası (.edu.tr) Doğrula', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                subtitle: const Text('İsteğe bağlı: Profilinde doğrulanmış öğrenci rozeti görünür.', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _verifyEduDialog(context, ref),
              ),
            ),
          ),

        // Taleplerim — canlı durum
        SectionTitle('Taleplerim', icon: Icons.assignment_outlined, trailing: TextButton(onPressed: () => _push(context, const MyTicketsScreen()), child: const Text('Tümü'))),
        AsyncView<List<Ticket>>(
          value: tickets,
          onRetry: () => ref.invalidate(myTicketsProvider),
          builder: (list) => list.isEmpty
              ? Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('Açık talebin yok.', style: TextStyle(color: muted)))
              : Column(children: [for (final t in list.take(3)) TicketTile(t: t, onTap: () => _push(context, TicketDetailScreen(ticket: t, staffView: false)))]),
        ),

        // Hareketlerim (gruplanmış temiz kart)
        const SectionTitle('Hareketlerim', icon: Icons.history_rounded),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: Column(children: [
              _Tile(Icons.swap_horiz_rounded, 'Aktif Becayiş İlanım', () => _push(context, const MySwapScreen())),
              const Divider(indent: 52),
              _Tile(Icons.inbox_outlined, 'Gelen / Giden Eşleşme Talepleri', () => _push(context, const SwapRequestsScreen())),
              const Divider(indent: 52),
              _Tile(Icons.sell_outlined, 'İkinci El / Yol Arkadaşı İlanlarım', () => _push(context, const MyPostsScreen())),
              const Divider(indent: 52),
              _Tile(Icons.chat_bubble_outline, 'Sohbetlerim', () => _push(context, const ConversationsScreen())),
              const Divider(indent: 52),
              _Tile(Icons.notifications_outlined, 'Bildirimler', () => _push(context, const NotificationsScreen())),
              const Divider(indent: 52),
              _Tile(Icons.event_available_outlined, 'İzin Sayacı & Notlarım', () => _push(context, const LeaveScreen())),
            ]),
          ),
        ),

        // Bildirim tercihleri (gruplanmış temiz kart)
        const SectionTitle('Bildirim Tercihleri', icon: Icons.tune_rounded),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            child: Column(children: [
              for (final e in const {
                'announcements': 'Resmi Yurt Duyuruları',
                'tickets': 'Arıza / Talep Yanıtları',
                'swaps': 'Becayiş Eşleşmeleri',
                'meal_reminder': 'Günün Yemek Menüsü Hatırlatıcısı',
              }.entries)
                SwitchListTile(
                  title: Text(e.value, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                  value: me.pref(e.key),
                  onChanged: (v) async {
                    final prefs = {...me.prefs, e.key: v};
                    if (await run(context, () => ref.read(coreRepoProvider).setPrefs(prefs))) ref.invalidate(profileProvider);
                  },
                ),
            ]),
          ),
        ),

        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OutlinedButton.icon(
            onPressed: () async {
              final isDemo = ref.read(demoModeProvider);
              final demoNotifier = ref.read(demoModeProvider.notifier);
              final repo = ref.read(coreRepoProvider);
              final q = AppI18n.t(context, 'Çıkış yapılsın mı?', 'Sign out of your account?');
              final ok = AppI18n.t(context, 'Çıkış Yap', 'Sign Out');
              if (await confirm(context, q, ok: ok)) {
                if (isDemo) {
                  demoNotifier.disable();
                } else {
                  await repo.signOut();
                }
              }
            },
            icon: const Icon(Icons.logout),
            label: Text(AppI18n.t(context, 'Çıkış Yap', 'Sign Out')),
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.title, this.onTap);
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return ListTile(
      dense: true,
      leading: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, color: AppColors.primary, size: 18),
      ),
      title: Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
      trailing: Icon(Icons.chevron_right_rounded, color: muted, size: 20),
      onTap: onTap,
    );
  }
}
