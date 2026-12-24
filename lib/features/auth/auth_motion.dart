import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/core.dart';

/// Tekrarlı giriş/çıkış animasyonlarında solma + yukarı kayma geçişi.
class MotionReveal extends StatelessWidget {
  const MotionReveal({
    super.key,
    required this.presence,
    this.from = const Offset(0, 0.28),
    required this.child,
  });

  final Animation<double> presence;
  final Offset from;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: presence,
      child: SlideTransition(
        position: presence.drive(Tween<Offset>(begin: from, end: Offset.zero)),
        child: child,
      ),
    );
  }
}

/// Başlık ve mod metinlerini kalkış panosu (departure board) gibi dikey yuvarlayarak değiştirir.
class RollingLabel extends StatelessWidget {
  const RollingLabel(
    this.text, {
    super.key,
    required this.style,
    this.textAlign = TextAlign.start,
    this.maxLines = 2,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final key = ValueKey(text);
    return AnimatedSwitcher(
      duration: disabled ? Duration.zero : const Duration(milliseconds: 520),
      switchInCurve: const Interval(0.32, 1, curve: Curves.easeOutCubic),
      switchOutCurve: const Interval(0.64, 1, curve: Curves.easeInCubic),
      layoutBuilder: (current, previous) => Stack(
        alignment: textAlign == TextAlign.center ? Alignment.center : Alignment.centerLeft,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, anim) => MotionReveal(
        presence: anim,
        from: Offset(0, child.key == key ? 0.38 : -0.38),
        child: child,
      ),
      child: Text(
        text,
        key: key,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: style,
      ),
    );
  }
}

enum SubmitButtonState { idle, busy, done }

/// `animatedlogin` referansındaki dokunsal (0.97 scale) ve çok durumlu (idle/busy/done)
/// ana aksiyon butonu; cepteYURT renk paletine uyarlanmıştır.
class MotionPrimaryButton extends StatefulWidget {
  const MotionPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.state = SubmitButtonState.idle,
    this.tint,
    this.enabled = true,
  });

  final Widget label;
  final VoidCallback? onPressed;
  final SubmitButtonState state;
  final Color? tint;
  final bool enabled;

  @override
  State<MotionPrimaryButton> createState() => _MotionPrimaryButtonState();
}

