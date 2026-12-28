import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_i18n.dart';
import '../../core/aura_header.dart';
import '../../core/core.dart';
import '../../data/providers.dart';

/// Video 3 (Appearance Settings) tasarımından uyarlanan **Görünüm & Tema** ekranı:
/// - Koyu / Açık Mod anahtarı
/// - 5 sakin tema rengi seçici
/// - 4 yazı boyutu (`Aa`) seçeneği
/// - 3 arayüz köşe stili (`Rounded`, `Soft`, `Crisp`)
/// - Türkçe / İngilizce (TR / EN) dil seçici
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;
    final appearance = ref.watch(appearanceProvider);
    final lang = ref.watch(localeProvider).languageCode;
    final scheme = Theme.of(context).colorScheme;
    final muted = mutedTextColor(context);
    final border = subtleBorderColor(context);

    final sizes = <(String, double)>[
      (AppI18n.t(context, 'Küçük', 'Small'), 0.92),
      (AppI18n.t(context, 'Normal', 'Medium'), 1.0),
      (AppI18n.t(context, 'Büyük', 'Large'), 1.08),
      (AppI18n.t(context, 'Çok Büyük', 'XL'), 1.15),
    ];

    final styles = <(String, AppUiStyle, double)>[
      (AppI18n.t(context, 'Yuvarlak', 'Rounded'), AppUiStyle.rounded, 16),
      (AppI18n.t(context, 'Yumuşak', 'Soft'), AppUiStyle.soft, 10),
      (AppI18n.t(context, 'Keskin', 'Crisp'), AppUiStyle.crisp, 4),
    ];

    return Scaffold(
      body: Column(children: [
        AuraModuleHeader(
          title: AppI18n.t(context, 'Görünüm & Ayarlar', 'Appearance'),
          style: AuraStyle.diagonalGlow,
          seedColor: appearance.seedColor,
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
        // 1. Koyu / Açık Mod
        AuraCard(
          tint: scheme.primary,
          variant: 0,
          onTap: () => ref.read(themeModeProvider.notifier).toggle(),
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: scheme.primary),
              ),
              title: Text(
                AppI18n.t(context, 'Karanlık Mod', 'Dark mode'),
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5),
              ),
              subtitle: Text(
                AppI18n.t(context, 'Gözleri yormayan gece görünümü', 'Easy on the eyes at night'),
                style: TextStyle(fontSize: 12, color: muted),
              ),
              trailing: Switch(
                value: isDark,
                onChanged: (_) => ref.read(themeModeProvider.notifier).toggle(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 2. Tema Rengi
        _HeaderRow(
          label: AppI18n.t(context, 'TEMA RENGİ', 'THEME COLOR'),
          value: AppI18n.t(context, 'Özel', 'Custom'),
          muted: muted,
          accent: scheme.primary,
        ),
        const SizedBox(height: 8),
        AuraCard(
          tint: scheme.primary,
          variant: 1,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 22, 14, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final c in appThemeSwatches)
                  GestureDetector(
                    onTap: () => ref.read(appearanceProvider.notifier).setSeedColor(c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: appearance.seedColor.toARGB32() == c.toARGB32()
                              ? scheme.onSurface
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: appearance.seedColor.toARGB32() == c.toARGB32()
                          ? Icon(
                              Icons.check_rounded,
                              color: ThemeData.estimateBrightnessForColor(c) == Brightness.light ? AppColors.lightInk : Colors.white,
                              size: 20,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),

        // 3. Yazı Boyutu
        _HeaderRow(
          label: AppI18n.t(context, 'YAZI BOYUTU', 'TEXT SIZE'),
          value: sizes.firstWhere((s) => (s.$2 - appearance.textScale).abs() < 0.02, orElse: () => sizes[1]).$1,
          muted: muted,
          accent: scheme.primary,
        ),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 0; i < sizes.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(uiRadiusFor(appearance.uiStyle)),
                onTap: () => ref.read(appearanceProvider.notifier).setTextScale(sizes[i].$2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(uiRadiusFor(appearance.uiStyle)),
                    border: Border.all(
                      color: (sizes[i].$2 - appearance.textScale).abs() < 0.02 ? scheme.primary : border,
                      width: (sizes[i].$2 - appearance.textScale).abs() < 0.02 ? 1.8 : 1,
                    ),
                  ),
                  child: Column(children: [
                    Text('Aa', style: TextStyle(fontSize: 13 + i * 2.0, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(sizes[i].$1, style: TextStyle(fontSize: 10.5, color: muted)),
                  ]),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 18),

        // 4. Arayüz Stili
        _HeaderRow(
          label: AppI18n.t(context, 'ARAYÜZ STİLİ', 'UI STYLE'),
          value: styles.firstWhere((s) => s.$2 == appearance.uiStyle).$1,
          muted: muted,
          accent: scheme.primary,
        ),
        const SizedBox(height: 8),
        Row(children: [
          for (var i = 0; i < styles.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(uiRadiusFor(appearance.uiStyle)),
                onTap: () => ref.read(appearanceProvider.notifier).setUiStyle(styles[i].$2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(uiRadiusFor(appearance.uiStyle)),
                    border: Border.all(
                      color: appearance.uiStyle == styles[i].$2 ? scheme.primary : border,
                      width: appearance.uiStyle == styles[i].$2 ? 1.8 : 1,
                    ),
                  ),
                  child: Column(children: [
                    Container(
                      width: 36,
                      height: 22,
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(styles[i].$3),
                        border: Border.all(color: scheme.primary, width: 1.4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(styles[i].$1, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 18),

        // 5. Dil (TR / EN)
        AuraCard(
          tint: scheme.primary,
          variant: 2,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: ListTile(
              leading: Icon(Icons.translate_rounded, color: scheme.primary),
              title: Text(AppI18n.t(context, 'Uygulama Dili', 'App Language'), style: const TextStyle(fontWeight: FontWeight.w600)),
              trailing: SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: const [
                  ButtonSegment(value: 'tr', label: Text('Türkçe')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {lang == 'en' ? 'en' : 'tr'},
                onSelectionChanged: (s) => ref.read(localeProvider.notifier).setLanguage(s.first),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        OutlinedButton.icon(
          onPressed: () {
            ref.read(appearanceProvider.notifier).reset();
            ref.read(themeModeProvider.notifier).setMode(ThemeMode.light);
          },
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(AppI18n.t(context, 'Varsayılan Görünüme Dön', 'Reset to Default')),
        ),
      ]),
        ),
      ]),
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({
    required this.label,
    required this.value,
    required this.muted,
    required this.accent,
  });

  final String label;
  final String value;
  final Color muted;
  final Color accent;

  @override
  Widget build(BuildContext context) => Row(children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.7, color: muted),
        ),
        const Spacer(),
        Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
      ]);
}
