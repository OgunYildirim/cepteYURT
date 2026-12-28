import 'package:flutter/material.dart';

/// Her ana ekrana farklı ama temayla uyumlu görsel aura kazandıran dalga stilleri.
enum AuraStyle {
  /// Soldan sağa zarif alçalan dalga + sol üst yumuşak ışıltı.
  leftSweep,

  /// Sağdan sola kavisli akış + sağ üst ışıltı.
  rightSwoop,

  /// Ortadan simetrik kemer + iki yan aura.
  centerArch,

  /// Köşeden diyagonal zarif kavis + köşe ışıltısı.
  diagonalGlow,
}

Color auraHeaderBaseColor(BuildContext context, Color seedColor) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return Color.lerp(seedColor, Colors.black, isDark ? 0.22 : 0.0)!;
}

/// Taşma yapmayan, içeriğe göre doğal yükseklik alan dalgalı ve auralı başlık.
class AuraHeader extends StatelessWidget {
  const AuraHeader({
    super.key,
    required this.style,
    required this.seedColor,
    required this.child,
    this.height = 84,
  });

  final AuraStyle style;
  final Color seedColor;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    final base = auraHeaderBaseColor(context, seedColor);
    final deep = Color.lerp(base, Colors.black, 0.18)!;
    final topPad = MediaQuery.of(context).padding.top;

    final orbAlignment = switch (style) {
      AuraStyle.leftSweep => const Alignment(-0.85, -0.7),
      AuraStyle.rightSwoop => const Alignment(0.85, -0.65),
      AuraStyle.centerArch => const Alignment(0.0, -0.85),
      AuraStyle.diagonalGlow => const Alignment(0.75, 0.35),
    };

    return Stack(children: [
      // Arka katman dalga (yumuşak derin aura)
      Positioned.fill(
        child: ClipPath(
          clipper: _AuraClipper(style: style, isBack: true),
          child: Container(color: base.withValues(alpha: 0.26)),
        ),
      ),
      // Ön ana dalga + ambiyans ışıltısı
      Positioned.fill(
        bottom: 9,
        child: ClipPath(
          clipper: _AuraClipper(style: style, isBack: false),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: switch (style) {
                  AuraStyle.leftSweep => [base, deep],
                  AuraStyle.rightSwoop => [deep, base],
                  AuraStyle.centerArch => [base, Color.lerp(base, deep, 0.65)!],
                  AuraStyle.diagonalGlow => [Color.lerp(base, Colors.black, 0.08)!, deep],
                },
                begin: style == AuraStyle.rightSwoop ? Alignment.topRight : Alignment.topLeft,
                end: style == AuraStyle.rightSwoop ? Alignment.bottomLeft : Alignment.bottomRight,
              ),
            ),
            child: Align(
              alignment: orbAlignment,
              child: IgnorePointer(
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.14),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      // Doğal yükseklik veren içerik (asla overflow üretmez)
      Padding(
        padding: EdgeInsets.fromLTRB(14, topPad + 10, 14, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: (height - 34).clamp(44.0, 220.0)),
          child: Align(alignment: Alignment.centerLeft, child: child),
        ),
      ),
    ]);
  }
}

/// Alt modül ekranları için geri düğmeli, aksiyonlu ve taşmasız auralı üst bar.
class AuraModuleHeader extends StatelessWidget {
  const AuraModuleHeader({
    super.key,
    required this.title,
    required this.style,
    required this.seedColor,
    this.subtitle,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final String? subtitle;
  final AuraStyle style;
  final Color seedColor;
  final List<Widget> actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return AuraHeader(
      style: style,
      seedColor: seedColor,
      height: bottom != null ? 132 : 84,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                ],
              ),
            ),
            ...actions,
          ]),
          if (bottom != null) ...[
            const SizedBox(height: 10),
            bottom!,
          ],
        ],
      ),
    );
  }
}

class _AuraClipper extends CustomClipper<Path> {
  const _AuraClipper({required this.style, required this.isBack});
  final AuraStyle style;
  final bool isBack;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final p = Path();

