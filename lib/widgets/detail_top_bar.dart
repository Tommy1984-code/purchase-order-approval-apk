import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import 'soft_icon_button.dart';

/// The top bar shared by the pending and released order detail screens:
/// a back button, the order number, and a status badge.
class DetailTopBar extends StatelessWidget {
  const DetailTopBar({
    super.key,
    required this.orderNo,
    required this.badgeLabel,
    required this.badgeTone,
    required this.onBack,
  });

  final String orderNo;
  final String badgeLabel;
  final KiteTone badgeTone;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: KiteSpace.md),
      decoration: BoxDecoration(
        color: colors.card,
        border: BorderDirectional(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          SoftIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back',
            onPressed: onBack,
          ),
          const SizedBox(width: KiteSpace.sm),
          Expanded(
            child: Text(
              'Order $orderNo',
              style: text.large.copyWith(fontWeight: FontWeight.w700),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          KiteBadge(badgeLabel, tone: badgeTone),
          const SizedBox(width: KiteSpace.sm),
        ],
      ),
    );
  }
}
