import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Form sayfasının üst kenarını çizer: Giriş ekranında yumuşak S eğrisi,
/// İlk Kayıt ekranında yuvarlak omuzlu yükselen sayfa, arada soldan sağa kayan dalga tepesi.
class SheetClipper extends CustomClipper<Path> {
  SheetClipper({
    required this.open,
    required this.turn,
    required this.overhang,
    required this.lift,
  }) : super(reclip: Listenable.merge([open, turn]));

  final Animation<double> open;
  final Animation<double> turn;
  final double overhang;
  final double lift;

  static const sway = 24.0;
  static const signUpSway = 18.0;
  static const crest = 34.0;
  static const _bend = 84.0;
  static const _lead = 54.0;
  static const _lag = 0.45;

  @override
  Path getClip(Size size) {
    final path = switch (turn.value) {
      <= 0 => _login(size.width),
      >= 1 => _signUp(size.width),
      final t => _between(size.width, t),
    };
    return path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  Path _login(double w) {
    final y = overhang;
    final swell = math.sin(math.pi * open.value);
    final bendLift = -swell * _bend * 4 / 3;
    final lead = swell * _lead;
    return Path()
      ..moveTo(0, y + sway)
      ..cubicTo(
        w * 0.44,
        y + sway + bendLift,
        w * 0.50,
        y - sway + bendLift + lead * 0.5,
        w,
        y - sway + lead,
      );
  }

  Path _signUp(double w) {
    final y = overhang - lift;
    return Path()
      ..moveTo(0, y - signUpSway)
      ..cubicTo(
        w * 0.44,
        y - signUpSway,
        w * 0.50,
        y + signUpSway,
        w,
        y + signUpSway,
      );
  }

  Path _between(double w, double t) {
    final path = Path();
    const steps = 64;
    for (var i = 0; i <= steps; i++) {
      final at = i / steps;
      final x = w * at;
      final passed = (t * (1 + _lag) - _lag * at).clamp(0.0, 1.0);
      final swell = math.sin(math.pi * passed);
      final y = ui.lerpDouble(
            overhang + edgeAt(at),
            overhang - lift + _signUpEdgeAt(at),
            Curves.easeInOutQuad.transform(passed),
          )! -
          swell * swell * crest;
      if (i == 0) {
        path.moveTo(0, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path;
  }

  static double _signUpEdgeAt(double at) {
    var u = at;
    for (var i = 0; i < 5; i++) {
      final v = 1 - u;
      final x = 3 * v * v * u * 0.44 + 3 * v * u * u * 0.50 + u * u * u;
      final slope = 3 * v * v * 0.44 + 6 * v * u * (0.50 - 0.44) + 3 * u * u * 0.50;
      u = (u - (x - at) / slope).clamp(0.0, 1.0);
    }
    return -signUpSway * (1 - 2 * u * u * (3 - 2 * u));
  }

  static double edgeAt(double at) {
    var u = at;
    for (var i = 0; i < 5; i++) {
      final v = 1 - u;
      final x = 3 * v * v * u * 0.44 + 3 * v * u * u * 0.50 + u * u * u;
      final slope = 3 * v * v * 0.44 + 6 * v * u * (0.50 - 0.44) + 3 * u * u * 0.50;
      u = (u - (x - at) / slope).clamp(0.0, 1.0);
    }
    return sway * (1 - 2 * u * u * (3 - 2 * u));
  }

  @override
  bool shouldReclip(SheetClipper old) =>
      old.overhang != overhang || old.lift != lift || old.open != open || old.turn != turn;
}

/// Ana sayfa ile arkasındaki renkli katmanları (`sheetTrails`) birlikte taşır.
class TrailingPanel extends StatelessWidget {
  const TrailingPanel({
    super.key,
    required this.motions,
    required this.slide,
    required this.shapes,
    required this.trails,
    required this.child,
  });

  final List<Animation<double>> motions;
  final Animatable<Offset> slide;
  final List<CustomClipper<Path>> shapes;
  final List<Gradient> trails;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        for (var i = trails.length; i >= 1; i--)
          Positioned.fill(
            child: IgnorePointer(
              child: SlideTransition(
                position: motions[i].drive(slide),
                child: ClipPath(
                  clipper: shapes[i],
                  child: DecoratedBox(decoration: BoxDecoration(gradient: trails[i - 1])),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: SlideTransition(
            position: motions[0].drive(slide),
            child: ClipPath(clipper: shapes[0], child: child),
          ),
        ),
      ],
    );
  }
}
