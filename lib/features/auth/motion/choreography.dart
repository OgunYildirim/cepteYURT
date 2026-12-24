import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Hareket halindeki form sayfasının arkasında süzülen renkli katman sayısı.
const sheetTrails = 2;

abstract class _Timeline {
  _Timeline(this.controller);

  final AnimationController controller;
  final _cues = <CurvedAnimation>[];

  CurvedAnimation _cue(double start, double end, Curve curve) {
    final cue = CurvedAnimation(
      parent: controller,
      curve: Interval(start, end, curve: curve),
    );
    _cues.add(cue);
    return cue;
  }

  Animation<double> _gone(double start, double end) =>
      _cue(start, end, Curves.easeOut).drive(Tween<double>(begin: 1, end: 0));

  void dispose() {
    for (final cue in _cues) {
      cue.dispose();
    }
  }
}

/// Açılış koreografisi (0→1): Logo merkezde birleşir, ipek dalgası yükselerek
/// logoyu sol üst köşeye taşır ve formu alttan sahneye çıkarır.
class SplashChoreography extends _Timeline {
  SplashChoreography(super.controller);

  static const length = Duration(milliseconds: 2200);
  static const close = 0.50;
  static final opening = length * close;
  static final closing = length * (1 - close);

  late final mark = _cue(0.04, 0.34, Curves.easeOutQuart);
  late final name = _cue(0.18, 0.42, Curves.easeInOutCubic);
  late final silk = _cue(0.44, 1.0, Curves.linear);
  late final logo = _cue(0.48, 0.90, Curves.easeInOutCubic);

  late final List<Animation<double>> form = [
    for (var i = 0; i <= sheetTrails; i++)
      _cue(
        0.58 - 0.015 * i,
        1.0 - 0.015 * i,
        Curves.easeInOutCubic,
      ).drive(Tween<double>(begin: 1, end: 0)),
  ];

  late final _heading = [
    for (var i = 0; i < 2; i++)
      _cue(0.72 + 0.05 * i, 0.95 + 0.05 * i, Curves.easeOutCubic),
  ];

  late final _rows = [
    for (var i = 0; i < 8; i++)
      _cue(0.64 + 0.02 * i, 0.86 + 0.02 * i, Curves.easeOutCubic),
  ];

  Animation<double> heading(int i) => _heading[i];
  Animation<double> row(int i) => _rows[i];
}

/// Giriş (0) ↔ İlk Kayıt (1) arasındaki tek dalga koreografisi.
class TurnChoreography extends _Timeline {
  TurnChoreography(super.controller);

  late final Animation<double> silk = controller;

  late final List<Animation<double>> sheet = [
    for (var i = 0; i <= sheetTrails; i++)
      _cue(0.08 - 0.04 * i, 1.0 - 0.04 * i, Curves.linear),
  ];

  late final form = _cue(0.08, 0.96, Curves.linear);

  late final forgot = _cue(
    0,
    0.28,
    Curves.easeOut,
  ).drive(Tween<double>(begin: 1, end: 0));
  late final labels = _cue(0.16, 0.70, Curves.easeInOutCubic);
  late final extra = _cue(0.42, 0.92, Curves.easeOutQuad);
  late final name = _cue(0.50, 0.90, Curves.easeOutQuad);
  late final confirm = _cue(0.54, 0.96, Curves.easeOutQuad);

  late final back = _cue(0.40, 0.80, Curves.easeOutCubic);
  late final _title = [
    for (var i = 0; i < 3; i++)
      _cue(0.42 + 0.07 * i, 0.84 + 0.07 * i, Curves.easeOutCubic),
  ];

  Animation<double> title(int i) => _title[i];
}

/// Giriş (0) ↔ E-posta Kodu / OTP (1) arasındaki zarf katlama koreografisi.
class RecoverChoreography extends _Timeline {
  RecoverChoreography(super.controller);

  static const there = Duration(milliseconds: 1350);
  static const home = Duration(milliseconds: 1100);
  static const sealed = 0.62;

  late final heading = _gone(0, 0.14);
  late final form = _gone(0, 0.18);
  late final name = _gone(0, 0.09);

  late final settle = _cue(0.04, 0.60, Curves.easeInOutSine);
  late final folds = [
    for (final (start, end) in const [
      (0.08, 0.42),
      (0.11, 0.45),
      (0.20, 0.53),
      (0.27, 0.60),
    ])
      _cue(start, end, Curves.easeInOutSine),
  ];

  late final flight = _cue(0, 0.54, Curves.easeInOutSine);
  late final press = _cue(0.54, 0.67, Curves.easeInOutSine);
  late final rise = _cue(0.56, 0.92, Curves.easeInOutQuad);

  late final back = _cue(0.76, 1, Curves.easeOutCubic);
  late final title = _cue(0.76, 0.98, Curves.easeOutCubic);
  late final detail = _cue(0.80, 1, Curves.easeOutCubic);
  late final boxes = _cue(0.64, 1, Curves.linear);
}

/// Hikaye anlatan geçişler için sabit tempolu yumuşak simülasyon.
class Cruise extends Simulation {
  Cruise(
    this._at, {
    required this.to,
    required this.speed,
    required Duration length,
  }) : _pace = (to >= _at ? 1 : -1) * 1e6 / length.inMicroseconds;

  static const _turn = 0.09;
  final double _at;
  final double to;
  final double speed;
  final double _pace;

  double _free(double time) =>
      _at + _pace * time + (speed - _pace) * _turn * (1 - math.exp(-time / _turn));

  @override
  double x(double time) =>
      _pace > 0 ? math.min(_free(time), to) : math.max(_free(time), to);

  @override
  double dx(double time) => _pace + (speed - _pace) * math.exp(-time / _turn);

  @override
  bool isDone(double time) => (to - _free(time)) * _pace <= 0;
}

/// Giriş ↔ Kayıt geçişini yay fiziğiyle (spring) taşır; yarı yolda geri çevrilebilir.
class TurnSpring extends Simulation {
  TurnSpring._(this._spring, this._to, this._way);

  factory TurnSpring(double at, {required double to, required double speed}) {
    final way = to >= at ? 1.0 : -1.0;
    return TurnSpring._(
      SpringSimulation(
        const SpringDescription(mass: 1, stiffness: _pace * _pace, damping: _pace * 2),
        at,
        to + way * _past,
        speed,
      ),
      to,
      way,
    );
  }

  static const _pace = 4.2;
  static const _past = 0.08;

  final SpringSimulation _spring;
  final double _to;
  final double _way;

  @override
  double x(double time) =>
      _way > 0 ? math.min(_spring.x(time), _to) : math.max(_spring.x(time), _to);

  @override
  double dx(double time) => _spring.dx(time);

  @override
  bool isDone(double time) => (_to - _spring.x(time)) * _way <= 0;
}
