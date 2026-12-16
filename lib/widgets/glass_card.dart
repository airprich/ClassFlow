import 'package:flutter/material.dart';
import '../models/theme_settings.dart';
import '../theme/palettes.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.settings,
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.baseRadius = 18,
    this.borderColor,
    this.accentGlow,
    this.onTap,
  });

  final ThemeSettings settings;
  final ThemePalette palette;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double baseRadius;
  final Color? borderColor;
  final Color? accentGlow;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final r = settings.radiusValue(baseRadius);
    final radius = BorderRadius.circular(r);
    final effectiveSurface = palette.surface.withValues(alpha: settings.cardAlpha);
    final effectiveBorder = borderColor ?? palette.borderSubtle;

    return AnimatedContainer(
      duration: settings.animDuration(220),
      decoration: BoxDecoration(
        color: effectiveSurface,
        borderRadius: radius,
        border: Border.all(color: effectiveBorder, width: 1),
        boxShadow: [
          if (accentGlow != null)
            BoxShadow(
              color: accentGlow!.withValues(alpha: palette.dark ? 0.18 : 0.12),
              blurRadius: 20,
              offset: const Offset(0, 6),
            )
          else if (!palette.dark)
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}
