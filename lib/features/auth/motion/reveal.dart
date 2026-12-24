import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// [presence] 0→1 arasında ilerlerken [child] öğesini soluklaştırarak yerine kaydırır.
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.presence,
    this.from = const Offset(0, 0.55),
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

/// İki metin arasında kalkış panosu (departure board) gibi dikey yuvarlanma geçişi.
class Roll extends AnimatedWidget {
  const Roll({
    super.key,
    required Animation<double> turn,
    required this.before,
    required this.after,
  }) : super(listenable: turn);

  final Widget before;
  final Widget after;

  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value.clamp(0.0, 1.0);
    Widget piece(Widget child, double presence, double shift) {
      final out = presence < 0.5;
      return IgnorePointer(
        ignoring: out,
        child: ExcludeSemantics(
          excluding: out,
          child: Opacity(
            opacity: ((presence - 0.5) / 0.5).clamp(0.0, 1.0),
            child: FractionalTranslation(
              translation: Offset(0, shift),
              child: child,
            ),
          ),
        ),
      );
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        if (t < 1) piece(before, 1 - t, -0.6 * t),
        if (t > 0) piece(after, t, 0.6 * (1 - t)),
      ],
    );
  }
}

/// Başlık satırlarını soldan sağa yumuşak bir ışık süpürmesiyle sahneye alır.
class LightReveal extends StatelessWidget {
  const LightReveal({super.key, required this.presence, required this.child});

  final Animation<double> presence;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: presence.drive(
        Tween<Offset>(begin: const Offset(0, 0.65), end: Offset.zero),
      ),
      child: _SoftWipe(presence: presence, child: child),
    );
  }
}

class _SoftWipe extends SingleChildRenderObjectWidget {
  const _SoftWipe({required this.presence, required super.child});
  final Animation<double> presence;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSoftWipe(presence);

  @override
  void updateRenderObject(BuildContext context, _RenderSoftWipe renderObject) =>
      renderObject.presence = presence;
}

class _RenderSoftWipe extends RenderProxyBox {
  _RenderSoftWipe(this._presence);

  static const _edge = 0.45;
  Animation<double> _presence;

  set presence(Animation<double> value) {
    if (value == _presence) return;
    if (attached) {
      _presence.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _presence = value;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _presence.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _presence.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final p = _presence.value;
    if (p <= 0 || p >= 1) {
      layer = null;
      if (p >= 1) super.paint(context, offset);
      return;
    }
    final area = (offset & size).inflate(size.height * 0.4);
    final front = p * (1 + _edge);
    final mask = (layer as ShaderMaskLayer?) ?? ShaderMaskLayer();
    layer = mask
      ..maskRect = area
      ..blendMode = BlendMode.dstIn
      ..shader = LinearGradient(
        colors: const [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        stops: [(front - _edge).clamp(0.0, 1.0), front.clamp(0.0, 1.0)],
      ).createShader(Offset.zero & area.size);
    context.pushLayer(mask, super.paint, offset);
  }
}

/// Widget'ı etkileşim ve ekran okuyucudan gizler (sadece aktif form erişilebilir).
class Available extends StatelessWidget {
  const Available({super.key, required this.when, this.hide = false, required this.child});
  final bool when;
  final bool hide;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
        offstage: hide,
        child: IgnorePointer(
          ignoring: !when,
          child: ExcludeFocus(
            excluding: !when,
            child: ExcludeSemantics(excluding: !when, child: child),
          ),
        ),
      );
}
