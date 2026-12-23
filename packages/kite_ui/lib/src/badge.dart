import 'package:flutter/widgets.dart';

import '../shadcn.dart';
import 'tokens.dart';

/// Semantic tone, separate from the brand accent. A status has to read at a
/// glance without relying on the reader parsing the label.
enum KiteTone { neutral, success, warning, danger, info }

class KiteBadge extends StatelessWidget {
  const KiteBadge(this.label, {super.key, this.tone = KiteTone.neutral});

  final String label;
  final KiteTone tone;

  @override
  Widget build(BuildContext context) {
    final cs = ShadTheme.of(context).colorScheme;
    final c = KiteColors.of(context);
    final (bg, fg) = switch (tone) {
      KiteTone.neutral => (cs.muted, cs.mutedForeground),
      KiteTone.success => (c.successSoft, c.success),
      KiteTone.warning => (c.warningSoft, c.warning),
      KiteTone.danger => (c.dangerSoft, c.destructive),
      KiteTone.info => (c.infoSoft, c.info),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: ShadTheme.of(context).textTheme.small.copyWith(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          height: 1.2,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}
