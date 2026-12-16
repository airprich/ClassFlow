import 'package:flutter/material.dart';
import '../models/theme_settings.dart';
import '../theme/palettes.dart';

class ThemedBackground extends StatefulWidget {
  const ThemedBackground({
    super.key,
    required this.settings,
    required this.palette,
    required this.child,
  });

  final ThemeSettings settings;
  final ThemePalette palette;
  final Widget child;

  @override
  State<ThemedBackground> createState() => _ThemedBackgroundState();
}

class _ThemedBackgroundState extends State<ThemedBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.palette;
    final style = widget.settings.bgStyle;
    final animate =
        widget.settings.animation != AnimMode.off && style == BgStyle.aurora;

    return AnimatedContainer(
      duration: widget.settings.animDuration(300),
      decoration: BoxDecoration(
        color: style == BgStyle.solid ? pal.bg : null,
        gradient: style == BgStyle.solid
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [pal.bg, pal.bgEnd],
              ),
      ),
      child: Stack(
        children: [
          if (style == BgStyle.aurora)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = animate ? _controller.value : 0.35;
                  return CustomPaint(
                    painter: _AuroraPainter(
                      colorA: pal.lessonA.withValues(alpha: pal.dark ? 0.16 : 0.10),
                      colorB: pal.breakA.withValues(alpha: pal.dark ? 0.14 : 0.09),
                      shift: t,
                    ),
                  );
                },
              ),
            ),
          widget.child,
        ],
      ),
    );
  }
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter({
    required this.colorA,
    required this.colorB,
    required this.shift,
  });

  final Color colorA;
  final Color colorB;
  final double shift;

  @override
  void paint(Canvas canvas, Size size) {
    final c1 = Offset(
      size.width * (0.2 + 0.25 * shift),
      size.height * (0.15 + 0.08 * shift),
    );
    final r1 = size.shortestSide * 0.72;
    canvas.drawCircle(
      c1,
      r1,
      Paint()
        ..shader = RadialGradient(
          colors: [colorA, colorA.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c1, radius: r1)),
    );

    final c2 = Offset(
      size.width * (0.85 - 0.2 * shift),
      size.height * (0.78 - 0.12 * shift),
    );
    final r2 = size.shortestSide * 0.68;
    canvas.drawCircle(
      c2,
      r2,
      Paint()
        ..shader = RadialGradient(
          colors: [colorB, colorB.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: c2, radius: r2)),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter oldDelegate) =>
      oldDelegate.shift != shift ||
      oldDelegate.colorA != colorA ||
      oldDelegate.colorB != colorB;
}
