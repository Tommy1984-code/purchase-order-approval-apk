import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/models.dart';
import '../core/format.dart';
import '../core/theme/abg_palette.dart';

/// A single pending order in a list.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.order, required this.onTap});

  final PurchaseOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _OrderCardLayout(
      orderNo: order.orderNo,
      vendor: order.vendor,
      badge: KiteBadge(
        '${order.lineCount} '
        '${order.lineCount == 1 ? 'line' : 'lines'}',
        tone: KiteTone.info,
      ),
      metaText: formatDate(order.postingDate),
      amount: order.totalAmount,
      iconTone: KiteTone.warning,
      onTap: onTap,
    );
  }
}

/// A single released order in a list. Mirrors [OrderCard] with a green
/// Released badge and the approval time in place of the posting date.
class ReleasedOrderCard extends StatelessWidget {
  const ReleasedOrderCard({
    super.key,
    required this.order,
    required this.onTap,
  });

  final ReleasedOrderSummary order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _OrderCardLayout(
      orderNo: order.orderNo,
      vendor: order.vendor,
      badge: const KiteBadge('Released', tone: KiteTone.success),
      metaText: formatDateTime(order.approvedOn),
      metaIcon: Icons.event_available_outlined,
      amount: order.totalAmount,
      iconTone: KiteTone.success,
      onTap: onTap,
    );
  }
}

/// Shared card skeleton so pending and released orders look identical.
class _OrderCardLayout extends StatelessWidget {
  const _OrderCardLayout({
    required this.orderNo,
    required this.vendor,
    required this.badge,
    required this.metaText,
    required this.amount,
    required this.onTap,
    this.metaIcon = Icons.event_outlined,
    this.iconTone = KiteTone.info,
  });

  final String orderNo;
  final String vendor;
  final Widget badge;
  final String metaText;
  final IconData metaIcon;
  final double amount;
  final KiteTone iconTone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    final palette = AbgColors.of(context);
    final (tileBg, tileFg) = switch (iconTone) {
      KiteTone.success => (colors.successSoft, colors.success),
      KiteTone.warning => (colors.warningSoft, colors.warning),
      KiteTone.danger => (colors.dangerSoft, colors.destructive),
      KiteTone.neutral => (colors.muted, colors.mutedForeground),
      KiteTone.info => (colors.infoSoft, colors.primary),
    };
    final radius = BorderRadius.circular(16);
    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: radius,
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 18,
            offset: const Offset(0, 6),
            spreadRadius: -10,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tileBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: 20,
                    color: tileFg,
                  ),
                ),
                const SizedBox(width: KiteSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              orderNo,
                              style: text.small.copyWith(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: KiteSpace.sm),
                          badge,
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        vendor.isEmpty ? '—' : vendor,
                        style: text.muted.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: colors.foreground.withValues(alpha: 0.78),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            metaIcon,
                            size: 13,
                            color: colors.mutedForeground,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              metaText,
                              style: text.muted.copyWith(fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: KiteSpace.sm),
                          Text(
                            formatAmount(amount),
                            style: text.small.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: colors.primary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: KiteSpace.xs),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
