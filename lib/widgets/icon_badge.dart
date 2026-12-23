import 'package:flutter/material.dart';

import '../core/theme/abg_palette.dart';

/// An image-like icon badge: teal gradient tile, solid white glyph, glossy top
/// highlight and a soft teal glow. Used wherever the app would otherwise show
/// a flat line icon in a pale square.
class IconBadge extends StatelessWidget {
  const IconBadge({
    super.key,
    required this.icon,
    this.size = 44,
    this.radius,
    this.iconSize,
    this.colors,
    this.glowColor,
    this.iconColor = Colors.white,
    this.borderColor,
    this.glowOpacity = 0.30,
    this.highlightOpacity = 0.22,
  });

  final IconData icon;
  final double size;
  final double? radius;
  final double? iconSize;

  /// Overrides the default teal gradient (for example a red error badge).
  final List<Color>? colors;
  final Color? glowColor;
  final Color iconColor;
  final Color? borderColor;

  /// Strength of the soft coloured glow and the glossy top highlight.
  final double glowOpacity;
  final double highlightOpacity;

  @override
  Widget build(BuildContext context) {
    final palette = AbgColors.of(context);
    final r = radius ?? size * 0.3;
    final gradient =
        colors ?? [palette.tealDeep, palette.teal, palette.tealBright];
    final glow = glowColor ?? palette.tealBright;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
          stops: colors == null ? const [0.0, 0.55, 1.0] : null,
        ),
        borderRadius: BorderRadius.circular(r),
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.24),
        ),
        boxShadow: [
          if (glowOpacity > 0)
            BoxShadow(
              color: glow.withValues(alpha: glowOpacity),
              blurRadius: size * 0.5,
              offset: Offset(0, size * 0.2),
              spreadRadius: -size * 0.14,
            ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r - 1),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (highlightOpacity > 0)
              Positioned(
                top: -size * 0.42,
                left: -size * 0.1,
                right: -size * 0.1,
                height: size * 0.98,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: highlightOpacity),
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.elliptical(size, size * 0.55),
                    ),
                  ),
                ),
              ),
            Center(
              child: Icon(
                icon,
                color: iconColor,
                size: iconSize ?? size * 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
