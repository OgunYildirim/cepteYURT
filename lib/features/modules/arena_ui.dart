import 'package:flutter/material.dart';

import '../../core/core.dart';
import 'efootball_store.dart';

/// Yarışma Arenası görsel dili: uygulamanın kendi teal / kayısı / beyaz paletiyle uyumlu.
class Arena {
  static const cyan = AppColors.primary;
  static const amber = AppColors.apricot;
  static const red = AppColors.danger;
  static const green = AppColors.success;

  static Color mutedColor(BuildContext context) => mutedTextColor(context);

  static const headerGradient = LinearGradient(
    colors: [AppColors.primary, Color(0xFF154549), Color(0xFF235D63)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// `**kalın**` ve `!!kırmızı vurgu!!` işaretlerini temaya uyumlu biçimlendirir.
  static TextSpan rich(BuildContext context, String text, {double size = 13}) {
    final scheme = Theme.of(context).colorScheme;
    final baseColor = scheme.onSurface.withValues(alpha: 0.82);
    final base = TextStyle(fontSize: size, color: baseColor, height: 1.4);
    final spans = <InlineSpan>[];
    final re = RegExp(r'!!(.+?)!!|\*\*(.+?)\*\*');
    var last = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > last) spans.add(TextSpan(text: text.substring(last, m.start)));
      if (m.group(1) != null) {
        spans.add(TextSpan(
          text: m.group(1)!.replaceAll('**', ''),
          style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.danger),
        ));
      } else {
        final boldText = m.group(2)!;
        if (boldText.contains('!!')) {
          spans.add(rich(context, boldText, size: size));
        } else {
          spans.add(TextSpan(
            text: boldText,
            style: TextStyle(fontWeight: FontWeight.w800, color: scheme.onSurface),
          ));
        }
      }
      last = m.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: base, children: spans);
  }

  static IconData ruleIcon(String name) => switch (name) {
        'schedule' => Icons.schedule_rounded,
        'meeting_room' => Icons.meeting_room_rounded,
        'badge' => Icons.badge_rounded,
        'how_to_vote' => Icons.how_to_vote_rounded,
        'wifi_off' => Icons.wifi_off_rounded,
        _ => Icons.rule_rounded,
      };
}

class ArenaPanel extends StatelessWidget {
  const ArenaPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderColor,
    this.gradient,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Gradient? gradient;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? Theme.of(context).cardColor : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor ?? subtleBorderColor(context)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.18 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(18), onTap: onTap, child: box),
    );
  }
}

class ArenaTag extends StatelessWidget {
  const ArenaTag(this.text, {super.key, this.color = AppColors.primary, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12.5, color: color), const SizedBox(width: 4)],
          Text(
            text,
            style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.3),
          ),
        ]),
      );
}

/// Damalı yarış şeridi.
class ChequeredStrip extends StatelessWidget {
  const ChequeredStrip({super.key, this.height = 8});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(painter: _ChequeredPainter()),
      );
}

class _ChequeredPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.height / 2;
    final light = Paint()..color = AppColors.primary.withValues(alpha: 0.16);
    final dark = Paint()..color = AppColors.primary.withValues(alpha: 0.42);
    final cols = (size.width / cell).ceil();
    for (var c = 0; c < cols; c++) {
      for (var r = 0; r < 2; r++) {
        canvas.drawRect(
          Rect.fromLTWH(c * cell, r * cell, cell, cell),
          (c + r).isEven ? light : dark,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Tam kural listesi (kural sayfası ve başvuru sayfasında ortak kullanılır).
class ArenaRulesList extends StatelessWidget {
  const ArenaRulesList({super.key, required this.sections});
  final List<EfRuleSection> sections;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final s in sections) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 8),
              child: Row(children: [
                Icon(Arena.ruleIcon(s.icon), color: accent, size: 18),
                const SizedBox(width: 8),
                Text(
                  s.title.toUpperCase(),
                  style: TextStyle(color: accent, fontWeight: FontWeight.w900, fontSize: 12.5, letterSpacing: 0.8),
                ),
              ]),
            ),
            for (final rule in s.rules)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 9),
                    child: Icon(Icons.circle, size: 6, color: AppColors.apricot),
                  ),
                  Expanded(child: Text.rich(Arena.rich(context, rule))),
                ]),
              ),
            const SizedBox(height: 4),
          ],
        ],
      );
  }
}
