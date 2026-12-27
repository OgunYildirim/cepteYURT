import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';
import '../auth/profile_setup_screen.dart';
import 'appearance_screen.dart';
import '../modules/chat_screens.dart';
import '../modules/leave_screen.dart';
import '../modules/notifications_screen.dart';
import '../modules/posts_screens.dart';
import '../modules/swap_screens.dart';

/// Sekme 4 — Profil & Hareketlerim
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
            Text(
              'Bu adım isteğe bağlıdır. .edu.tr adresini doğrulayarak profilinde doğrulanmış öğrenci rozeti gösterebilirsin.',
              style: TextStyle(fontSize: 12.5, color: mutedTextColor(c)),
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

  void _showTrustScoreInfo(BuildContext context, int score) {
    final muted = mutedTextColor(context);
    const darkRed = Color(0xFF9E1C1C);
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.verified_user_rounded, color: AppColors.primary, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Güven Skoru ($score/100)',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Her kullanıcının ilk girişinde Güven Skoru varsayılan olarak 100’dür ve yalnızca sana özel görünür.',
              style: TextStyle(fontSize: 13, color: muted, height: 1.4),
            ),
            const SizedBox(height: 12),
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 13.5, height: 1.45),
                children: const [
                  TextSpan(
                    text: 'Küfür, hakaret, uygunsuz davranış ve uygunsuz görsel paylaşımı ',
                    style: TextStyle(fontWeight: FontWeight.w800, color: darkRed),
                  ),
                  TextSpan(text: 'gibi topluluk kurallarına uyulmadığında '),
                  TextSpan(
                    text: 'liyakat puanınız düşürülür.',
                    style: TextStyle(fontWeight: FontWeight.w800, color: darkRed),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                style: const TextStyle(fontSize: 13.5, height: 1.45),
                children: const [
                  TextSpan(text: 'Puanınız düştüğünde '),
                  TextSpan(
                    text: 'yarışmalar, toplu forum, mezat ve benzeri toplu alanlara erişiminiz kısıtlanır; ',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  TextSpan(text: 'ihlallerin devam etmesi durumunda '),
                  TextSpan(
                    text: 'uygulamadan kalıcı olarak banlanırsınız.',
                    style: TextStyle(fontWeight: FontWeight.w800, color: darkRed),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Anladım'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final dorm = ref.watch(dormMapProvider)[me.dormitoryId];

    final themeMode = ref.watch(themeModeProvider);
    final seedColor = ref.watch(appearanceProvider).seedColor;
    final cardBase = auraHeaderBaseColor(context, seedColor);

    final muted = mutedTextColor(context);
    return Scaffold(
      body: ListView(padding: const EdgeInsets.only(bottom: 72), children: [
        AuraHeader(
          style: AuraStyle.diagonalGlow,
          seedColor: seedColor,
          height: 92,
          child: Row(children: [
            if (onOpenMenu != null)
              IconButton(
                tooltip: 'Menü',
                icon: const Icon(Icons.menu_rounded, color: Colors.white),
                onPressed: onOpenMenu,
              ),
            const Expanded(
              child: Text(
                'Profil & Taleplerim',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18.5, color: Colors.white),
              ),
            ),
            IconButton(
              tooltip: 'Görünüm & Ayarlar',
              onPressed: () => _push(context, const AppearanceScreen()),
              icon: const Icon(Icons.palette_outlined, color: Colors.white),
            ),
            IconButton(
              tooltip: themeMode == ThemeMode.dark ? 'Açık Tema' : 'Koyu Tema',
              onPressed: () => ref.read(themeModeProvider.notifier).toggle(),
              icon: Icon(themeMode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, color: Colors.white),
            ),
            IconButton(
              onPressed: () => _push(context, const ProfileSetupScreen(edit: true)),
              icon: const Icon(Icons.edit_outlined, color: Colors.white),
            ),
          ]),
        ),
        // Güven Skoru (yalnızca kullanıcının kendisine görünür) + Dijital öğrenci kartı
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Pill(
                      'Güven Skoru: ${me.trustScore}',
                      color: me.trustScore >= 70 ? AppColors.primary : AppColors.danger,
                      icon: Icons.verified_user_outlined,
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Güven Skoru Bilgisi',
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      onPressed: () => _showTrustScoreInfo(context, me.trustScore),
                      icon: Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              AuraCard(
                tint: cardBase,
                variant: 3,
                borderRadius: 20,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: cardBase.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          me.firstName.isEmpty ? '?' : me.firstName[0].toUpperCase(),
                          style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 20, fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(
                            'DİJİTAL ÖĞRENCİ KARTI',
                            style: TextStyle(color: muted, letterSpacing: 1.0, fontSize: 10.5, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            me.fullName ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                        ]),
                      ),
                      if (me.isEduVerified)
                        Pill('Doğrulanmış', color: Theme.of(context).colorScheme.primary, icon: Icons.verified)
                      else if (me.registeredViaGsb)
                        Pill('Malatya GSB', color: Theme.of(context).colorScheme.primary, icon: Icons.wifi),
                    ]),
                    const SizedBox(height: 12),
                    Text(me.email, style: TextStyle(color: muted, fontSize: 12.5)),
                    const SizedBox(height: 10),
                    if ([me.department ?? '', if (me.classYear != null) classLabels[me.classYear] ?? ''].any((s) => s.isNotEmpty)) ...[
                      Text(
                        [me.department ?? '', if (me.classYear != null) classLabels[me.classYear] ?? ''].where((s) => s.isNotEmpty).join(' • '),
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      const SizedBox(height: 3),
                    ],
                    Row(children: [
                      Expanded(
                        child: Text(
                          [dorm?.name ?? '', if (me.roomNo != null) 'Oda ${me.roomNo}'].where((s) => s.isNotEmpty).join(' • '),
                          style: TextStyle(color: muted, fontSize: 12.5),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          minimumSize: const Size(0, 30),
                        ),
                        onPressed: () => showDormChangeRequestSheet(context, ref),
                        icon: const Icon(Icons.swap_horiz_rounded, size: 15),
                        label: const Text('Talep Et', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ]),
                ),
              ),
            ],
          ),
        ),

        // İsteğe bağlı .edu.tr doğrulama
        if (!me.isEduVerified)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: AuraCard(
              tint: cardBase,
              variant: 0,
              onTap: () => _verifyEduDialog(context, ref),
              child: ListTile(
                leading: Icon(Icons.school_outlined, color: Theme.of(context).colorScheme.primary),
                title: const Text('Üniversite E-postası (.edu.tr) Doğrula', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                subtitle: const Text('İsteğe bağlı: Profilinde doğrulanmış öğrenci rozeti görünür.', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),

        // Hareketlerim (2 sütunlu şık AuraCard ızgarası)
        const SectionTitle('Hareketlerim', icon: Icons.history_rounded),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cols = constraints.maxWidth >= 600 ? 3 : 2;
              final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(0.9, 1.3);
              final extent = 104.0 + (textScale - 1.0).clamp(0.0, 0.35) * 50.0;
              final items = <(IconData, String, Color, VoidCallback)>[
                (Icons.swap_horiz_rounded, 'Aktif Becayiş İlanım', AppColors.community, () => _push(context, const MySwapScreen())),
                (Icons.inbox_outlined, 'Eşleşme Talepleri', AppColors.info, () => _push(context, const SwapRequestsScreen())),
                (Icons.sell_outlined, 'İlanlarım', AppColors.apricot, () => _push(context, const MyPostsScreen())),
                (Icons.chat_bubble_outline, 'Sohbetlerim', cardBase, () => _push(context, const ConversationsScreen())),
                (Icons.notifications_outlined, 'Bildirimler', AppColors.danger, () => _push(context, const NotificationsScreen())),
                (Icons.event_available_outlined, 'İzin Sayacı & Notlar', AppColors.success, () => _push(context, const LeaveScreen())),
              ];
              final cardWidth = (constraints.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (var i = 0; i < items.length; i++)
                    SizedBox(
                      width: cardWidth,
                      height: extent,
                      child: AuraCard(
                        tint: items[i].$3,
                        variant: i,
                        onTap: items[i].$4,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: items[i].$3.withValues(alpha: 0.13),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(items[i].$1, size: 18, color: items[i].$3),
                                ),
                                const Spacer(),
                                Icon(Icons.chevron_right_rounded, size: 18, color: muted),
                              ]),
                              Text(
                                items[i].$2,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.8, height: 1.2),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),

        // Bildirim tercihleri (ikonlu temiz AuraCard)
        const SectionTitle('Bildirim Tercihleri', icon: Icons.tune_rounded),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: AuraCard(
            tint: cardBase,
            variant: 2,
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Column(children: [
                for (final e in const [
                  ('swaps', 'Becayiş Eşleşmeleri', Icons.swap_horiz_rounded, AppColors.community),
                  ('meal_reminder', 'Günün Yemek Menüsü Hatırlatıcısı', Icons.restaurant_menu_rounded, AppColors.apricot),
                ]) ...[
                  SwitchListTile(
                    secondary: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: e.$4.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(e.$3, size: 18, color: e.$4),
                    ),
                    title: Text(e.$2, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    value: me.pref(e.$1),
                    onChanged: (v) async {
                      final prefs = {...me.prefs, e.$1: v};
                      if (await run(context, () => ref.read(coreRepoProvider).setPrefs(prefs))) ref.invalidate(profileProvider);
                    },
                  ),
                  if (e.$1 != 'meal_reminder') const Divider(indent: 62, height: 1),
                ],
              ]),
            ),
          ),
        ),

        const SizedBox(height: 12),
        Consumer(builder: (context, ref, _) {
          final blocked = ref.watch(blockedUserIdsProvider).value ?? const <String>{};
          if (blocked.isEmpty) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: AuraCard(
              tint: AppColors.danger,
              variant: 2,
              child: ListTile(
                contentPadding: const EdgeInsets.fromLTRB(16, 10, 12, 4),
                leading: const Icon(Icons.block_outlined, color: AppColors.danger),
                title: Text(AppI18n.t(context, 'Engellenen Kullanıcılar (${blocked.length})', 'Blocked Users (${blocked.length})')),
                subtitle: Text(AppI18n.t(context, 'Engeli kaldırmak için dokunun', 'Tap to manage or unblock')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  showDragHandle: true,
                  builder: (ctx) => Consumer(builder: (ctx, ref, _) {
                    final ids = (ref.watch(blockedUserIdsProvider).value ?? const <String>{}).toList();
                    final names = ref.watch(profilesByIdsProvider(idsKey(ids))).value ?? {};
                    if (ids.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Engellenen kullanıcı kalmadı.'),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(16),
                      itemCount: ids.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final id = ids[i];
                        final name = names[id]?.name ?? 'Öğrenci';
                        return ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.person_off_outlined, size: 18)),
                          title: Text(name),
                          trailing: TextButton(
                            onPressed: () async {
                              if (await run(ctx, () => ref.read(communityRepoProvider).unblockUser(id), success: 'Engel kaldırıldı')) {
                                ref.invalidate(blockedUserIdsProvider);
                              }
                            },
                            child: const Text('Engeli Kaldır'),
                          ),
                        );
                      },
                    );
                  }),
                ),
              ),
            ),
          );
        }),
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
                  await repo.signOut();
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
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextButton.icon(
            onPressed: () async {
              final isDemo = ref.read(demoModeProvider);
              final demoNotifier = ref.read(demoModeProvider.notifier);
              final repo = ref.read(coreRepoProvider);
              final ctrl = TextEditingController();
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (d) => AlertDialog(
                  title: Text(AppI18n.t(context, 'Hesabı Kalıcı Olarak Sil', 'Permanently Delete Account')),
                  content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      AppI18n.t(
                        context,
                        'Profilin, mesajların, ilanların, izin kayıtların ve tüm kişisel verilerin kalıcı olarak silinecektir. Bu işlem geri alınamaz.',
                        'Your profile, messages, listings, leave records, and all personal data will be permanently deleted. This action cannot be undone.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ctrl,
                      decoration: InputDecoration(
                        labelText: AppI18n.t(context, 'Onaylamak için SİL yazın', 'Type DELETE to confirm'),
                      ),
                    ),
                  ]),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(d, false), child: Text(AppI18n.t(context, 'Vazgeç', 'Cancel'))),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.danger, minimumSize: const Size(110, 40)),
                      onPressed: () {
                        final txt = ctrl.text.trim().toUpperCase();
                        if (txt == 'SİL' || txt == 'SIL' || txt == 'DELETE') {
                          Navigator.pop(d, true);
                        } else {
                          toast(d, AppI18n.t(context, 'Lütfen onay kutusuna SİL yazın.', 'Please type DELETE to confirm.'), error: true);
                        }
                      },
                      child: Text(AppI18n.t(context, 'Hesabımı Sil', 'Delete Account')),
                    ),
                  ],
                ),
              );
              ctrl.dispose();
              if (confirmed != true || !context.mounted) return;
              final ok = await run(
                context,
                () => repo.deleteAccount(),
                success: AppI18n.t(context, 'Hesabın ve verilerin kalıcı olarak silindi.', 'Your account and data have been deleted.'),
              );
              if (ok && isDemo) {
                demoNotifier.disable();
              }
            },
            icon: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
            label: Text(
              AppI18n.t(context, 'Hesabımı Kalıcı Olarak Sil', 'Permanently Delete Account'),
              style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ]),
    );
  }
}
