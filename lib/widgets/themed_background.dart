import 'dart:math' as math;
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
    with TickerProviderStateMixin {
  late final AnimationController _auroraCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat(reverse: true);

  late final AnimationController _snowCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
  )..repeat();

  @override
  void dispose() {
    _auroraCtrl.dispose();
    _snowCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.palette;
    final style = widget.settings.bgStyle;
    final animate =
        widget.settings.animation != AnimMode.off && style == BgStyle.aurora;
    final isNewYear = widget.settings.themeId == 'newyear';
    final showSnow = isNewYear && widget.settings.newYearSnow;
    final showGarland = isNewYear && widget.settings.newYearGarland;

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
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _auroraCtrl,
                  builder: (context, _) {
                    final t = animate ? _auroraCtrl.value : 0.35;
                    return CustomPaint(
                      painter: _AuroraPainter(
                        colorA:
                            pal.lessonA.withValues(alpha: pal.dark ? 0.16 : 0.10),
                        colorB:
                            pal.breakA.withValues(alpha: pal.dark ? 0.14 : 0.09),
                        shift: t,
                      ),
                    );
                  },
                ),
              ),
            ),
          if (showSnow)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: _snowCtrl,
                  builder: (context, _) {
                    final t = widget.settings.animation == AnimMode.off
                        ? 0.25
                        : _snowCtrl.value;
                    return CustomPaint(
                      painter: _SnowPainter(progress: t),
                    );
                  },
                ),
              ),
            ),
          widget.child,
          if (showGarland)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 28,
              child: IgnorePointer(
                child: SafeArea(
                  bottom: false,
                  child: AnimatedBuilder(
                    animation: _auroraCtrl,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _GarlandPainter(phase: _auroraCtrl.value),
                      );
                    },
                  ),
                ),
              ),
            ),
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

class _SnowPainter extends CustomPainter {
  _SnowPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.28);
    const count = 28;
    for (var i = 0; i < count; i++) {
      final seed = (i * 73 + 17) % 100;
      final speed = 1 + (i % 3);
      final xBase = (seed / 100.0) * size.width;
      final sway = math.sin((progress * 2 * math.pi) + i) * 10;
      final y = ((progress * speed + (i / count)) % 1.0) * size.height;
      final radius = 1.4 + (i % 3) * 0.8;
      canvas.drawCircle(Offset(xBase + sway, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SnowPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _GarlandPainter extends CustomPainter {
  _GarlandPainter({required this.phase});

  final double phase;

  static const _colors = [
    Color(0xFFEF4444),
    Color(0xFFFBBF24),
    Color(0xFF10B981),
    Color(0xFF38BDF8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final wirePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()..moveTo(0, 2);
    const bulbs = 12;
    final step = size.width / bulbs;
    for (var i = 0; i < bulbs; i++) {
      final x1 = i * step + step * 0.5;
      final x2 = (i + 1) * step;
      path.quadraticBezierTo(x1, 10, x2, 2);
    }
    canvas.drawPath(path, wirePaint);

    for (var i = 0; i < bulbs; i++) {
      final x = i * step + step * 0.5;
      final c = _colors[i % _colors.length];
      final pulse = 0.45 + 0.35 * math.sin((phase * 2 * math.pi) + i * 0.9);
      canvas.drawCircle(
        Offset(x, 7),
        5.5,
        Paint()..color = c.withValues(alpha: pulse * 0.35),
      );
      canvas.drawCircle(
        Offset(x, 7),
        2.5,
        Paint()..color = c.withValues(alpha: pulse),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GarlandPainter oldDelegate) =>
      oldDelegate.phase != phase;
}
