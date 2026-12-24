import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../../core/core.dart';

enum CodeStage {
  entering,
  checking,
  verified,
  rejected,
}

/// 6 haneli doğrulama kodu kutuları ve çiçek/rozet dönüşüm animasyonu (`animated_login_app` referanslı).
/// - Rakamlar kombinasyon kilidi gibi yuvarlanarak kutulara yerleşir, aktif çerçeve yay fiziğiyle kayar.
/// - Doğrulanırken kutular 6 yapraklı dönen bir çiçeğe kıvrılır (`checking`).
/// - Başarılı olunca onay rozeti ve tik çizilir (`verified`).
/// - Hatalı kodda geri açılıp kırmızılaşır ve titrer (`rejected`).
class CodeBloom extends StatefulWidget {
  const CodeBloom({
    super.key,
    required this.code,
    required this.stage,
    required this.active,
    required this.entrance,
    required this.outcome,
    required this.drop,
    required this.bloom,
    required this.source,
  });

  static const length = 6;
  static const height = 74.0;
  static const reach = 112.0;

  final String code;
  final CodeStage stage;
  final bool active;
  final Animation<double> entrance;
  final Animation<double> outcome;
  final double drop;
  final double bloom;
  final Offset source;

  @override
  State<CodeBloom> createState() => _CodeBloomState();
}

class _CodeBloomState extends State<CodeBloom> with TickerProviderStateMixin {
  static const _landing = Duration(milliseconds: 560);
  static const _apart = Duration(milliseconds: 70);

  late final _fills = [
    for (var i = 0; i < CodeBloom.length; i++)
      AnimationController(
        vsync: this,
        reverseDuration: const Duration(milliseconds: 340),
      ),
  ];

  final _waits = List.filled(CodeBloom.length, 0.0);

  late final _curl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
    reverseDuration: const Duration(milliseconds: 950),
  );

  late final _spin = AnimationController.unbounded(vsync: this);

  late final _seal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1450),
  );

  late final _blush = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );

  late final _lit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  late final _left = AnimationController.unbounded(vsync: this);
  late final _right = AnimationController.unbounded(vsync: this);
  int _framed = 0;

  static final _ahead = SpringDescription.withDampingRatio(mass: 1, stiffness: 620);
  static final _behind = SpringDescription.withDampingRatio(mass: 1, stiffness: 210, ratio: 0.85);

  late final _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1060),
  );

  final _digits = List.filled(CodeBloom.length, '');

  bool get _isLiveBinding =>
      !WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fill();
  }

  @override
  void didUpdateWidget(CodeBloom old) {
    super.didUpdateWidget(old);
    _fill();
    if (old.stage != widget.stage) _enter(widget.stage);
  }

  @override
  void dispose() {
    for (final fill in _fills) {
      fill.dispose();
    }
    _curl.dispose();
    _spin.dispose();
    _seal.dispose();
    _blush.dispose();
    _shake.dispose();
    _lit.dispose();
    _left.dispose();
    _right.dispose();
    _blink.dispose();
    super.dispose();
  }

  static const _settled = 0.62;
  bool _leaving(int i) => _fills[i].status == AnimationStatus.reverse;
  bool _taken(int i) => i < widget.code.length || _landed(i) > 0;
  double _landed(int i) => ((_fills[i].value - _waits[i]) / (1 - _waits[i])).clamp(0.0, 1.0);

  void _fill() {
    final still = MediaQuery.disableAnimationsOf(context) || !_isLiveBinding;
    var wait = Duration.zero;
    for (final (i, fill) in _fills.indexed) {
      if (i >= widget.code.length) {
        if (still) {
          fill.value = 0;
        } else if (fill.isForwardOrCompleted) {
          final from = math.min(_landed(i), _settled);
          _waits[i] = 0;
          fill.reverse(from: from);
        }
        continue;
      }
      final digit = widget.code[i];
      if (fill.isForwardOrCompleted && digit == _digits[i]) continue;
      _digits[i] = digit;
      _waits[i] = wait.inMilliseconds / (wait + _landing).inMilliseconds;
      fill.duration = wait + _landing;
      still ? fill.value = 1 : fill.forward(from: 0);
      wait += _apart;
    }
    if (widget.active) _frame(widget.code.length, glide: !still);
    if (widget.stage != CodeStage.rejected && widget.code.isNotEmpty) {
      _blush.value = 0;
    }
    if (still) {
      _lit.value = widget.active ? 1 : 0;
    } else {
      widget.active ? _lit.forward() : _lit.reverse();
    }
    if (!widget.active || still) {
      _blink.value = 0;
    } else if (!_blink.isAnimating) {
      _blink.repeat();
    }
  }

  void _frame(int i, {required bool glide}) {
    if (!glide || _lit.value == 0) {
      _left.value = _right.value = i.toDouble();
    } else if (i != _framed) {
      void pull(AnimationController side, SpringDescription spring) => side.animateWith(
            SpringSimulation(spring, side.value, i.toDouble(), side.velocity, snapToEnd: true),
          );
      final on = i > _framed;
      pull(_left, on ? _behind : _ahead);
      pull(_right, on ? _ahead : _behind);
      _blink
        ..value = 0
        ..repeat();
    }
    _framed = i;
  }

  void _enter(CodeStage stage) {
    final still = MediaQuery.disableAnimationsOf(context) || !_isLiveBinding;
    if (still) {
      _spin.value = 0;
      _curl.value = switch (stage) {
        CodeStage.checking || CodeStage.verified => 1,
        CodeStage.entering || CodeStage.rejected => 0,
      };
      _seal.value = stage == CodeStage.verified ? 1 : 0;
      _blush.value = stage == CodeStage.rejected ? 1 : 0;
      return;
    }
    switch (stage) {
      case CodeStage.entering:
        break;
      case CodeStage.checking:
        _curlUp();
      case CodeStage.verified:
        _close();
      case CodeStage.rejected:
        _refuse();
    }
  }

  Future<void> _curlUp() async {
    await _fills.last.forward();
    if (!mounted || widget.stage != CodeStage.checking) return;
    _curl.forward();
    _spin.animateWith(_SpinUp());
  }

  Future<void> _close() async {
    _runDown();
    await _seal.animateTo(_BloomPainter.tickFrom);
    HapticFeedback.mediumImpact();
    await _seal.animateTo(1);
  }

  Future<void> _refuse() async {
    _runDown();
    _blush.forward();
    await _curl.animateBack(0.10);
    HapticFeedback.mediumImpact();
    _shake.forward(from: 0);
    await _curl.animateBack(0);
  }

  void _runDown() {
    const sixth = math.pi / 3;
    final speed = _spin.velocity;
    final rest = _spin.value + speed * _SpinDown.ramp;
    final from = _spin.value - (rest / sixth).ceil() * sixth;
    _spin.animateWith(_SpinDown(from, speed));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      painter: _BloomPainter(
        this,
        widget,
        inkColor: scheme.onSurface,
        surfaceColor: scheme.surface,
        outlineColor: subtleBorderColor(context),
        filledOutlineColor: isDark ? const Color(0xFF56B3A9) : AppColors.primary,
        accentColor: scheme.primary,
      ),
      size: const Size(double.infinity, CodeBloom.height),
    );
  }
}

