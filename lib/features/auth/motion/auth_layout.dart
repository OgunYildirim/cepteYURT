import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'silk.dart';

/// Ekran boyutuna ve klavye yüksekliğine göre Giriş / İlk Kayıt konumlarını hesaplar.
class AuthLayout {
  AuthLayout({required this.size, required this.safe, required this.keyboard}) {
    final h = size.height;

    sheetRest = [
      h - 540 - safe.bottom,
      h * 0.23,
      safe.top + 118,
    ].reduce(math.max);

    final login = h - 504 - safe.bottom;
    final roomy = [h * 0.40, sheetRest + 28, login - _mostAir].reduce(math.max);
    loginRest = [
      math.min(login, roomy),
      math.min(h * 0.36, safe.top + 184),
      safe.top + 156,
    ].reduce(math.max);

    loginTitleSize = ((loginRest - safe.top) * 0.14).clamp(28.0, 40.0);
    stackSignUpTitle = sheetRest - safe.top > 198;
    signUpTitleSize = stackSignUpTitle ? 36 : 28;

    final loginMin = math.min(loginRest, safe.top + 92);
    final sheetMin = math.min(sheetRest, safe.top + 58);
    seam = math.max(loginMin, loginRest - keyboard);
    sheetTop = math.max(sheetMin, sheetRest - keyboard);

    loginOpenness = _openness(seam, loginMin, loginRest);
    loginAir = math.max(0.0, login - loginRest) * loginOpenness;
    signUpOpenness = _openness(sheetTop, sheetMin, sheetRest);
  }

  static const _mostAir = 90.0;
  static const maxWidth = 440.0;
  static const gutter = 26.0;

  final Size size;
  final EdgeInsets safe;
  final double keyboard;

  late final double loginRest;
  late final double sheetRest;
  late final double loginAir;
  late final double loginTitleSize;
  late final double signUpTitleSize;
  late final bool stackSignUpTitle;
  late final double seam;
  late final double sheetTop;
  late final double loginOpenness;
  late final double signUpOpenness;

  Drape get loginSilk {
    final titleTop = loginRest - 54 - loginTitleSize * 1.06;
    final clear = ((loginRest - safe.top - 160) * 0.16).clamp(4.0, 24.0);
    final height = math.min(loginRest, (titleTop - clear) / Silk.loginReach);
    return (height: height, lift: height * (1 - loginOpenness));
  }

  Drape get signUpSilk {
    final height = sheetRest * (stackSignUpTitle ? 1 : 0.80);
    return (height: height, lift: height * (1 - signUpOpenness));
  }

  static double _openness(double at, double min, double rest) =>
      rest - min < 1 ? 1 : ((at - min) / (rest - min)).clamp(0.0, 1.0);

  double get columnLeft => math.max(0, (size.width - maxWidth) / 2) + gutter;
  double get columnWidth => size.width - columnLeft * 2;
  Offset get logoCorner => Offset(gutter, safe.top + 14);
  Offset get backCorner => Offset(gutter - 10, safe.top + 6);

  /// Zarf animasyonu sonrası OTP sayfasındaki zarfın duracağı konum.
  Rect get codeLetterRect {
    final w = math.min(130.0, size.width * 0.34);
    final h = w * 0.68;
    return Rect.fromCenter(
      center: Offset(size.width / 2, safe.top + 72 + h / 2),
      width: w,
      height: h,
    );
  }
}
