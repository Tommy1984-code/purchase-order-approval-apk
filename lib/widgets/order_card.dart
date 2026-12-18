import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/models.dart';
import '../core/format.dart';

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
  });

  final String orderNo;
  final String vendor;
  final Widget badge;
  final String metaText;
  final IconData metaIcon;
  final double amount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Material(
      color: colors.card,
      borderRadius: KiteRadius.allLg,
      child: InkWell(
        borderRadius: KiteRadius.allLg,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(KiteSpace.lg),
          decoration: BoxDecoration(
            border: Border.all(color: colors.border),
            borderRadius: KiteRadius.allLg,
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.muted,
                  borderRadius: KiteRadius.allMd,
                ),
                child: Icon(
                  Icons.receipt_long_outlined,
                  size: 18,
                  color: colors.mutedForeground,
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
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        badge,
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      vendor.isEmpty ? '—' : vendor,
                      style: text.muted.copyWith(fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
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
                            fontWeight: FontWeight.w600,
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
              const SizedBox(width: KiteSpace.sm),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: colors.mutedForeground,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
