import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'curved_panel.dart';
import 'silk.dart';

enum Flap { left, right, bottom, top }

/// Giriş ekranındaki ipek sanatının düz sayfadan mühürlü bir zarfa dönüşüm pozu.
class LetterPose {
  const LetterPose({
    required this.page,
    required this.seam,
    required this.rest,
    required this.settled,
    required this.folds,
    required this.flown,
    required this.pressed,
    required this.risen,
  });

  final Size page;
  final double seam;
  final Rect rest;
  final double settled;
  final List<double> folds;
  final double flown;
  final double pressed;
  final double risen;

  static const aspect = 0.68;

  Rect get flat => Rect.fromCenter(
        center: Offset(page.width / 2, seam * 0.5),
        width: page.width * 0.62,
        height: seam * 0.44,
      );

  Rect get _folded {
    final width = [page.width * 0.58, page.height * 0.46, 280.0].reduce(math.min);
    final height = width * aspect;
    return Rect.fromCenter(
      center: Offset(page.width / 2, math.max(seam * 0.52, rest.top + height / 2)),
      width: width,
      height: height,
    );
  }

  Rect get body => Rect.lerp(Rect.lerp(flat, _folded, settled), rest, risen)!;
  bool get closed => folds.every((fold) => fold >= 1);

  (Offset, double) seal(Offset from, double size) {
    final Rect(:center, :top, :height) = body;
    final to = Offset(center.dx, top + height * 0.56);
    final turn = Offset(to.dx, from.dy);
    final at = Offset.lerp(
      Offset.lerp(from, turn, flown),
      Offset.lerp(turn, to, flown),
      flown,
    )!;
    final held = 1 + 0.25 * flown * (1 - pressed);
    return (at, ui.lerpDouble(size, height * 0.31, flown)! * held);
  }
}

/// İpek sanatını katlanırken tek seferlik görüntüye alır.
class LetterPaper {
  ui.Image? _image;
  Object? _taken;

  ui.Image print(Silk silk, Size size, double height, double pixelRatio) {
    final of = (silk.drape, size, height, pixelRatio);
    if (_image case final image? when of == _taken) return image;
    clear();
    final recorder = ui.PictureRecorder();
    silk.paint(Canvas(recorder)..scale(pixelRatio), size);
    final picture = recorder.endRecording();
    _taken = of;
    final image = picture.toImageSync(
      (size.width * pixelRatio).ceil(),
      (height * pixelRatio).ceil(),
    );
    picture.dispose();
    return _image = image;
  }

  void clear() {
    _image?.dispose();
    _image = null;
  }
}

/// Zarfı ve 4 katlanan kanadını cepteYURT teal-adaçayı paletiyle çizer.
class LetterPainter extends CustomPainter {
  LetterPainter({required this.pose, this.print, this.pixelRatio = 1});

  final LetterPose pose;
  final ui.Image? print;
  final double pixelRatio;

  static const _outside = [
    (Color(0xFF1F6E6A), Color(0xFF16524E)),
    (Color(0xFF1F6E6A), Color(0xFF16524E)),
    (Color(0xFF237B75), Color(0xFF3E8E87)),
    (Color(0xFF56B3A9), Color(0xFF237B75)),
  ];

  static const _reach = [0.54, 0.54, 0.58, 0.68];
  static const _shade = Color(0xFF092A28);
  static const _sideSteps = 6, _edgeSteps = 18;
  static const _bleed = 1.5;

  static double _part(double t, double start, double length) =>
      ((t - start) / length).clamp(0.0, 1.0);

  static ColorFilter _dimmed(double alpha) =>
      ColorFilter.mode(_shade.withValues(alpha: alpha), BlendMode.srcATop);

