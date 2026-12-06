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
                            order.orderNo,
                            style: text.small.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        KiteBadge(
                          '${order.lineCount} '
                          '${order.lineCount == 1 ? 'line' : 'lines'}',
                          tone: KiteTone.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.vendor.isEmpty ? '—' : order.vendor,
                      style: text.muted.copyWith(fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.event_outlined,
                          size: 13,
                          color: colors.mutedForeground,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          formatDate(order.postingDate),
                          style: text.muted.copyWith(fontSize: 12),
                        ),
                        const Spacer(),
                        Text(
                          formatAmount(order.totalAmount),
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