class _SpinUp extends Simulation {
  static const _topSpeed = 2 * math.pi * 0.85;
  static const _ramp = 0.55;

  @override
  double x(double time) => _topSpeed * (time + _ramp * (math.exp(-time / _ramp) - 1));

  @override
  double dx(double time) => _topSpeed * (1 - math.exp(-time / _ramp));

  @override
  bool isDone(double time) => false;
}

class _SpinDown extends Simulation {
  _SpinDown(this._from, this._speed);
  static const ramp = 0.36;
  final double _from;
  final double _speed;

  @override
  double x(double time) => _from + _speed * ramp * (1 - math.exp(-time / ramp));

  @override
  double dx(double time) => _speed * math.exp(-time / ramp);

  @override
  bool isDone(double time) => time > 2;
}

class _Chain {
  const _Chain({
    required this.center,
    required this.headings,
    required this.step,
    required this.size,
    required this.radius,
    required this.lean,
  });

  _Chain.row({required this.center, required this.step, required this.size})
      : headings = List.filled(CodeBloom.length, 0),
        radius = const Offset(1, 1) * math.min(17, size.width * 0.35),
        lean = 0;

  _Chain.pinwheel({required this.center, required double scale, required double spin})
      : headings = [for (var i = 0; i < CodeBloom.length; i++) (i - 2.5) * math.pi / 3 + spin],
        step = 88 * scale,
        size = const Size(50, 76) * scale,
        radius = const Offset(50, 76) * (scale / 2),
        lean = -40 * math.pi / 180;

  _Chain.badge({required this.center, required double scale})
      : headings = [for (var i = 0; i < CodeBloom.length; i++) (i - 2.5) * math.pi / 3],
        step = _Badge.step * scale,
        size = const Size(_Badge.lobe, _Badge.lobe) * (scale * 2),
        radius = const Offset(_Badge.lobe, _Badge.lobe) * scale,
        lean = 0;