  @override
  void paint(Canvas canvas, Size size) {
    final LetterPose(:body, :flat, :folds) = pose;
    final scale = body.width / 230;
    final onto = Matrix4.translationValues(body.left, body.top, 0)
      ..multiply(Matrix4.diagonal3Values(body.width / flat.width, body.height / flat.height, 1))
      ..multiply(Matrix4.translationValues(-flat.left, -flat.top, 0));

    final radius = 13 * scale;
    Radius corner(Flap a, Flap b) => Radius.circular(
          radius * _part(math.min(folds[a.index], folds[b.index]), 0.6, 0.4),
        );
    final card = RRect.fromRectAndCorners(
      body,
      topLeft: corner(Flap.left, Flap.top),
      topRight: corner(Flap.right, Flap.top),
      bottomLeft: corner(Flap.left, Flap.bottom),
      bottomRight: corner(Flap.right, Flap.bottom),
    );

    if (pose.closed || print == null) {
      canvas.drawRRect(card, Paint()..color = _outside.first.$2);
    } else {
      _paintSheet(canvas, card, onto);
    }
    for (final flap in Flap.values) {
      if (folds[flap.index] > 0) _paintFlap(canvas, flap, card, onto, scale);
    }
  }

  Paint _printed(Matrix4 onto) => Paint()
    ..shader = ImageShader(
      print!,
      TileMode.clamp,
      TileMode.clamp,
      onto.multiplied(Matrix4.diagonal3Values(1 / pixelRatio, 1 / pixelRatio, 1)).storage,
      filterQuality: FilterQuality.medium,
    );

