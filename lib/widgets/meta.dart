import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

/// A label above its value, used in the order detail cards.
///
/// Labels are larger and bold; values are smaller, regular weight and muted.
class Meta extends StatelessWidget {
  const Meta({
    super.key,
    required this.label,
    required this.value,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.tabular = false,
  });

  final String label;
  final String value;
  final CrossAxisAlignment crossAxisAlignment;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          label,
          style: text.small.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.foreground,
          ),
          textAlign: crossAxisAlignment == CrossAxisAlignment.end
              ? TextAlign.end
              : TextAlign.start,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: text.muted.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w400,
            color: colors.foreground.withValues(alpha: 0.72),
            fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
          ),
          textAlign: crossAxisAlignment == CrossAxisAlignment.end
              ? TextAlign.end
              : TextAlign.start,
        ),
      ],
    );
  }
}