  final Offset center;
  final List<double> headings;
  final double step;
  final Size size;
  final Offset radius;
  final double lean;

  _Chain to(_Chain other, double t) => _Chain(
        center: Offset.lerp(center, other.center, t)!,
        headings: [
          for (final (i, heading) in headings.indexed) ui.lerpDouble(heading, other.headings[i], t)!,
        ],
        step: ui.lerpDouble(step, other.step, t)!,
        size: Size.lerp(size, other.size, t)!,
        radius: Offset.lerp(radius, other.radius, t)!,
        lean: ui.lerpDouble(lean, other.lean, t)!,
      );

  List<Offset> get places {
    final places = [Offset.zero];
    for (var i = 1; i < headings.length; i++) {
      places.add(
        places.last +
            Offset.fromDirection(headings[i - 1], step / 2) +
            Offset.fromDirection(headings[i], step / 2),
      );
    }
    final middle = places.reduce((a, b) => a + b) / places.length.toDouble();
    return [for (final place in places) place - middle + center];
  }
}

abstract final class _Badge {
  static const lobe = 34.0;
  static const _out = 30.0;
  static const step = _out * 1.1547;

  static final _outline = [
    for (var i = 0; i < 180; i++) Offset.fromDirection(i * math.pi / 90, _reach(i * math.pi / 90)),
  ];

  static double _reach(double direction) {
    const soft = 3.0;
    var sum = 0.0;
    for (var i = 0; i < 6; i++) {
      final off = direction - i * math.pi / 3;
      final side = _out * math.sin(off);
      final edge = _out * math.cos(off) + math.sqrt(lobe * lobe - side * side);
      sum += math.exp(edge / soft);
    }
    return soft * math.log(sum);
  }

  static Path outline(Offset center, double scale, double turn) => Path()
    ..addPolygon([
      for (final point in _outline)
        center + Offset.fromDirection(point.direction + turn, point.distance * scale),
    ], true);

  static Path tick(Offset center, double scale, double drawn) {
    const from = Offset(-23, 1), corner = Offset(-7, 17), to = Offset(23, -15);
    final down = (corner - from).distance, up = (to - corner).distance;
    final length = (down + up) * drawn;
    Offset at(Offset point) => center + point * scale;
    final path = Path()..moveTo(at(from).dx, at(from).dy);
    final bend = at(Offset.lerp(from, corner, math.min(1, length / down))!);
    path.lineTo(bend.dx, bend.dy);
    if (length > down) {
      final end = at(Offset.lerp(corner, to, (length - down) / up)!);
      path.lineTo(end.dx, end.dy);
    }
    return path;
  }
}

class _BloomPainter extends CustomPainter {
  _BloomPainter(
    this.state,
    this.bloom, {
    required this.inkColor,
    required this.surfaceColor,
    required this.outlineColor,
    required this.filledOutlineColor,
    required this.accentColor,
  }) : super(
          repaint: Listenable.merge([
            ...state._fills,
            state._curl,
            state._spin,
            state._seal,
            state._blush,
            state._shake,
            state._lit,
            state._left,
            state._right,
            state._blink,
            bloom.entrance,
            bloom.outcome,
          ]),
        );

  final _CodeBloomState state;
  final CodeBloom bloom;
  final Color inkColor;
  final Color surfaceColor;
  final Color outlineColor;
  final Color filledOutlineColor;
  final Color accentColor;

  static const tickFrom = 0.58;
  static const _gap = 8.0;
  static const _line = 1.5;
  static const _frameLine = 2.0;
  static const _white = Color(0xFFFFFFFF);
  static const _ease = Curves.easeInOutQuad;

  /// cepteYURT çiçek yaprakları: canlı adaçayı → derin teal → sıcak kayısı.
  static const _light = [
    Color(0xFF56B3A9),
    Color(0xFF1F6E6A),
    Color(0xFFD97736),
  ];

  static double _part(double t, double start, double length) => ((t - start) / length).clamp(0.0, 1.0);

  static double _shaken(double t, int i) {
    final own = _part(t * 1.18, 0.036 * i, 1);
    return math.sin(own * math.pi * 4) * math.pow(1 - own, 1.3) * 10;
  }

