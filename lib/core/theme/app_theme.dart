import 'package:flutter/material.dart';
import 'package:kite_ui/shadcn.dart';

import 'abg_palette.dart';

/// ABG theme: soft teal and emerald, tuned for light and dark mode.
abstract final class AbgTheme {
  static const String fontFamily = 'Poppins';

  static ShadThemeData light() => _build(Brightness.light);
  static ShadThemeData dark() => _build(Brightness.dark);

  static ShadColorScheme scheme(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const ShadColorScheme(
        background: Color(0xFF0A1415),
        foreground: Color(0xFFE6F0EF),
        card: Color(0xFF111E20),
        cardForeground: Color(0xFFE6F0EF),
        popover: Color(0xFF142426),
        popoverForeground: Color(0xFFE6F0EF),
        primary: Color(0xFF2DD4BF),
        primaryForeground: Color(0xFFFFFFFF),
        secondary: Color(0xFF17302E),
        secondaryForeground: Color(0xFFCCFBF1),
        muted: Color(0xFF172A2B),
        mutedForeground: Color(0xFF93ABAB),
        accent: Color(0xFF153330),
        accentForeground: Color(0xFF99F6E4),
        destructive: Color(0xFFF87171),
        destructiveForeground: Color(0xFF0A1415),
        border: Color(0xFF213A3C),
        input: Color(0xFF2B4749),
        ring: Color(0xFF5EEAD4),
        selection: Color(0xFF115E59),
        custom: {
          'success': Color(0xFF34D399),
          'warning': Color(0xFFFBBF24),
          'info': Color(0xFF2DD4BF),
          'successSoft': Color(0xFF0F2F2A),
          'warningSoft': Color(0xFF3A2A0E),
          'dangerSoft': Color(0xFF3A1717),
          'infoSoft': Color(0xFF123B3A),
          'shadow': Color(0x59000000),
        },
      );
    }
    return const ShadColorScheme(
      background: Color(0xFFF4F7F7),
      foreground: Color(0xFF10201F),
      card: Color(0xFFFFFFFF),
      cardForeground: Color(0xFF10201F),
      popover: Color(0xFFFFFFFF),
      popoverForeground: Color(0xFF10201F),
      primary: Color(0xFF0F766E),
      primaryForeground: Color(0xFFFFFFFF),
      secondary: Color(0xFFE6FFFB),
      secondaryForeground: Color(0xFF115E59),
      muted: Color(0xFFEEF5F4),
      mutedForeground: Color(0xFF5E7373),
      accent: Color(0xFFE6FFFB),
      accentForeground: Color(0xFF0F766E),
      destructive: Color(0xFFDC2626),
      destructiveForeground: Color(0xFFFFFFFF),
      border: Color(0xFFE0ECEC),
      input: Color(0xFFD6E6E4),
      ring: Color(0xFF14B8A6),
      selection: Color(0xFF99F6E4),
      custom: {
        'success': Color(0xFF047857),
        'warning': Color(0xFFB45309),
        'info': Color(0xFF0F766E),
        'successSoft': Color(0xFFD9F5EA),
        'warningSoft': Color(0xFFFDF1D7),
        'dangerSoft': Color(0xFFFDE8E8),
        'infoSoft': Color(0xFFE6FFFB),
        'shadow': Color(0x1A0F766E),
      },
    );
  }

  static ShadThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final palette = dark ? AbgColors.dark : AbgColors.light;
    final colors = scheme(brightness);
    const radius = BorderRadius.all(Radius.circular(14));
    const inputRadius = BorderRadius.all(Radius.circular(14));

    final textTheme = ShadTextTheme(
      family: fontFamily,
      h3: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 26,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -0.5,
      ),
      h4: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.3,
        letterSpacing: -0.2,
      ),
      p: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      lead: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      large: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
        letterSpacing: -0.1,
      ),
      small: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        height: 1.4,
      ),
      muted: const TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
    );

    final buttonText = const TextStyle(
      fontFamily: fontFamily,
      fontWeight: FontWeight.w600,
      fontSize: 14,
      letterSpacing: 0.1,
    );

    final primaryButton = ShadButtonTheme(
      backgroundColor: palette.teal,
      hoverBackgroundColor: palette.tealBright,
      pressedBackgroundColor: palette.tealDeep,
      foregroundColor: Colors.white,
      hoverForegroundColor: Colors.white,
      pressedForegroundColor: Colors.white,
      textStyle: buttonText,
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? [palette.teal, palette.tealBright]
            : [palette.tealDeep, palette.tealBright],
      ),
      shadows: [
        BoxShadow(
          color: palette.teal.withValues(alpha: dark ? 0.36 : 0.26),
          blurRadius: 18,
          offset: const Offset(0, 8),
          spreadRadius: -4,
        ),
      ],
    );

    final secondaryButton = ShadButtonTheme(
      backgroundColor: colors.secondary,
      hoverBackgroundColor: palette.tealSoft,
      foregroundColor: colors.secondaryForeground,
      hoverForegroundColor: colors.primary,
      textStyle: buttonText,
    );

    final outlineButton = ShadButtonTheme(
      backgroundColor: dark ? palette.chip : Colors.white,
      hoverBackgroundColor: palette.tealSoft,
      foregroundColor: colors.foreground,
      hoverForegroundColor: colors.primary,
      textStyle: buttonText,
    );

    final destructiveButton = ShadButtonTheme(
      backgroundColor: colors.destructive,
      hoverBackgroundColor: palette.red,
      foregroundColor: colors.destructiveForeground,
      textStyle: buttonText,
      shadows: [
        BoxShadow(
          color: palette.red.withValues(alpha: 0.25),
          blurRadius: 16,
          offset: const Offset(0, 6),
          spreadRadius: -4,
        ),
      ],
    );

    final inputDecoration = ShadDecoration(
      color: dark ? const Color(0xFF16292B) : const Color(0xFFF4F8F8),
      border: ShadBorder.all(
        color: dark ? const Color(0xFF2B4749) : const Color(0xFFDCEAE8),
        width: 1,
        radius: inputRadius,
      ),
      focusedBorder: ShadBorder.all(
        color: colors.ring,
        width: 1.6,
        radius: inputRadius,
      ),
      errorBorder: ShadBorder.all(
        color: colors.destructive,
        width: 1.4,
        radius: inputRadius,
      ),
      secondaryBorder: ShadBorder.none,
      secondaryFocusedBorder: ShadBorder.none,
      secondaryErrorBorder: ShadBorder.none,
    );

    final inputTheme = ShadInputTheme(
      decoration: inputDecoration,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: colors.foreground,
      ),
      placeholderStyle: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        color: colors.mutedForeground,
      ),
      cursorColor: palette.tealBright,
    );

    final selectTheme = ShadSelectTheme(
      decoration: inputDecoration,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );

    final dialogTheme = ShadDialogTheme(
      radius: BorderRadius.circular(22),
      backgroundColor: colors.card,
      padding: const EdgeInsets.all(24),
      shadows: [
        BoxShadow(
          color: palette.shadow,
          blurRadius: 44,
          offset: const Offset(0, 20),
          spreadRadius: -8,
        ),
      ],
    );

    return ShadThemeData(
      brightness: brightness,
      colorScheme: colors,
      radius: radius,
      textTheme: textTheme,
      primaryButtonTheme: primaryButton,
      secondaryButtonTheme: secondaryButton,
      outlineButtonTheme: outlineButton,
      destructiveButtonTheme: destructiveButton,
      inputTheme: inputTheme,
      selectTheme: selectTheme,
      primaryDialogTheme: dialogTheme,
      alertDialogTheme: dialogTheme,
    );
  }
}