class _MotionPrimaryButtonState extends State<MotionPrimaryButton> {
  static const _radius = BorderRadius.all(Radius.circular(14));
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final base = widget.tint ?? Theme.of(context).colorScheme.primary;
    final active = widget.enabled && widget.onPressed != null && widget.state == SubmitButtonState.idle;
    final disabledColor = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.14);
    final lighter = Color.lerp(base, Colors.white, 0.14) ?? base;
    final darker = Color.lerp(base, Colors.black, 0.12) ?? base;

    return AnimatedScale(
      scale: (_pressed && active) ? 0.97 : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      child: AnimatedOpacity(
        opacity: widget.enabled || widget.state != SubmitButtonState.idle ? 1 : 0.58,
        duration: const Duration(milliseconds: 200),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: _radius,
            gradient: widget.enabled || widget.state != SubmitButtonState.idle
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [lighter, darker],
                  )
                : LinearGradient(colors: [disabledColor, disabledColor]),
            boxShadow: active
                ? [
                    BoxShadow(
                      color: base.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Listener(
            onPointerDown: (_) {
              if (active && !_pressed) setState(() => _pressed = true);
            },
            onPointerUp: (_) {
              if (_pressed) setState(() => _pressed = false);
            },
            onPointerCancel: (_) {
              if (_pressed) setState(() => _pressed = false);
            },
            child: FilledButton(
              onPressed: active ? widget.onPressed : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: Colors.transparent,
                disabledBackgroundColor: Colors.transparent,
                shadowColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                shape: const RoundedRectangleBorder(borderRadius: _radius),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: anim.drive(Tween<double>(begin: 0.82, end: 1)),
                    child: child,
                  ),
                ),
                child: switch (widget.state) {
                  SubmitButtonState.idle => DefaultTextStyle(
                      key: const ValueKey('btn-idle'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                      child: IconTheme(
                        data: const IconThemeData(color: Colors.white, size: 19),
                        child: widget.label,
                      ),
                    ),
                  SubmitButtonState.busy => const SizedBox.square(
                      key: ValueKey('btn-busy'),
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.3,
                        strokeCap: StrokeCap.round,
                        color: Colors.white,
                      ),
                    ),
                  SubmitButtonState.done => const Icon(
                      Icons.check_rounded,
                      key: ValueKey('btn-done'),
                      color: Colors.white,
                      size: 24,
                    ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Şifre gücü göstergesi (Kayıt & Şifre Sıfırlama için).
enum AuthPasswordStrength {
  weak('Zayıf', 0.33, AppColors.danger),
  fair('Orta', 0.66, AppColors.apricot),
  strong('Güçlü', 1.0, AppColors.success);

  const AuthPasswordStrength(this.label, this.fill, this.color);
  final String label;
  final double fill;
  final Color color;

  static AuthPasswordStrength? of(String password) {
    if (password.isEmpty) return null;
    if (password.length < 6) return weak;
    final kinds = [
      RegExp('[a-z]'),
      RegExp('[A-Z]'),
      RegExp('[0-9]'),
      RegExp('[^A-Za-z0-9]'),
    ].where((r) => r.hasMatch(password)).length;
    if (password.length >= 10 && kinds >= 3) return strong;
    if (password.length >= 6 && kinds >= 2) return fair;
    return weak;
  }
}

class MotionPasswordStrengthBar extends StatelessWidget {
  const MotionPasswordStrengthBar({super.key, required this.password});
  final String password;

  @override
  Widget build(BuildContext context) {
    final s = AuthPasswordStrength.of(password);
    if (s == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: s.fill,
              minHeight: 4,
              backgroundColor: subtleBorderColor(context),
              valueColor: AlwaysStoppedAnimation<Color>(s.color),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          s.label,
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: s.color),
        ),
      ]),
    );
  }
}

/// `animatedlogin` projesindeki `SheetClipper` mantığının cepteYURT formu için uyarlanması:
/// Giriş ekranında yumuşak S eğrisi, Kayıt/OTP ekranında yuvarlak omuzlu yükselen sayfa;
/// geçiş sırasında dalga tepesi soldan sağa akar.
class SilkSheetClipper extends CustomClipper<Path> {
  SilkSheetClipper({
    required this.turn,
    this.overhang = 26,
    this.lift = 14,
  }) : super(reclip: turn);

  final Animation<double> turn;
  final double overhang;
  final double lift;

  static const _sway = 14.0;
  static const _crest = 18.0;
  static const _corner = 32.0;
  static const _tuck = _corner * 0.36;
  static const _lag = 0.42;

  @override
  Path getClip(Size size) {
    final t = turn.value.clamp(0.0, 1.0);
    final path = switch (t) {
      <= 0 => _loginEdge(size.width),
      >= 1 => _registerEdge(size.width),
      _ => _morphEdge(size.width, t),
    };
    return path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
  }

  Path _loginEdge(double w) {
    final y = overhang;
    return Path()
      ..moveTo(0, y + _sway)
      ..cubicTo(w * 0.42, y + _sway, w * 0.52, y - _sway, w, y - _sway);
  }

  Path _registerEdge(double w) {
    final y = overhang - lift;
    return Path()
      ..moveTo(0, y + _corner)
      ..cubicTo(0, y + _tuck, _tuck, y, _corner, y)
      ..lineTo(w - _corner, y)
      ..cubicTo(w - _tuck, y, w, y + _tuck, w, y + _corner);
  }

  Path _morphEdge(double w, double t) {
    final path = Path();
    void to(double x, double shoulder) {
      final passed = (t * (1 + _lag) - _lag * x / w).clamp(0.0, 1.0);
      final swell = math.sin(math.pi * passed);
      final loginY = overhang + _sway * math.cos(math.pi * (x / w));
      final regY = overhang - lift + shoulder;
      final y = ui.lerpDouble(loginY, regY, Curves.easeInOutQuad.transform(passed))! -
          swell * swell * _crest;
      if (x == 0 && shoulder > 0) {
        path.moveTo(0, y);
      } else {
        path.lineTo(x, y);
      }
    }

    const corner = 10;
    const middle = 28;
    for (var i = 0; i <= corner; i++) {
      final u = i / corner;
      final v = 1 - u;
      final along = _corner * (1 - v * v * v);
      final down = _corner * v * v * v;
      to(along, down);
    }
    for (var i = 1; i < middle; i++) {
      to(_corner + (w - _corner * 2) * i / middle, 0);
    }
    for (var i = corner; i >= 0; i--) {
      final u = i / corner;
      final v = 1 - u;
      final along = _corner * (1 - v * v * v);
      final down = _corner * v * v * v;
      to(w - along, down);
    }
    return path;
  }

  @override
  bool shouldReclip(covariant SilkSheetClipper old) =>
      old.overhang != overhang || old.lift != lift || old.turn != turn;
}

/// Akıcı nefes alan ipek katmanlarını (`idle` + `turn`) cepteYURT renk paletinde çizer.
class SilkBackdrop extends StatelessWidget {
  const SilkBackdrop({
    super.key,
    required this.seedColor,
    required this.idle,
    required this.turn,
    required this.child,
  });

  final Color seedColor;
  final Animation<double> idle;
  final Animation<double> turn;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = Color.lerp(seedColor, Colors.black, isDark ? 0.34 : 0.14)!;
    return DecoratedBox(
      decoration: BoxDecoration(color: base),
      child: CustomPaint(
        painter: _SilkBackdropPainter(
          seedColor: seedColor,
          isDark: isDark,
          idle: idle,
          turn: turn,
        ),
        child: child,
      ),
    );
  }
}

