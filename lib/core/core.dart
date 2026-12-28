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
/// Şık, göz yormayan, sakin ve kurumsal **cepteYURT** renk paleti.
class AppColors {
  static const primary = Color(0xFF1F5E63); // Derin sakin teal-slate
  static const primarySoft = Color(0xFF2E7277);
  static const apricot = Color(0xFFA0631E); // Dengeli, yüksek kontrastlı Malatya kayısısı
  static const official = Color(0xFF1F5E63);
  static const community = Color(0xFF525B84); // Sakin indigo-slate
  static const info = Color(0xFF3B6B8C); // Dingin arduvaz mavisi
  static const danger = Color(0xFFA64545); // Yumuşak kiremit kırmızı
  static const success = Color(0xFF2E6F56); // Adaçayı yeşili
  static const neutral = Color(0xFF52606D);

  // Açık tema yüzey & metin tonları
  static const lightBg = Color(0xFFF5F7F8);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFE5EBEF);
  static const lightInk = Color(0xFF1C2730);
  static const lightMuted = Color(0xFF5E6E7A);

  // Koyu tema yüzey & metin tonları
  static const darkBg = Color(0xFF0F151A);
  static const darkSurface = Color(0xFF172027);
  static const darkBorder = Color(0xFF26323C);
  static const darkInk = Color(0xFFE6EDF2);
  static const darkMuted = Color(0xFF97A7B4);
}

Color subtleBorderColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? AppColors.darkBorder : AppColors.lightBorder;

Color mutedTextColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark ? AppColors.darkMuted : AppColors.lightMuted;

enum AppUiStyle { rounded, soft, crisp }

double uiRadiusFor(AppUiStyle style) => switch (style) {
      AppUiStyle.rounded => 22.0,
      AppUiStyle.soft => 14.0,
      AppUiStyle.crisp => 4.0,
    };

double themeRadius(BuildContext context, {double fallback = 14.0}) {
  final shape = Theme.of(context).cardTheme.shape;
  if (shape is RoundedRectangleBorder) {
    return shape.borderRadius.resolve(Directionality.of(context)).topLeft.x;
  }
  return fallback;
}

const List<Color> appThemeSwatches = [
  Color(0xFF1F5E63), // Teal-Slate (varsayılan)
  Color(0xFF346282), // Arduvaz Mavi
  Color(0xFF4B547D), // Sakin İndigo
  Color(0xFF29664E), // Adaçayı Yeşil
  Color(0xFFA0631E), // Malatya Kayısısı
];

Color _contrastOn(Color bg) =>
    ThemeData.estimateBrightnessForColor(bg) == Brightness.dark ? Colors.white : AppColors.lightInk;

ThemeData buildTheme({
  Brightness brightness = Brightness.light,
  Color seedColor = AppColors.primary,
  AppUiStyle uiStyle = AppUiStyle.soft,
}) {
  final isDark = brightness == Brightness.dark;
  final bg = isDark ? AppColors.darkBg : AppColors.lightBg;
  final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
  final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
  final ink = isDark ? AppColors.darkInk : AppColors.lightInk;
  final muted = isDark ? AppColors.darkMuted : AppColors.lightMuted;
  final radius = uiRadiusFor(uiStyle);
  final primary = isDark ? Color.lerp(seedColor, Colors.white, 0.34)! : seedColor;
  final onPrimary = _contrastOn(primary);
  final secondary = isDark ? const Color(0xFFE0AC6D) : AppColors.apricot;
  final onSecondary = _contrastOn(secondary);
  final filledBg = isDark ? primary : seedColor;
  final filledFg = _contrastOn(filledBg);

  final baseScheme = ColorScheme.fromSeed(
    seedColor: seedColor,
    secondary: AppColors.apricot,
    brightness: brightness,
  );
  final scheme = baseScheme.copyWith(
    primary: primary,
    onPrimary: onPrimary,
    primaryContainer: primary.withValues(alpha: isDark ? 0.22 : 0.12),
    onPrimaryContainer: isDark ? ink : seedColor,
    secondary: secondary,
    onSecondary: onSecondary,
    secondaryContainer: secondary.withValues(alpha: isDark ? 0.22 : 0.14),
    onSecondaryContainer: isDark ? ink : AppColors.apricot,
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: muted,
    outlineVariant: border,
    error: isDark ? const Color(0xFFE08585) : AppColors.danger,
    onError: isDark ? AppColors.lightInk : Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: bg,
    dividerColor: border,
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      scrolledUnderElevation: 0,
      elevation: 0,
      backgroundColor: bg,
      foregroundColor: ink,
      titleTextStyle: TextStyle(
        color: ink,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      iconTheme: IconThemeData(color: ink, size: 22),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: surface,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: border, width: 1),
      ),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(24)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: muted,
      textColor: ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primary, width: 1.4),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: filledBg,
        foregroundColor: filledFg,
        minimumSize: const Size.fromHeight(48),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular((radius - 2).clamp(6.0, 18.0))),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: filledBg,
      foregroundColor: filledFg,
      elevation: 2,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return isDark ? ink : seedColor;
          return ink;
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return primary.withValues(alpha: isDark ? 0.24 : 0.14);
          return surface;
        }),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: surface,
      selectedColor: primary.withValues(alpha: isDark ? 0.24 : 0.12),
      side: BorderSide(color: border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      labelStyle: TextStyle(fontSize: 12.5, color: ink, fontWeight: FontWeight.w500),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 66,
      elevation: 0,
      backgroundColor: surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: primary.withValues(alpha: isDark ? 0.24 : 0.11),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? primary : muted,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          size: 22,
          color: selected ? primary : muted,
        );
      }),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: primary,
      unselectedLabelColor: muted,
      indicatorColor: primary,
      dividerColor: border,
      labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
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
bool isNetworkError(Object e) {
  final raw = e.toString().toLowerCase();
  return raw.contains('socketexception') ||
      raw.contains('failed host lookup') ||
      raw.contains('clientexception') ||
      raw.contains('network is unreachable') ||
      raw.contains('connection refused') ||
      raw.contains('connection reset') ||
      raw.contains('connection closed') ||
      raw.contains('connection timed out') ||
      raw.contains('timed out') ||
      raw.contains('timeoutexception') ||
      raw.contains('handshakeexception') ||
      raw.contains('xmlhttprequest') ||
      raw.contains('failed to fetch') ||
      raw.contains('authretryablefetchexception') ||
      raw.contains('no address associated with hostname') ||
      raw.contains('software caused connection abort') ||
      raw.contains('broken pipe') ||
      raw.contains('httpexception');
}

