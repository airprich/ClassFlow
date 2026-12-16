import 'package:flutter/material.dart';
import '../models/theme_settings.dart';
import '../theme/palettes.dart';

/// Responsive selector that never wraps or clips labels on narrow (320dp) screens.
class PillSelector<T> extends StatelessWidget {
  const PillSelector({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelect,
    required this.settings,
    required this.palette,
  });

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelect;
  final ThemeSettings settings;
  final ThemePalette palette;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(settings.radiusValue(12));
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.inset,
        borderRadius: radius,
        border: Border.all(color: palette.borderSubtle),
      ),
      child: Row(
        children: items.map((item) {
          final isSelected = item.$1 == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(item.$1),
              child: AnimatedContainer(
                duration: settings.animDuration(160),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? palette.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(settings.radiusValue(9)),
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    item.$2,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? palette.accentFg : palette.onBg,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
