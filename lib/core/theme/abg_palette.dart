import 'package:flutter/material.dart';

/// ABG's brand palette: soft teal accent, emerald/amber/red status tones and
/// teal icon badges.
///
/// These colours are presentation-only extras (tints, glows, gradients) that
/// the shadcn colour scheme does not carry. Screens read the active palette
/// with [AbgColors.of] so light and dark mode stay in sync.
class AbgColors {
  const AbgColors({
    required this.tealDeep,
    required this.teal,
    required this.tealBright,
    required this.tealSoft,
    required this.emerald,
    required this.emeraldBright,
    required this.emeraldSoft,
    required this.amber,
    required this.amberSoft,
    required this.red,
    required this.redSoft,
    required this.pageTop,
    required this.pageBottom,
    required this.shadow,
    required this.cardBorder,
    required this.chip,
  });

  final Color tealDeep;
  final Color teal;
  final Color tealBright;
  final Color tealSoft;
  final Color emerald;
  final Color emeraldBright;
  final Color emeraldSoft;
  final Color amber;
  final Color amberSoft;
  final Color red;
  final Color redSoft;
  final Color pageTop;
  final Color pageBottom;
  final Color shadow;
  final Color cardBorder;
  final Color chip;

  static const AbgColors light = AbgColors(
    tealDeep: Color(0xFF0F766E),
    teal: Color(0xFF0D9488),
    tealBright: Color(0xFF14B8A6),
    tealSoft: Color(0xFFE6FFFB),
    emerald: Color(0xFF059669),
    emeraldBright: Color(0xFF10B981),
    emeraldSoft: Color(0xFFD9F5EA),
    amber: Color(0xFFD97706),
    amberSoft: Color(0xFFFDF1D7),
    red: Color(0xFFDC2626),
    redSoft: Color(0xFFFDE8E8),
    pageTop: Color(0xFFFFFFFF),
    pageBottom: Color(0xFFEAF8F6),
    shadow: Color(0x1A0F766E),
    cardBorder: Color(0xFFE0ECEC),
    chip: Color(0xFFF0F6F6),
  );

  static const AbgColors dark = AbgColors(
    tealDeep: Color(0xFF115E59),
    teal: Color(0xFF0D9488),
    tealBright: Color(0xFF2DD4BF),
    tealSoft: Color(0xFF123B3A),
    emerald: Color(0xFF34D399),
    emeraldBright: Color(0xFF6EE7B7),
    emeraldSoft: Color(0xFF0F2F2A),
    amber: Color(0xFFFBBF24),
    amberSoft: Color(0xFF3A2A0E),
    red: Color(0xFFF87171),
    redSoft: Color(0xFF3A1717),
    pageTop: Color(0xFF0A1415),
    pageBottom: Color(0xFF0F2426),
    shadow: Color(0x59000000),
    cardBorder: Color(0xFF213A3C),
    chip: Color(0xFF16292B),
  );

  static AbgColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
