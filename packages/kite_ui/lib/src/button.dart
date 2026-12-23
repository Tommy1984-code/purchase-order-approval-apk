import 'package:flutter/widgets.dart';

import '../shadcn.dart';

enum KiteButtonVariant { primary, secondary, outline, ghost, destructive, link }

/// Buttons. Features use this, never `ShadButton` — see `_shadcn.dart`.
class KiteButton extends StatelessWidget {
  const KiteButton({
    super.key,
    required this.child,
    this.onPressed,
    this.variant = KiteButtonVariant.primary,
    this.leading,
    this.trailing,
    this.expands = false,
    this.enabled = true,
    this.backgroundColor,
    this.hoverBackgroundColor,
    this.pressedBackgroundColor,
    this.foregroundColor,
    this.gradient,
    this.shadows,
  });

  const KiteButton.secondary({
    super.key,
    required this.child,
    this.onPressed,
    this.leading,
    this.trailing,
    this.expands = false,
    this.enabled = true,
  }) : variant = KiteButtonVariant.secondary,
       backgroundColor = null,
       hoverBackgroundColor = null,
       pressedBackgroundColor = null,
       foregroundColor = null,
       gradient = null,
       shadows = null;

  const KiteButton.outline({
    super.key,
    required this.child,
    this.onPressed,
    this.leading,
    this.trailing,
    this.expands = false,
    this.enabled = true,
    this.foregroundColor,
    this.hoverBackgroundColor,
  }) : variant = KiteButtonVariant.outline,
       backgroundColor = null,
       pressedBackgroundColor = null,
       gradient = null,
       shadows = null;

  const KiteButton.ghost({
    super.key,
    required this.child,
    this.onPressed,
    this.leading,
    this.trailing,
    this.expands = false,
    this.enabled = true,
  }) : variant = KiteButtonVariant.ghost,
       backgroundColor = null,
       hoverBackgroundColor = null,
       pressedBackgroundColor = null,
       foregroundColor = null,
       gradient = null,
       shadows = null;

  const KiteButton.destructive({
    super.key,
    required this.child,
    this.onPressed,
    this.leading,
    this.trailing,
    this.expands = false,
    this.enabled = true,
  }) : variant = KiteButtonVariant.destructive,
       backgroundColor = null,
       hoverBackgroundColor = null,
       pressedBackgroundColor = null,
       foregroundColor = null,
       gradient = null,
       shadows = null;

  final Widget child;
  final VoidCallback? onPressed;
  final KiteButtonVariant variant;
  final Widget? leading;
  final Widget? trailing;
  final bool expands;
  final bool enabled;

  /// Optional one-off colour overrides for the primary variant. Null keeps
  /// the theme defaults.
  final Color? backgroundColor;
  final Color? hoverBackgroundColor;
  final Color? pressedBackgroundColor;
  final Color? foregroundColor;
  final Gradient? gradient;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    // `enabled` must reach ShadButton, not just gate onPressed — it is what
    // dims the button. Nulling the callback alone leaves a disabled control
    // looking identical to an active one.
    final press = enabled ? onPressed : null;
    final width = expands ? double.infinity : null;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: switch (variant) {
        KiteButtonVariant.primary => ShadButton(
          onPressed: press,
          enabled: enabled,
          leading: leading,
          trailing: trailing,
          width: width,
          height: 0,
          expands: false,
          backgroundColor: backgroundColor,
          hoverBackgroundColor: hoverBackgroundColor,
          pressedBackgroundColor: pressedBackgroundColor,
          foregroundColor: foregroundColor,
          gradient: gradient,
          shadows: shadows,
          child: Flexible(child: child),
        ),
        KiteButtonVariant.secondary => ShadButton.secondary(
          onPressed: press,
          enabled: enabled,
          leading: leading,
          trailing: trailing,
          width: width,
          height: 0,
          expands: false,
          child: Flexible(child: child),
        ),
        KiteButtonVariant.outline => ShadButton.outline(
          onPressed: press,
          enabled: enabled,
          leading: leading,
          trailing: trailing,
          width: width,
          height: 0,
          expands: false,
          foregroundColor: foregroundColor,
          hoverBackgroundColor: hoverBackgroundColor,
          child: Flexible(child: child),
        ),
        KiteButtonVariant.ghost => ShadButton.ghost(
          onPressed: press,
          enabled: enabled,
          leading: leading,
          trailing: trailing,
          width: width,
          height: 0,
          expands: false,
          child: Flexible(child: child),
        ),
        KiteButtonVariant.destructive => ShadButton.destructive(
          onPressed: press,
          enabled: enabled,
          leading: leading,
          trailing: trailing,
          width: width,
          height: 0,
          expands: false,
          child: Flexible(child: child),
        ),
        KiteButtonVariant.link => ShadButton.link(
          onPressed: press,
          enabled: enabled,
          child: Flexible(child: child),
        ),
      },
    );
  }
}