  void _paintSheet(Canvas canvas, RRect card, Matrix4 onto) {
    final LetterPose(:body, :flat, :folds) = pose;
    canvas
      ..save()
      ..transform(onto.storage);
    final printed = _printed(Matrix4.identity());
    for (final flap in Flap.values) {
      if (folds[flap.index] > 0) continue;
      final sides = flap == Flap.left || flap == Flap.right;
      canvas.drawPath(
        Path()
          ..addPolygon([
            for (final point in _outline(flap))
              sides ? point : point.translate((point.dx - flat.center.dx).sign * _bleed, 0),
          ], true),
        printed,
      );
    }
    canvas.restore();

    double under(Flap flap) => folds[flap.index] < 0.5 ? _bleed : 0;
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(
        body.left - under(Flap.left),
        body.top - under(Flap.top),
        body.right + under(Flap.right),
        body.bottom + under(Flap.bottom),
        topLeft: card.tlRadius,
        topRight: card.trRadius,
        bottomLeft: card.blRadius,
        bottomRight: card.brRadius,
      ),
      _printed(onto),
    );
  }

  void _paintFlap(Canvas canvas, Flap flap, RRect card, Matrix4 onto, double scale) {
    final body = pose.body;
    final fold = pose.folds[flap.index];
    final angle = math.pi * fold;
    final raised = math.sin(angle);
    final folded = _hinge(flap, angle).multiplied(onto);
    final outline = _outline(flap);

    if (fold < 0.5 && print != null) {
      canvas
        ..save()
        ..transform(folded.storage)
        ..drawPath(
          Path()..addPolygon(outline, true),
          _printed(_stretch(flap))..colorFilter = _dimmed(0.40 * raised),
        )
        ..restore();
      return;
    }

    final path = Path()
      ..addPolygon([for (final point in outline) MatrixUtils.transformPoint(folded, point)], true);
    final (from, to) = switch (flap) {
      Flap.left => (body.centerLeft, body.center),
      Flap.right => (body.centerRight, body.center),
      Flap.bottom => (body.bottomCenter, body.center),
      Flap.top => (body.topCenter, Offset(body.center.dx, body.top + body.height * _reach[flap.index])),
    };
    final (hinge, tip) = _outside[flap.index];
    canvas
      ..save()
      ..clipRRect(card.inflate(raised * body.height * 0.6))
      ..drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(from, to, [hinge, tip])
          ..colorFilter = _dimmed(0.36 * raised),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3 * scale
          ..color = const Color(0xFFFFFFFF).withValues(alpha: 0.30 * (1 - raised)),
      )
      ..restore();
  }

  Matrix4 _hinge(Flap flap, double angle) {
    final body = pose.body;
    final center = body.center;
    final (at, turn) = switch (flap) {
      Flap.left => (body.centerLeft, Matrix4.rotationY(angle)),
      Flap.right => (body.centerRight, Matrix4.rotationY(-angle)),
      Flap.bottom => (body.bottomCenter, Matrix4.rotationX(angle)),
      Flap.top => (body.topCenter, Matrix4.rotationX(-angle)),
    };
    final eye = Matrix4.identity()..setEntry(3, 2, -1 / (body.width * 3.4));
    return Matrix4.translationValues(center.dx, center.dy, 0)
      ..multiply(eye)
      ..multiply(Matrix4.translationValues(at.dx - center.dx, at.dy - center.dy, 0))
      ..multiply(turn)
      ..multiply(Matrix4.translationValues(-at.dx, -at.dy, 0));
  }

  double _pointed(Flap flap) =>
      Curves.easeInOut.transform(_part(pose.folds[flap.index], 0, 0.5));

  Matrix4 _stretch(Flap flap) {
    final LetterPose(:flat, :page) = pose;
    double by(double margin, double reach) =>
        math.max(1, ui.lerpDouble(margin, reach, _pointed(flap))! / margin);
    final reach = _reach[flap.index];
    final (hinge, x, y) = switch (flap) {
      Flap.left => (flat.centerLeft, by(flat.left, flat.width * reach), 1.0),
      Flap.right => (flat.centerRight, by(page.width - flat.right, flat.width * reach), 1.0),
      Flap.top => (flat.topCenter, 1.0, by(flat.top, flat.height * reach)),
      Flap.bottom => (flat.bottomCenter, 1.0, 1.0),
    };
    return Matrix4.translationValues(hinge.dx, hinge.dy, 0)
      ..multiply(Matrix4.diagonal3Values(x, y, 1))
      ..multiply(Matrix4.translationValues(-hinge.dx, -hinge.dy, 0));
  }

  List<Offset> _outline(Flap flap) {
    final LetterPose(:flat, :page, :seam) = pose;
    double foot(double x) => seam + SheetClipper.edgeAt(x / page.width);
    final (a, b, outward, Offset Function(double) edge) = switch (flap) {
      Flap.left => (
          flat.bottomLeft,
          flat.topLeft,
          Offset(-flat.width, 0),
          (t) => Offset(0, foot(0) * (1 - t)),
        ),
      Flap.right => (
          flat.topRight,
          flat.bottomRight,
          Offset(flat.width, 0),
          (t) => Offset(page.width, foot(page.width) * t),
        ),
      Flap.bottom => (
          flat.bottomRight,
          flat.bottomLeft,
          Offset(0, flat.height),
          (t) => Offset(page.width * (1 - t), foot(page.width * (1 - t))),
        ),
      Flap.top => (
          flat.topLeft,
          flat.topRight,
          Offset(0, -flat.height),
          (t) => Offset(page.width * t, 0),
        ),
    };
    final tip = Offset.lerp(a, b, 0.5)! + outward * _reach[flap.index];
    final before = Offset.lerp(a, tip, 0.84)!;
    final after = Offset.lerp(b, tip, 0.84)!;
    final pointed = _pointed(flap);
    Offset at(Offset sheet, Offset point) => Offset.lerp(sheet, point, pointed)!;
    return [
      for (var i = 0; i <= _sideSteps; i++)
        at(Offset.lerp(a, edge(0), i / _sideSteps)!, Offset.lerp(a, before, i / _sideSteps)!),
      for (var i = 1; i < _edgeSteps; i++)
        if (i / _edgeSteps case final t)
          at(edge(t), Offset.lerp(Offset.lerp(before, tip, t), Offset.lerp(tip, after, t), t)!),
      for (var i = _sideSteps; i >= 0; i--)
        at(Offset.lerp(b, edge(1), i / _sideSteps)!, Offset.lerp(b, after, i / _sideSteps)!),
    ];
  }

  @override
  bool shouldRepaint(LetterPainter old) => true;
}
