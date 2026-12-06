import 'package:flutter/material.dart';
import 'package:kite_ui/shadcn.dart';

/// Kite's slate palette, with the same dark-mode destructive colours.
abstract final class AbgTheme {
  static ShadThemeData light() => _build(Brightness.light);
  static ShadThemeData dark() => _build(Brightness.dark);

  static ShadThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final base = dark
        ? const ShadSlateColorScheme.dark()
        : const ShadSlateColorScheme.light();
    return ShadThemeData(
      brightness: brightness,
      colorScheme: base.copyWith(
        destructive: dark ? const Color(0xfff87171) : const Color(0xffdc2626),
        destructiveForeground: dark
            ? const Color(0xff030712)
            : const Color(0xffffffff),
      ),
    );
  }
}
