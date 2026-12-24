import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

typedef Edge = (double, double, double, double);

class Fold {
  const Fold(this.edge, this.tint);
  final Edge edge;
  final (Color, Color) tint;
}

/// cepteYURT Giriş ekranı ipek katmanları (arkadan öne):
/// Koyu teal zemin, canlı deniz yeşili, yumuşak adaçayı ve sıcak kayısı vurguları.
const cepteLoginFolds = [
  Fold((-0.6, -0.6, -0.6, -0.6), (Color(0xFF0E3B39), Color(0xFF092A28))),
  Fold((0.42, 0.66, -0.18, -0.10), (Color(0xFF175854), Color(0xFF0F3F3C))),
  Fold((0.46, 0.72, -0.02, 0.06), (Color(0xFF237B75), Color(0xFF16524E))),
  Fold((0.50, 0.78, 0.15, 0.22), (Color(0xFF56B3A9), Color(0xFF237B75))),
  Fold((0.54, 0.83, 0.31, 0.39), (Color(0xFFF1B888), Color(0xFFD97736))),
  Fold((0.58, 0.88, 0.46, 0.56), (Color(0xFF83C5BE), Color(0xFF3E8E87))),
  Fold((0.62, 0.94, 0.60, 0.74), (Color(0xFF164E4B), Color(0xFF0B2F2D))),
];

/// İlk Kayıt ekranına geçerken alttan yükselen ve Giriş ekranının ters çaprazına
/// (sol üstten sağ alta) akışkan biçimde yayılan ipek katmanları.
const cepteSignUpFolds = [
  Fold((-0.6, -0.6, -0.6, -0.6), (Color(0xFF0E3B39), Color(0xFF092A28))),
  Fold((-0.10, -0.18, 0.66, 0.42), (Color(0xFF175854), Color(0xFF0F3F3C))),
  Fold((0.06, -0.02, 0.72, 0.46), (Color(0xFF237B75), Color(0xFF16524E))),
  Fold((0.22, 0.15, 0.78, 0.50), (Color(0xFF56B3A9), Color(0xFF237B75))),
  Fold((0.39, 0.31, 0.83, 0.54), (Color(0xFFF1B888), Color(0xFFD97736))),
  Fold((0.56, 0.46, 0.88, 0.58), (Color(0xFF83C5BE), Color(0xFF3E8E87))),
  Fold((0.74, 0.60, 0.94, 0.62), (Color(0xFF164E4B), Color(0xFF0B2F2D))),
];

class SilkMotion {
  SilkMotion({
    required this.idle,
    this.rise = kAlwaysCompleteAnimation,
    required this.surge,
    required this.pull,
    required this.pullAt,
  });

  final Animation<double> idle;
  final Animation<double> rise;
  final Animation<double> surge;
  final Animation<double> pull;
  final ValueGetter<double> pullAt;

  late final Listenable frames = Listenable.merge([idle, rise, surge, pull]);
}

typedef Drape = ({double height, double lift});

/// Akıcı ipek katmanları — tüm kimlik doğrulama sahnelerinin arka planı.
class Silk extends StatelessWidget {
  const Silk({
    super.key,
    required this.folds,
    required this.drape,
    required this.motion,
    this.ground,
    this.source,
    this.ease = Curves.easeInOutCubic,
    this.curl = 0,
  });

  final List<Fold> folds;
  final Drape drape;
  final SilkMotion motion;
  final Color? ground;
  final double? source;
  final Curve ease;
  final double curl;

  static const loginReach = 0.76;

  void paint(Canvas canvas, Size size) => _SilkPainter(this).paint(canvas, size);

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(painter: _SilkPainter(this), size: Size.infinite),
      );
}

class SilkEdge {
  const SilkEdge(this._handles, this._width, this._drape);
  final List<double> _handles;
  final double _width;
  final double _drape;

  (Offset, Offset) get slope {
    final top = _handles.reduce(math.min);
    final reach = math.max(_drape * 0.62, _handles.reduce(math.max) - top);
    return (Offset(_width, top), Offset(_width * 0.30, top + reach));
  }

  Path get _path {
    final [a, b, c, d] = _handles;
    return Path()
      ..moveTo(0, a)
      ..cubicTo(_width / 3, b, _width * 2 / 3, c, _width, d);
  }
}

class _SilkPainter extends CustomPainter {
  _SilkPainter(this.silk) : super(repaint: silk.motion.frames);
  final Silk silk;

  @override
  void paint(Canvas canvas, Size size) {
    final Silk(:folds, :motion, :ground) = silk;
    if (ground case final color?) {
      canvas.drawRect(Offset.zero & size, Paint()..color = color);
    }
    if (motion.rise.value <= 0) return;
    for (var i = 0; i < folds.length; i++) {
      _fold(canvas, size, i);
    }
  }

  void _fold(Canvas canvas, Size size, int i) {
    final edge = _edge(i, size);
    final (from, to) = edge.slope;
    final (first, second) = silk.folds[i].tint;
    canvas.drawPath(
      edge._path
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..shader = ui.Gradient.linear(from, to, [first, second]),
    );
  }

  SilkEdge _edge(int i, Size size) {
    final (a, b, c, d) = silk.folds[i].edge;
    return SilkEdge(
      [for (final (k, at) in [a, b, c, d].indexed) _height(at, i, k, size)],
      size.width,
      silk.drape.height,
    );
  }

  double _height(double at, int i, int k, Size size) {
    final Silk(:folds, :drape, :motion, :source, :ease, :curl) = silk;
    var rest = at * drape.height - drape.lift;
    final rise = motion.rise.value;
    if (rise < 1) {
      final late = 0.33 * i / (folds.length - 1) + 0.05 * k;
      final own = ((rise - late) / 0.52).clamp(0.0, 1.0);
      final below = source ?? size.height * (1.12 + 0.05 * i);
      rest = below + (rest - below) * ease.transform(own);
      final lean = switch (k) {
        1 => -1,
        2 => 1,
        _ => 0,
      };
      rest += lean * curl * math.sin(math.pi * own);
    }

    const tau = 2 * math.pi;
    final air = math.sin(tau * (motion.idle.value * (2 + k % 2) + i * 0.09 + k * 0.23)) * (5 + i * 1.6);
    final local = ((motion.surge.value * 1.5 - 0.12 * k - 0.03 * i) / 0.95).clamp(0.0, 1.0);
    final wave = math.sin(tau * local) * math.sin(math.pi * local) * 58;
    final away = k / 3 - motion.pullAt();
    final held = motion.pull.value * math.exp(-away * away / 0.10) * (0.35 + 0.11 * i);

    return rest + air - wave + held;
  }

  @override
  bool shouldRepaint(_SilkPainter old) =>
      old.silk.motion != silk.motion ||
      old.silk.drape != silk.drape ||
      old.silk.folds != silk.folds ||
      old.silk.ground != silk.ground ||
      old.silk.source != silk.source;

  @override
  bool hitTest(Offset position) => true;
}