String errorMessage(Object e) {
  if (isNetworkError(e)) {
    return 'İnternet bağlantınızı kontrol edin ve tekrar deneyin.';
  }
  if (e is PostgrestException) {
    final m = e.message.toLowerCase();
    if (m.contains('jwt expired')) {
      return 'Oturumunuzun süresi doldu, lütfen yeniden giriş yapın.';
    }
    if (m.contains('duplicate key')) {
      return 'Bu kayıt zaten mevcut.';
    }
    if (m.contains('row-level security') || m.contains('permission denied')) {
      return 'Bu işlem için yetkiniz bulunmuyor.';
    }
    if (m.contains('invalid input syntax') ||
        m.contains('relation "') ||
        m.contains('column "') ||
        m.contains('violates ')) {
      return 'İşlem şu anda gerçekleştirilemedi. Lütfen bilgilerinizi kontrol edip tekrar deneyin.';
    }
    return e.message;
  }
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('signups not allowed for otp')) {
      return 'Bu e-posta ile kayıt bulunamadı. İlk kayıt için "İlk Kayıt" sekmesini (GSB Wi-Fi) kullanın.';
    }
    if (m.contains('invalid login credentials')) {
      return 'E-posta veya şifre hatalı.';
    }
    if (m.contains('email not confirmed')) {
      return 'E-posta adresiniz henüz doğrulanmamış. Gelen kutunuzdaki 6 haneli kodu onaylayın.';
    }
    if (m.contains('token has expired') || m.contains('otp_expired') || m.contains('invalid otp')) {
      return 'Doğrulama kodu geçersiz veya süresi dolmuş. Tekrar kod isteyin.';
    }
    if (m.contains('already registered')) {
      return 'Bu e-posta adresi zaten kayıtlı. "Giriş Yap" sekmesinden giriş yapabilirsiniz.';
    }
    if (m.contains('for security purposes') ||
        m.contains('only request this after') ||
        m.contains('rate limit') ||
        m.contains('over_email_send_rate_limit') ||
        m.contains('too many requests')) {
      final secMatch = RegExp(r'after\s+(\d+)\s+second').firstMatch(m);
      if (secMatch != null) {
        final secs = secMatch.group(1);
        return 'Kısa süre önce kod gönderildi. Yeni kod için $secs saniye sonra tekrar deneyebilirsiniz.';
      }
      return 'Kısa süre önce kod gönderildi. Lütfen biraz bekleyip tekrar deneyin.';
    }
    return e.message;
  }
  if (e is StorageException) {
    final m = e.message.toLowerCase();
    if (m.contains('payload too large') || m.contains('size')) {
      return 'Dosya boyutu çok büyük. Lütfen daha küçük bir görsel seçin.';
    }
    return 'Dosya yüklenemedi. İnternet bağlantınızı kontrol edip tekrar deneyin.';
  }
  final cleaned = e.toString().replaceFirst('Exception: ', '').trim();
  final lower = cleaned.toLowerCase();
  if (cleaned.isEmpty ||
      lower.contains('exception') ||
      lower.contains('errno =') ||
      lower.contains('uri=') ||
      lower.contains('statuscode') ||
      lower.contains('stacktrace')) {
    return 'İşlem tamamlanamadı. İnternet bağlantınızı kontrol edip tekrar deneyin.';
  }
  return cleaned;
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
        loading: () => const _AuraSkeletonLoading(),
        error: (e, _) {
          final netErr = isNetworkError(e);
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(
                  netErr ? Icons.wifi_off_rounded : Icons.error_outline,
                  size: 42,
                  color: netErr ? AppColors.apricot : AppColors.danger,
                ),
                const SizedBox(height: 10),
                Text(errorMessage(e), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (onRetry != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Tekrar dene')),
                ],
              ]),
            ),
          );
        },
      );
}

