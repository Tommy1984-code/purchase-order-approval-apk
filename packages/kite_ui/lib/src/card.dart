import 'package:flutter/material.dart';

import 'badge.dart';
import 'tokens.dart';

class KiteCard extends StatelessWidget {
  const KiteCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final c = KiteColors.of(context);
    final t = KiteText.of(context);
    return Container(
      padding: padding ?? const EdgeInsets.all(KiteSpace.xl),
      decoration: BoxDecoration(
        color: c.card,
        border: Border.all(color: c.border),
        borderRadius: KiteRadius.allLg,
        boxShadow: [
          BoxShadow(
            color: c.shadow,
            blurRadius: 26,
            offset: const Offset(0, 12),
            spreadRadius: -14,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    title!,
                    style: t.large.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: KiteSpace.lg),
          ],
          Flexible(child: child),
        ],
      ),
    );
  }
}

/// The dashboard stat tile. State is encoded in form as well as number — the
/// delta carries its own tone so direction reads before the digits do.
class KiteStat extends StatelessWidget {
  const KiteStat({
    super.key,
    required this.label,
    required this.value,
    this.delta,
    this.deltaTone = KiteTone.neutral,
    this.onTap,
    this.icon,
    this.tone = KiteTone.info,
  });

  final String label;
  final String value;
  final String? delta;
  final KiteTone deltaTone;

  /// Makes the tile tappable when set; the look is unchanged without it.
  final VoidCallback? onTap;

  /// Optional glyph shown in a soft rounded bubble beside the label.
  final IconData? icon;

  /// Tints the icon bubble and the tile corner glow.
  final KiteTone tone;

  @override
  Widget build(BuildContext context) {
    final c = KiteColors.of(context);
    final t = KiteText.of(context);
    final deltaColor = switch (deltaTone) {
      KiteTone.success => c.success,
      KiteTone.danger => c.destructive,
      KiteTone.warning => c.warning,
      _ => c.mutedForeground,
    };
    final (bubbleBg, bubbleFg) = switch (tone) {
      KiteTone.success => (c.successSoft, c.success),
      KiteTone.warning => (c.warningSoft, c.warning),
      KiteTone.danger => (c.dangerSoft, c.destructive),
      KiteTone.neutral => (c.muted, c.mutedForeground),
      KiteTone.info => (c.infoSoft, c.primary),
    };
    final content = Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: bubbleBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 19, color: bubbleFg),
                ),
                const SizedBox(width: KiteSpace.md),
              ],
              Expanded(
                child: Text(
                  label,
                  style: t.muted.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: KiteSpace.md),
          Text(
            value,
            style: t.h3.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              height: 1.1,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (delta != null) ...[
            const SizedBox(height: 6),
            Text(
              delta!,
              style: t.small.copyWith(
                color: deltaColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
    final decoration = BoxDecoration(
      color: c.card,
      border: Border.all(color: c.border),
      borderRadius: KiteRadius.allLg,
      boxShadow: [
        BoxShadow(
          color: c.shadow,
          blurRadius: 24,
          offset: const Offset(0, 10),
          spreadRadius: -12,
        ),
      ],
    );
    if (onTap == null) {
      return Container(decoration: decoration, child: content);
    }
    return Container(
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(onTap: onTap, child: content),
      ),
    );
  }
}
