import 'package:flutter/material.dart';

import 'icon_badge.dart';

/// The app mark: a rounded soft-teal gradient tile with a white approval icon
/// and a soft teal glow.
///
/// Used on the splash screen, the login page and the shell chrome so the app
/// reads as one brand instead of the old Kite triangle icon.
class AbgLogo extends StatelessWidget {
  const AbgLogo({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IconBadge(
      icon: Icons.fact_check_rounded,
      size: size,
      radius: size * 0.3,
      iconSize: size * 0.52,
    );
  }
}