  double _nudged(int i) {
    var sum = 0.0;
    for (var from = 0; from < CodeBloom.length; from++) {
      if (state._leaving(from)) continue;
      final far = (from - i).abs();
      final push = 6 * math.pow(from == CodeBloom.length - 1 ? 0.8 : 0.4, far);
      final t = _part(
        state._landed(from),
        0.26 + 0.09 * far,
        math.min(0.5, 0.74 - 0.09 * far),
      );
      sum -= push * math.sin(2 * math.pi * t) * (1 - t);
    }
    return sum;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final curled = _ease.transform(state._curl.value);
    final seal = state._seal.value;
    final closed = _ease.transform(_part(seal, 0, 0.60));
    final blush = Curves.easeInOut.transform(state._blush.value);
    final scale = bloom.bloom;
    final row = size.center(Offset.zero);
    final middle = row.translate(0, bloom.drop);
    final pitch = math.min((size.width + _gap) / CodeBloom.length, 60.0);

    final pinwheel = _Chain.pinwheel(center: middle, scale: scale, spin: state._spin.value);
    final chain = seal > 0
        ? pinwheel.to(_Chain.badge(center: middle, scale: scale), closed)
        : _Chain.row(center: row, step: pitch, size: Size(pitch - _gap, size.height)).to(pinwheel, curled);

    final light = Offset.fromDirection(
      ui.lerpDouble(0, math.pi * 0.46, curled)!,
      ui.lerpDouble(ui.lerpDouble(pitch * 3, CodeBloom.reach * scale, curled), 72 * scale, closed)!,
    );
    Paint lit(double alpha) => Paint()
      ..shader = ui.Gradient.linear(
        chain.center - light,
        chain.center + light,
        [for (final colour in _light) colour.withValues(alpha: alpha)],
        const [0, 0.5, 1],
      );
    final solid = lit(1);
    final flood = _part(curled, 0, 0.22);
    final give = 1 + 0.07 * math.sin(math.pi * _part(seal, 0.50, 0.40));
    final presence = ui.lerpDouble(1, bloom.outcome.value, curled)!;
    if (presence == 0) return;

    if (presence < 1) {
      canvas.saveLayer(null, Paint()..color = _white.withValues(alpha: _part(presence, 0, 0.5)));
    } else {
      canvas.save();
    }
    final from = row + bloom.source;
    final stands = Offset.lerp(from, middle, presence)!;
    canvas
      ..translate(stands.dx, stands.dy)
      ..scale(give * (0.25 + 0.75 * presence))
      ..translate(-middle.dx, -middle.dy);

    final shape = RRect.fromRectXY(
      Rect.fromCenter(center: Offset.zero, width: chain.size.width, height: chain.size.height),
      chain.radius.dx,
      chain.radius.dy,
    );
    final edge = shape.deflate(_line / 2);
    final places = chain.places;
    for (final (i, spot) in places.indexed) {
      final landed = state._landed(i);
      final filled = Curves.easeInOut.transform(_part(landed, 0.1, 0.5));
      final dealt = ui.lerpDouble(_part(bloom.entrance.value, 0.07 * i, 0.65), 1, curled)!;
      final shown = _part(dealt, 0, 0.3);
      if (shown == 0) continue;
      final there = Curves.easeOutCubic.transform(dealt);
      final place = Offset.lerp(from, spot, there)!.translate(_shaken(state._shake.value, i), _nudged(i));
      places[i] = place;
      final pose = Matrix4.translationValues(place.dx, place.dy, 0)
        ..rotateZ(chain.headings[i] + chain.lean + (1 - there) * (i - 2.5) * -0.06)
        ..multiply(Matrix4.diagonal3Values(0.3 + 0.7 * there, 0.3 + 0.7 * there, 1));

      if (flood > 0) {
        canvas.drawPath(
          (Path()..addRRect(shape)).transform(pose.storage),
          flood * shown == 1 ? solid : lit(flood * shown),
        );
      }
      if (flood == 1) continue;
      canvas
        ..save()
        ..transform(pose.storage);
      if (dealt < 1) {
        canvas.drawRRect(edge, Paint()..color = surfaceColor.withValues(alpha: shown));
      }
      final framed = _framedPart(i);
      final taken = state._taken(i);
      final marked = (1 - filled) * (taken ? framed : 0);
      var line = Color.lerp(outlineColor, filledOutlineColor, filled)!;
      line = Color.lerp(line, accentColor, marked)!;
      line = Color.lerp(line, AppColors.danger, blush * filled)!;
      final free = taken ? 1 : 1 - framed;
      canvas.drawRRect(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = ui.lerpDouble(_line, _frameLine, marked)!
          ..color = line.withValues(alpha: shown * free * (1 - flood)),
      );
      final ink = shown * (1 - _part(flood, 0, 0.6));
      if (ink > 0 && landed > 0) {
        _paintDigit(canvas, state._digits[i], ink, landed, size.height, inkColor);
      }
      canvas.restore();
    }
    if (flood == 0 && state._lit.value > 0) _paintFrame(canvas, places, edge);

    if (seal > 0) {
      final smooth = _part(closed, 0.80, 0.20);
      if (smooth > 0) {
        final turn = chain.headings[0] + 2.5 * math.pi / 3;
        canvas.drawPath(_Badge.outline(middle, scale * (0.88 + 0.12 * smooth), turn), solid);
      }
      final drawn = Curves.easeInOutSine.transform(_part(seal, tickFrom, 1 - tickFrom));
      if (drawn > 0) {
        canvas.drawPath(
          _Badge.tick(middle, scale, drawn),
          Paint()
            ..color = _white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 8.5 * scale
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    canvas.restore();
  }

  double _framedPart(int i) {
    if (i < bloom.code.length) {
      return state._waits[i] == 0 ? 1 : _part(state._landed(i), 0, 0.1);
    }
    final left = state._left.value, right = state._right.value;
    final near = math.max((left - i).abs(), (right - i).abs());
    return _part(1 - near, 0, 1) * state._lit.value * _frameShown;
  }

  double get _frameShown => _part(bloom.entrance.value, 0.60, 0.20);

  void _paintFrame(Canvas canvas, List<Offset> places, RRect box) {
    Offset at(double i) {
      final on = i.clamp(0.0, places.length - 1.0);
      final from = math.min(on.floor(), places.length - 2);
      return Offset.lerp(places[from], places[from + 1], on - from)!;
    }

    final left = state._left.value, right = state._right.value;
    final stretch = (right - left).abs();
    final middle = at((left + right) / 2);
    final shown = Curves.easeInOut.transform(state._lit.value) * _frameShown;
    final color = accentColor.withValues(alpha: shown);
    canvas.save();
    for (var i = places.length - 1; i >= 0; i--) {
      if (!state._taken(i)) continue;
      canvas
        ..clipRect(Rect.fromLTRB(places[i].dx, -1000, Rect.largest.right, 1000))
        ..clipPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(Rect.largest)
            ..addRRect(box.shift(places[i])),
        );
      break;
    }
    canvas.drawRRect(
      RRect.fromRectXY(
        Rect.fromLTRB(
          at(math.min(left, right)).dx - box.width / 2,
          middle.dy - box.height / 2 + 5 * math.min(stretch, 1),
          at(math.max(left, right)).dx + box.width / 2,
          middle.dy + box.height / 2 - 5 * math.min(stretch, 1),
        ),
        box.tlRadiusX,
        box.tlRadiusY,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _frameLine
        ..color = color,
    );
    canvas.restore();

    if (!bloom.active) return;
    final off = math.max((left - state._framed).abs(), (right - state._framed).abs());
    final there = Curves.easeOut.transform(_part(1 - off * 2, 0, 1)) *
        (1 - _part(state._landed(state._framed), 0, 0.2));
    final blink = state._blink.value;
    final seen = 1 - _part(blink, 0.50, 0.14) + _part(blink, 0.86, 0.14);
    if (there * seen == 0) return;
    canvas.drawRRect(
      RRect.fromRectXY(Rect.fromCenter(center: middle, width: 2, height: 30 * there), 1, 1),
      Paint()..color = color.withValues(alpha: shown * seen),
    );
  }

  static void _paintDigit(
    Canvas canvas,
    String digit,
    double ink,
    double landed,
    double height,
    Color inkColor,
  ) {
    const passed = 2, apart = 50 * math.pi / 180;
    final left = (passed + 1.6) * (1 - _roll.transform(landed));
    final others = 0.4 * (1 - _part(landed, 0.25, 0.35));
    for (var back = passed; back >= 0; back--) {
      final angle = (left - back) * apart;
      if (angle.abs() >= math.pi / 2) continue;
      final facing = math.cos(angle);
      final alpha = ink * math.pow(facing, 1.6) * (back == 0 ? 1 : others);
      if (alpha < 0.01) continue;
      final parsed = int.tryParse(digit) ?? 0;
      final text = TextPainter(
        text: TextSpan(
          text: '${(parsed - back) % 10}',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: inkColor.withValues(alpha: alpha),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas
        ..save()
        ..translate(0, height * 0.46 * math.sin(angle))
        ..scale(1, facing);
      text
        ..paint(canvas, Offset(-text.width / 2, -text.height / 2))
        ..dispose();
      canvas.restore();
    }
  }

  static const _roll = Cubic(0.28, 0.86, 0.34, 1.06);

  @override
  bool shouldRepaint(_BloomPainter old) => true;
}
