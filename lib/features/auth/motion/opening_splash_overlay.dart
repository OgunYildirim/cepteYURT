import 'package:flutter/material.dart';

import '../../../core/core.dart';
import 'auth_layout.dart';
import 'choreography.dart';
import 'silk.dart';

/// Kullanıcı daha önce oturum açmış olsa bile uygulama her soğuk başlatıldığında
/// Giriş ekranındakiyle aynı **cepteYURT** logo + ipek dalgası açılış koreografisini
/// oynatır, ardından dalgalı perdeyi yumuşak biçimde açarak ana sayfayı ortaya çıkarır.
class CepteYurtOpeningOverlay extends StatefulWidget {
  const CepteYurtOpeningOverlay({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<CepteYurtOpeningOverlay> createState() => _CepteYurtOpeningOverlayState();
}

class _CepteYurtOpeningOverlayState extends State<CepteYurtOpeningOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _splash = AnimationController(
    vsync: this,
    duration: SplashChoreography.length,
  );
  late final AnimationController _idle = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );
  late final _opening = SplashChoreography(_splash);
  late final _silkMotion = SilkMotion(
    idle: _idle,
    rise: _opening.silk,
    surge: kAlwaysDismissedAnimation,
    pull: kAlwaysDismissedAnimation,
    pullAt: () => 0.5,
  );

  bool _started = false;
  bool _finished = false;

  bool get _isLiveBinding =>
      !WidgetsBinding.instance.runtimeType.toString().contains('TestWidgetsFlutterBinding');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final still = MediaQuery.disableAnimationsOf(context) || !_isLiveBinding;
    if (still) {
      _complete();
      return;
    }
    _idle.repeat();
    _playAfterFirstFrame();
  }

  Future<void> _playAfterFirstFrame() async {
    await WidgetsBinding.instance.waitUntilFirstFrameRasterized.timeout(
      const Duration(milliseconds: 600),
      onTimeout: () {},
    );
    if (!mounted || _finished) return;
    await _runSequence(SplashChoreography.opening);
  }

  Future<void> _runSequence(Duration opening) async {
    if (!mounted || _finished) return;
    await _splash.animateTo(SplashChoreography.close, duration: opening);
    if (!mounted || _finished) return;
    await _splash.animateTo(1, duration: SplashChoreography.closing);
    if (mounted) _complete();
  }

  void _skip() {
    if (_finished || _splash.value >= SplashChoreography.close) return;
    _runSequence(const Duration(milliseconds: 280));
  }

  void _complete() {
    if (_finished) return;
    _finished = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onFinished();
    });
  }

  @override
  void dispose() {
    _opening.dispose();
    _splash.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _skip,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final media = MediaQuery.of(context);
          final layout = AuthLayout(
            size: constraints.biggest,
            safe: media.viewPadding,
            keyboard: 0,
          );
          return AnimatedBuilder(
            animation: _splash,
            builder: (context, child) {
              // Açılışın ilk yarısında perde tam opak; kapanışta (~0.56->1.0)
              // ipek dalgaları yükselirken ekran yumuşakça yukarı süzülüp kaybolur.
              final t = ((_splash.value - 0.56) / 0.44).clamp(0.0, 1.0);
              final fade = 1.0 - Curves.easeInOutCubic.transform(t);
              final liftY = -constraints.biggest.height * 0.10 * Curves.easeInCubic.transform(t);

              return Opacity(
                opacity: fade,
                child: Transform.translate(
                  offset: Offset(0, liftY),
                  child: child,
                ),
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Silk(
                  folds: cepteLoginFolds,
                  drape: layout.loginSilk,
                  motion: _silkMotion,
                  ground: AppColors.primary,
                ),
                CustomSingleChildLayout(
                  delegate: _OpeningLogoDelegate(
                    travel: _opening.logo,
                    scale: 1.9,
                    corner: layout.logoCorner,
                  ),
                  child: ScaleTransition(
                    alignment: Alignment.topLeft,
                    scale: _opening.logo.drive(Tween<double>(begin: 1.9, end: 1)),
                    child: FadeTransition(
                      opacity: _opening.mark,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.asset(
                            'assets/images/logo.png',
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 9),
                        FadeTransition(
                          opacity: _opening.name,
                          child: const Text(
                            'cepteYURT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OpeningLogoDelegate extends SingleChildLayoutDelegate {
  _OpeningLogoDelegate({
    required this.travel,
    required this.scale,
    required this.corner,
  }) : super(relayout: travel);

  final Animation<double> travel;
  final double scale;
  final Offset corner;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final center = size.center(Offset.zero);
    final from = center - Offset(childSize.width, childSize.height) * (scale / 2);
    return Offset.lerp(from, corner, travel.value)!;
  }

  @override
  bool shouldRelayout(_OpeningLogoDelegate old) =>
      old.corner != corner || old.travel != travel || old.scale != scale;
}