bool isTrustRestricted(int trustScore) => trustScore <= 50;

/// Güven skoru <= 50 olan kullanıcıyı **Okuyucu Modu** konusunda bilgilendirir ve yazma/katılım işlemini durdurur.
bool guardTrustAction(
  BuildContext context,
  int trustScore, {
  String? actionLabel,
  String? latestReason,
}) {
  if (!isTrustRestricted(trustScore)) return true;
  final action = (actionLabel != null && actionLabel.isNotEmpty) ? actionLabel : 'Bu işlem';
  final reasonNote = (latestReason != null && latestReason.trim().isNotEmpty)
      ? '\n\nSon ihlal notu: ${latestReason.trim()}'
      : '';
  showDialog<void>(
    context: context,
    builder: (d) => AlertDialog(
      icon: const Icon(Icons.gpp_bad_rounded, color: AppColors.danger, size: 36),
      title: const Text('Okuyucu Modu Aktif', style: TextStyle(fontWeight: FontWeight.w800)),
      content: Text(
        'Güven skorun $trustScore/100 (50 ve altı) olduğu için "$action" geçici olarak kısıtlandı.\n\n'
        'Yurt duyurularını, menüleri ve içerikleri yalnızca okuyucu modunda görüntüleyebilirsin; yorum yapma, puanlama, ilan açma, mesaj gönderme ve turnuva başvurusu kapalıdır.$reasonNote',
      ),
      actions: [
        FilledButton(onPressed: () => Navigator.pop(d), child: const Text('Anladım')),
      ],
    ),
  );
  return false;
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.message, this.icon = Icons.inbox_outlined, this.action});
  final String message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final muted = mutedTextColor(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 52, color: muted.withValues(alpha: 0.45)),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: muted)),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ]),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(
    this.title, {
    super.key,
    this.trailing,
    this.icon,
    this.padding = const EdgeInsets.fromLTRB(16, 20, 16, 8),
  });
  final String title;
  final Widget? trailing;
  final IconData? icon;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
        padding: padding,
        child: Row(children: [
          if (icon != null) ...[
            Icon(icon, size: 17, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 7),
          ],
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.1,
                    fontSize: 15,
                  ),
            ),
          ),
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgAlpha = isDark ? 0.24 : 0.1;
    final effectiveText = (color == Colors.white)
        ? Colors.white
        : (isDark ? Color.lerp(color, Colors.white, 0.58)! : color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: (color == Colors.white ? Colors.white : color).withValues(alpha: color == Colors.white ? 0.18 : bgAlpha),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: effectiveText), const SizedBox(width: 3)],
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 10.5, color: effectiveText, fontWeight: FontWeight.w700, letterSpacing: 0.1),
          ),
        ),
      ]),
    );
  }
}

Color statusColor(String s) => switch (s) {
      'iletildi' => AppColors.neutral,
      'inceleniyor' => AppColors.apricot,
      'isleme_alindi' => AppColors.info,
      'cozuldu' => AppColors.success,
      _ => AppColors.neutral,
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

class _AuraSkeletonLoading extends StatefulWidget {
  const _AuraSkeletonLoading();

  @override
  State<_AuraSkeletonLoading> createState() => _AuraSkeletonLoadingState();
}

class _AuraSkeletonLoadingState extends State<_AuraSkeletonLoading>
    with SingleTickerProviderStateMixin {
  AnimationController? _ctrl;

  bool get _isTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  @override
  void initState() {
    super.initState();
    if (!_isTest) {
      _ctrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 950),
      )..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? const Color(0xFF222D36) : const Color(0xFFE6ECEF);
    final hi = isDark ? const Color(0xFF2E3B46) : const Color(0xFFF2F6F8);

    Widget buildCards(double t) {
      final fill = Color.lerp(base, hi, t)!;
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 2; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: subtleBorderColor(context)),
                ),
                child: Row(children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(12)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        height: 13,
                        width: 150,
                        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(6)),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 10,
                        width: double.infinity,
                        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(6)),
                      ),
                    ]),
                  ),
                ]),
              ),
            ],
          ],
        ),
      );
    }

    if (_ctrl == null || MediaQuery.disableAnimationsOf(context)) {
      return buildCards(0.35);
    }
    return AnimatedBuilder(
      animation: _ctrl!,
      builder: (_, _) => buildCards(_ctrl!.value),
    );
  }
}
