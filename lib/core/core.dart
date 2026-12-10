import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ------------------------------------------------------------------ Yapılandırma
/// Çalıştırırken: flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
class AppConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}

// ------------------------------------------------------------------ Tema
class AppColors {
  static const primary = Color(0xFF0F766E);
  static const apricot = Color(0xFFF59E0B); // Malatya kayısısı
  static const official = Color(0xFF0F766E);
  static const community = Color(0xFF7C3AED);
  static const danger = Color(0xFFDC2626);
  static const success = Color(0xFF16A34A);
}

ThemeData buildTheme({Brightness brightness = Brightness.light}) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    secondary: AppColors.apricot,
    brightness: brightness,
  );
  final bg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF6F8F8);
  final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(centerTitle: false, scrolledUnderElevation: 0, backgroundColor: bg),
    cardTheme: CardThemeData(
      elevation: 0,
      color: cardBg,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.07)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardBg,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cardBg,
      indicatorColor: AppColors.primary.withValues(alpha: isDark ? 0.28 : 0.14),
    ),
  );
}

// ------------------------------------------------------------------ Biçimlendirme
final _fDate = DateFormat('d MMMM y', 'tr_TR');
final _fShortDate = DateFormat('d MMM', 'tr_TR');
final _fDateTime = DateFormat('d MMM, HH:mm', 'tr_TR');
final _fTime = DateFormat('HH:mm', 'tr_TR');
final _fWeekday = DateFormat('EEE', 'tr_TR');
final _fPrice = NumberFormat.currency(locale: 'tr_TR', symbol: '₺', decimalDigits: 0);

String fmtDate(DateTime d) => _fDate.format(d);
String fmtShortDate(DateTime d) => _fShortDate.format(d);
String fmtDateTime(DateTime d) => _fDateTime.format(d);
String fmtTime(DateTime d) => _fTime.format(d);
String fmtWeekday(DateTime d) => _fWeekday.format(d);
String fmtPrice(num v) => _fPrice.format(v);
String isoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

String timeAgo(DateTime d) {
  final diff = DateTime.now().difference(d);
  if (diff.inMinutes < 1) return 'şimdi';
  if (diff.inMinutes < 60) return '${diff.inMinutes} dk önce';
  if (diff.inHours < 24) return '${diff.inHours} sa önce';
  if (diff.inDays < 7) return '${diff.inDays} gün önce';
  return fmtShortDate(d);
}

String fmtDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  if (h > 0) return '$h sa $m dk';
  if (m > 0) return '$m dk';
  return '${d.inSeconds} sn';
}

// ------------------------------------------------------------------ Yardımcılar
String errorMessage(Object e) {
  if (e is PostgrestException) return e.message;
  if (e is AuthException) return e.message;
  if (e is StorageException) return e.message;
  return e.toString().replaceFirst('Exception: ', '');
}

void toast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? AppColors.danger : null,
    ));
}

/// Bir işlemi çalıştırır; hata olursa kullanıcıya gösterir. Başarıda true döner.
Future<bool> run(BuildContext context, Future<dynamic> Function() action, {String? success}) async {
  try {
    await action();
    if (context.mounted && success != null) toast(context, success);
    return true;
  } catch (e) {
    if (context.mounted) toast(context, errorMessage(e), error: true);
    return false;
  }
}

Future<bool> confirm(BuildContext context, String title, {String? body, String ok = 'Evet'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: body == null ? null : Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(80, 40)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

// ------------------------------------------------------------------ Ortak widget'lar
class AsyncView<T> extends StatelessWidget {
  const AsyncView({super.key, required this.value, required this.builder, this.onRetry});
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => value.when(
        data: builder,
        loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline, size: 40, color: AppColors.danger),
              const SizedBox(height: 8),
              Text(errorMessage(e), textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Tekrar dene')),
              ],
            ]),
          ),
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined, this.action});
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Colors.black26),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing, this.padding = const EdgeInsets.fromLTRB(16, 20, 16, 8)});
  final String title;
  final Widget? trailing;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          ?trailing,
        ]),
      );
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.primary, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 3)],
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600))),
        ]),
      );
}

Color statusColor(String s) => switch (s) {
      'iletildi' => Colors.blueGrey,
      'inceleniyor' => AppColors.apricot,
      'isleme_alindi' => Colors.blue,
      'cozuldu' => AppColors.success,
      _ => Colors.grey,
    };

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key});
  @override
  Widget build(BuildContext context) => const Tooltip(
        message: 'Doğrulanmış Öğrenci',
        child: Icon(Icons.verified, size: 16, color: AppColors.primary),
      );
}

/// Liste içi yatay sekme seçici
class ChipBar<T> extends StatelessWidget {
  const ChipBar({super.key, required this.options, required this.selected, required this.onSelected, required this.label});
  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) label;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: options.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, i) => ChoiceChip(
            label: Text(label(options[i])),
            selected: options[i] == selected,
            onSelected: (_) => onSelected(options[i]),
          ),
        ),
      );
}
