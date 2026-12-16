import 'package:flutter/material.dart';

class AppIconMeta {
  final String id;
  final String name;
  final String subtitle;
  final Color bgA;
  final Color bgB;
  final Color top;
  final Color mid;
  final Color fold;
  final Color deep;
  final bool festive;

  const AppIconMeta({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.bgA,
    required this.bgB,
    required this.top,
    required this.mid,
    required this.fold,
    required this.deep,
    this.festive = false,
  });
}

const List<AppIconMeta> kAppIcons = [
  AppIconMeta(
    id: 'classic',
    name: 'Классика',
    subtitle: 'Голубая лента',
    bgA: Color(0xFF0F172A),
    bgB: Color(0xFF1E3A8A),
    top: Color(0xFF54C5F8),
    mid: Color(0xFF54C5F8),
    fold: Color(0xFF29B6F6),
    deep: Color(0xFF01579B),
  ),
  AppIconMeta(
    id: 'neon',
    name: 'Неон',
    subtitle: 'Розовый и фиолет',
    bgA: Color(0xFF0D0421),
    bgB: Color(0xFF2E0B5E),
    top: Color(0xFFFF5CE5),
    mid: Color(0xFFC084FC),
    fold: Color(0xFF9333EA),
    deep: Color(0xFF5B21B6),
  ),
  AppIconMeta(
    id: 'cyber',
    name: 'Кибер',
    subtitle: 'Изумруд и матрица',
    bgA: Color(0xFF02110E),
    bgB: Color(0xFF063B31),
    top: Color(0xFF00FF9C),
    mid: Color(0xFF22D3EE),
    fold: Color(0xFF0D9488),
    deep: Color(0xFF0F766E),
  ),
  AppIconMeta(
    id: 'gold',
    name: 'Золото',
    subtitle: 'Тёмный премиум',
    bgA: Color(0xFF12100E),
    bgB: Color(0xFF2C2214),
    top: Color(0xFFFDE68A),
    mid: Color(0xFFF59E0B),
    fold: Color(0xFFD97706),
    deep: Color(0xFF92400E),
  ),
  AppIconMeta(
    id: 'newyear',
    name: 'Новогодняя',
    subtitle: 'Хвоя, золото и снег',
    bgA: Color(0xFF061912),
    bgB: Color(0xFF143D2B),
    top: Color(0xFF34D399),
    mid: Color(0xFFEF4444),
    fold: Color(0xFFFBBF24),
    deep: Color(0xFFB91C1C),
    festive: true,
  ),
];

class AppIconPreview extends StatelessWidget {
  const AppIconPreview({super.key, required this.meta, this.size = 54});

  final AppIconMeta meta;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [meta.bgA, meta.bgB],
        ),
      ),
      child: CustomPaint(
        painter: _RibbonIconPainter(meta),
      ),
    );
  }
}

class _RibbonIconPainter extends CustomPainter {
  const _RibbonIconPainter(this.meta);

  final AppIconMeta meta;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 108.0;
    Offset pt(double x, double y) => Offset(x * s, y * s);

    final topPath = Path()
      ..moveTo(pt(56.5, 24).dx, pt(56.5, 24).dy)
      ..lineTo(pt(30, 50.5).dx, pt(30, 50.5).dy)
      ..lineTo(pt(38.5, 59).dx, pt(38.5, 59).dy)
      ..lineTo(pt(73.5, 24).dx, pt(73.5, 24).dy)
      ..close();
    canvas.drawPath(topPath, Paint()..color = meta.top);

    final midPath = Path()
      ..moveTo(pt(56.5, 48.5).dx, pt(56.5, 48.5).dy)
      ..lineTo(pt(42.5, 62.5).dx, pt(42.5, 62.5).dy)
      ..lineTo(pt(51, 71).dx, pt(51, 71).dy)
      ..lineTo(pt(73.5, 48.5).dx, pt(73.5, 48.5).dy)
      ..close();
    canvas.drawPath(midPath, Paint()..color = meta.mid);

    final foldPath = Path()
      ..moveTo(pt(42.5, 62.5).dx, pt(42.5, 62.5).dy)
      ..lineTo(pt(51, 71).dx, pt(51, 71).dy)
      ..lineTo(pt(59.5, 62.5).dx, pt(59.5, 62.5).dy)
      ..lineTo(pt(51, 54).dx, pt(51, 54).dy)
      ..close();
    canvas.drawPath(foldPath, Paint()..color = meta.fold);

    final deepPath = Path()
      ..moveTo(pt(51, 71).dx, pt(51, 71).dy)
      ..lineTo(pt(59.5, 62.5).dx, pt(59.5, 62.5).dy)
      ..lineTo(pt(73.5, 76.5).dx, pt(73.5, 76.5).dy)
      ..lineTo(pt(56.5, 76.5).dx, pt(56.5, 76.5).dy)
      ..close();
    canvas.drawPath(deepPath, Paint()..color = meta.deep);

    if (meta.festive) {
      final snow = Paint()..color = Colors.white.withValues(alpha: 0.8);
      canvas.drawCircle(pt(34, 30), 2.2 * s, snow);
      canvas.drawCircle(pt(75, 38), 2.0 * s, snow);
      canvas.drawCircle(pt(36, 73), 2.4 * s, Paint()..color = const Color(0xFFFBBF24));
    }
  }

  @override
  bool shouldRepaint(covariant _RibbonIconPainter oldDelegate) =>
      oldDelegate.meta.id != meta.id;
}