    switch (style) {
      case AuraStyle.leftSweep:
        if (isBack) {
          p.lineTo(0, h - 8);
          p.quadraticBezierTo(w * 0.35, h - 28, w * 0.72, h - 6);
          p.quadraticBezierTo(w * 0.9, h + 2, w, h - 14);
        } else {
          p.lineTo(0, h - 18);
          p.quadraticBezierTo(w * 0.3, h + 2, w * 0.65, h - 14);
          p.quadraticBezierTo(w * 0.88, h - 24, w, h - 6);
        }
      case AuraStyle.rightSwoop:
        if (isBack) {
          p.lineTo(0, h - 16);
          p.quadraticBezierTo(w * 0.25, h + 2, w * 0.58, h - 10);
          p.quadraticBezierTo(w * 0.85, h - 26, w, h - 8);
        } else {
          p.lineTo(0, h - 6);
          p.quadraticBezierTo(w * 0.2, h - 24, w * 0.52, h - 10);
          p.quadraticBezierTo(w * 0.8, h + 2, w, h - 18);
        }
      case AuraStyle.centerArch:
        if (isBack) {
          p.lineTo(0, h - 18);
          p.quadraticBezierTo(w * 0.5, h + 4, w, h - 18);
        } else {
          p.lineTo(0, h - 10);
          p.quadraticBezierTo(w * 0.5, h - 26, w, h - 10);
        }
      case AuraStyle.diagonalGlow:
        if (isBack) {
          p.lineTo(0, h - 2);
          p.cubicTo(w * 0.35, h - 10, w * 0.65, h - 28, w, h - 16);
        } else {
          p.lineTo(0, h - 10);
          p.cubicTo(w * 0.32, h - 24, w * 0.68, h - 2, w, h - 20);
        }
    }

    p.lineTo(w, 0);
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant _AuraClipper oldClipper) =>
      oldClipper.style != style || oldClipper.isBack != isBack;
}

/// Kart widget'larına Login ekranındaki gibi üst kısımda zarif 2 katmanlı dalga deseni ekler;
/// kartın gövdesi temiz beyaz/yüzey renginde kalır.
class AuraCard extends StatelessWidget {
  const AuraCard({
    super.key,
    required this.tint,
    required this.child,
    this.variant = 0,
    this.onTap,
    this.borderRadius,
  });

  final Color tint;
  final Widget child;
  final int variant;
  final VoidCallback? onTap;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = Theme.of(context).colorScheme.surface;
    final border = isDark ? const Color(0xFF26323C) : const Color(0xFFE5EBEF);
    final style = AuraStyle.values[variant % AuraStyle.values.length];
    final waveColor = isDark ? Color.lerp(tint, Colors.black, 0.25)! : tint;
    final cardShape = Theme.of(context).cardTheme.shape;
    final themeRad = cardShape is RoundedRectangleBorder
        ? cardShape.borderRadius.resolve(Directionality.of(context)).topLeft.x
        : 14.0;
    final effectiveRadius = borderRadius ?? themeRad;

    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(effectiveRadius),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(effectiveRadius),
        onTap: onTap,
        child: Stack(children: [
          // Üst kısımda Login ekranı tarzı 2 katmanlı mini dalga şeridi; alt gövde temiz beyaz kalır
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 22,
            child: IgnorePointer(
              child: Stack(children: [
                Positioned.fill(
                  child: ClipPath(
                    clipper: _AuraClipper(style: style, isBack: true),
                    child: Container(color: waveColor.withValues(alpha: isDark ? 0.22 : 0.12)),
                  ),
                ),
                Positioned.fill(
                  bottom: 4,
                  child: ClipPath(
                    clipper: _AuraClipper(style: style, isBack: false),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            waveColor.withValues(alpha: isDark ? 0.45 : 0.24),
                            waveColor.withValues(alpha: isDark ? 0.28 : 0.14),
                          ],
                          begin: style == AuraStyle.rightSwoop ? Alignment.topRight : Alignment.topLeft,
                          end: style == AuraStyle.rightSwoop ? Alignment.bottomLeft : Alignment.bottomRight,
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: child,
          ),
        ]),
      ),
    );
  }
}
