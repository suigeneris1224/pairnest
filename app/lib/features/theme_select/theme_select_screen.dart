import 'package:flutter/material.dart';

import '../../core/theme/app_icons.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';

/// The palette picker: setup's Ready screen and Personalize.
class PaletteGrid extends StatelessWidget {
  const PaletteGrid({super.key, required this.selectedId, required this.onSelect, this.shrinkWrap = false});

  final String selectedId;
  final ValueChanged<String> onSelect;

  /// Sizes to its content inside another scrolling list.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: shrinkWrap,
      physics: shrinkWrap ? const NeverScrollableScrollPhysics() : null,
      crossAxisCount: 2,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      childAspectRatio: 1.05,
      children: [
        for (final palette in allPalettes)
          PaletteCard(palette: palette, selected: palette.id == selectedId, onTap: () => onSelect(palette.id)),
      ],
    );
  }
}

class PaletteCard extends StatelessWidget {
  const PaletteCard({super.key, required this.palette, required this.selected, required this.onTap});

  final PairnestPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final current = context.pn;
    final tint = palette.isDark ? palette.surface : palette.soft;
    return Semantics(
      selected: selected,
      button: true,
      label: '${palette.name} theme',
      child: PressScale(
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: Motion.fast,
            curve: Motion.curve,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: palette.isDark ? 1 : 0.7),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: selected ? current.primaryDeep : Colors.transparent, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PaletteSwatch(palette: palette),
                    const Spacer(),
                    if (selected) Icon(AppIcons.checkFill, color: current.primaryDeep, size: 22),
                  ],
                ),
                const Spacer(),
                Text(
                  palette.name,
                  style: TextStyle(fontWeight: FontWeight.w700, color: palette.text),
                ),
                const SizedBox(height: 4),
                Text(
                  palette.tagline,
                  style: TextStyle(fontSize: TextSize.caption, color: palette.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Two overlapping circles previewing a palette.
class PaletteSwatch extends StatelessWidget {
  const PaletteSwatch({super.key, required this.palette, this.size = 34});

  final PairnestPalette palette;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size * 1.6,
      height: size,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.isDark ? palette.primary : palette.soft,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
          CircleAvatar(radius: size / 2, backgroundColor: palette.isDark ? const Color(0xFF3A4566) : palette.primary),
        ],
      ),
    );
  }
}