class _SilkBackdropPainter extends CustomPainter {
  _SilkBackdropPainter({
    required this.seedColor,
    required this.isDark,
    required this.idle,
    required this.turn,
  }) : super(repaint: Listenable.merge([idle, turn]));

  final Color seedColor;
  final bool isDark;
  final Animation<double> idle;
  final Animation<double> turn;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = idle.value * math.pi * 2;
    final t = Curves.easeInOutCubic.transform(turn.value.clamp(0.0, 1.0));

    final deep = Color.lerp(seedColor, Colors.black, isDark ? 0.42 : 0.22)!;
    final mid = Color.lerp(seedColor, Colors.white, isDark ? 0.04 : 0.12)!;
    final glow = Color.lerp(seedColor, AppColors.apricot, 0.35)!;

    // Katman 1: Arka derin ipek dalgası
    _drawFold(
      canvas,
      w,
      h,
      yLeft: h * (0.48 - 0.16 * t) + math.sin(phase) * 5,
      yMid1: h * (0.72 - 0.22 * t) + math.cos(phase + 0.8) * 6,
      yMid2: h * (0.18 + 0.14 * t) + math.sin(phase + 1.4) * 5,
      yRight: h * (0.34 + 0.12 * t) + math.cos(phase + 2.0) * 5,
      topColor: mid.withValues(alpha: 0.45),
      bottomColor: deep.withValues(alpha: 0.85),
    );

    // Katman 2: Sıcak kayısı-altın vurgulu orta ipek kıvrımı
    _drawFold(
      canvas,
      w,
      h,
      yLeft: h * (0.58 - 0.14 * t) + math.cos(phase + 1.0) * 4,
      yMid1: h * (0.80 - 0.18 * t) + math.sin(phase + 1.8) * 5,
      yMid2: h * (0.36 + 0.12 * t) + math.cos(phase + 2.4) * 4,
      yRight: h * (0.52 + 0.10 * t) + math.sin(phase + 3.0) * 4,
      topColor: glow.withValues(alpha: 0.32),
      bottomColor: seedColor.withValues(alpha: 0.65),
    );

    // Katman 3: Ön yüz koyu zemin kıvrımı
    _drawFold(
      canvas,
      w,
      h,
      yLeft: h * (0.72 - 0.10 * t) + math.sin(phase + 2.2) * 3,
      yMid1: h * (0.88 - 0.10 * t) + math.cos(phase + 2.8) * 3,
      yMid2: h * (0.58 + 0.08 * t) + math.sin(phase + 3.4) * 3,
      yRight: h * (0.70 + 0.08 * t) + math.cos(phase + 4.0) * 3,
      topColor: seedColor.withValues(alpha: 0.88),
      bottomColor: deep,
    );
  }

  void _drawFold(
    Canvas canvas,
    double w,
    double h, {
    required double yLeft,
    required double yMid1,
    required double yMid2,
    required double yRight,
    required Color topColor,
    required Color bottomColor,
  }) {
    final path = Path()
      ..moveTo(0, yLeft)
      ..cubicTo(w * 0.33, yMid1, w * 0.66, yMid2, w, yRight)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final paint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, math.min(yLeft, yRight)),
        Offset(0, h),
        [topColor, bottomColor],
      );
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SilkBackdropPainter old) =>
      old.seedColor != seedColor || old.isDark != isDark;
}

/// Auth formlarında SnackBar/toast yerine butonun hemen üzerinde akıcı biçimde
/// açılıp kapanan satır içi hata/bilgi mesajı.
class InlineFormNotice extends StatelessWidget {
  const InlineFormNotice({
    super.key,
    required this.message,
    this.isError = true,
  });

  final String? message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isError
        ? (isDark ? const Color(0xFFE08585) : AppColors.danger)
        : (isDark ? const Color(0xFF5FC29A) : AppColors.success);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: message == null || message!.trim().isEmpty
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(
                    isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
                    size: 17,
                    color: accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      message!,
                      style: TextStyle(fontSize: 12.2, fontWeight: FontWeight.w600, color: accent, height: 1.35),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }
}
