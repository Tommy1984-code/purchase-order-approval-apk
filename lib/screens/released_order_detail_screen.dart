import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/format.dart';
import '../widgets/approval_status.dart';
import '../widgets/detail_top_bar.dart';
import '../widgets/meta.dart';
import '../widgets/states.dart';

/// Read-only detail of one released Purchase Order: its header, the latest
/// approval round, and every item line with its quantities and amounts.
class ReleasedOrderDetailScreen extends StatefulWidget {
  const ReleasedOrderDetailScreen({
    super.key,
    required this.auth,
    required this.orderNo,
  });

  final AuthController auth;
  final String orderNo;

  @override
  State<ReleasedOrderDetailScreen> createState() =>
      _ReleasedOrderDetailScreenState();
}

class _ReleasedOrderDetailScreenState extends State<ReleasedOrderDetailScreen> {
  late Future<ReleasedOrder> _order;

  @override
  void initState() {
    super.initState();
    _order = widget.auth.api.releasedOrder(widget.orderNo);
  }

  void _reload() {
    setState(() {
      _order = widget.auth.api.releasedOrder(widget.orderNo);
    });
  }

  String _errorText(Object? error) => error is ApiException
      ? error.message
      : 'Unable to load this order.';

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            DetailTopBar(
              orderNo: widget.orderNo,
              badgeLabel: 'Released',
              badgeTone: KiteTone.success,
              onBack: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: FutureBuilder<ReleasedOrder>(
                future: _order,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const LoadingView(label: 'Loading order…');
                  }
                  if (snapshot.hasError) {
                    return ErrorView(
                      message: _errorText(snapshot.error),
                      onRetry: _reload,
                    );
                  }
                  return _body(context, snapshot.data!);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ReleasedOrder order) {
    final text = KiteText.of(context);
    final mobile = KiteBreak.isMobile(context);

    return SingleChildScrollView(
      padding: EdgeInsets.all(mobile ? KiteSpace.lg : KiteSpace.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KiteCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: KiteColors.of(context).successSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.verified_rounded,
                            size: 23,
                            color: KiteColors.of(context).success,
                          ),
                        ),
                        const SizedBox(width: KiteSpace.md),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              order.vendor.isEmpty
                                  ? 'Unknown vendor'
                                  : order.vendor,
                              style: text.h4.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: KiteSpace.sm),
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: KiteBadge(
                            '${order.linesTotal} '
                            '${order.linesTotal == 1 ? 'line' : 'lines'}',
                            tone: KiteTone.info,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: KiteSpace.lg),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Meta(
                            label: 'Order number',
                            value: order.orderNo,
                          ),
                        ),
                        const SizedBox(width: KiteSpace.lg),
                        Expanded(
                          child: Meta(
                            label: 'Posting date',
                            value: formatDate(order.postingDate),
                            crossAxisAlignment: CrossAxisAlignment.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: KiteSpace.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Meta(
                            label: 'Total amount',
                            value: formatAmount(order.totalAmount),
                            tabular: true,
                          ),
                        ),
                        const SizedBox(width: KiteSpace.lg),
                        Expanded(
                          child: Meta(
                            label: 'Approved on',
                            value: formatDateTime(order.approvedOn),
                            crossAxisAlignment: CrossAxisAlignment.end,
                            tabular: true,
                          ),
                        ),
                      ],
                    ),
                    _ApprovedBy(approvals: order.approvals),
                  ],
                ),
              ),
              const SizedBox(height: KiteSpace.xl),
              KiteCard(
                title: 'Items (${order.lines.length})',
                child: Column(
                  children: [
                    if (order.lines.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: KiteSpace.lg),
                        child: Text(
                          'No item lines were returned for this order.',
                          style: text.muted,
                        ),
                      )
                    else
                      for (var i = 0; i < order.lines.length; i++)
                        _ReleasedItemBlock(
                          key: ValueKey(
                            '${order.orderNo}-${order.lines[i].lineNo}',
                          ),
                          line: order.lines[i],
                          position: i + 1,
                          totalItems: order.lines.length,
                          showDivider: i < order.lines.length - 1,
                        ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Every approver of the latest approval round, with the time each one
/// approved. Unlike the pending order, the requester is not shown.
class _ApprovedBy extends StatelessWidget {
  const _ApprovedBy({required this.approvals});

  final List<ReleasedApproval> approvals;

  @override
  Widget build(BuildContext context) {
    if (approvals.isEmpty) return const SizedBox.shrink();

    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: KiteSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(top: KiteSpace.lg),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: Text(
              'Approved by',
              style: text.small.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: KiteSpace.md),
          for (final approval in approvals)
            Padding(
              padding: const EdgeInsets.only(bottom: KiteSpace.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.successSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${approval.sequence}',
                      style: text.small.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: colors.success,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: KiteSpace.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          approval.approver.isEmpty
                              ? '—'
                              : approval.approver,
                          style: text.small.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          formatDateTime(approval.approvedOn),
                          style: text.muted.copyWith(
                            fontSize: 11,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: KiteSpace.sm),
                  KiteBadge(
                    approval.status.isEmpty ? 'Unknown' : approval.status,
                    tone: approvalStatusTone(approval.status),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReleasedItemBlock extends StatelessWidget {
  const _ReleasedItemBlock({
    super.key,
    required this.line,
    required this.position,
    required this.totalItems,
    required this.showDivider,
  });

  final ReleasedOrderLine line;

  /// 1-based position of this line in the order.
  final int position;
  final int totalItems;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Container(
      padding: EdgeInsets.only(
        top: KiteSpace.sm,
        bottom: showDivider ? KiteSpace.md : KiteSpace.sm,
      ),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(color: colors.border, width: 2),
              ),
            )
          : null,
      child: Container(
        padding: const EdgeInsets.all(KiteSpace.lg),
        decoration: BoxDecoration(
          color: colors.muted.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Item $position of $totalItems',
                  style: text.small.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: KiteSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Meta(
                    label: 'Item',
                    value: line.description.isEmpty
                        ? 'No description'
                        : line.description,
                  ),
                ),
                if (line.locationCode.isNotEmpty) ...[
                  const SizedBox(width: KiteSpace.lg),
                  Expanded(
                    child: Meta(
                      label: 'Location',
                      value: line.locationCode,
                      crossAxisAlignment: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: KiteSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Meta(
                    label: 'Qty',
                    value: formatQuantity(line.quantity),
                    tabular: true,
                  ),
                ),
                const SizedBox(width: KiteSpace.lg),
                Expanded(
                  child: Meta(
                    label: 'Qty received',
                    value: formatQuantity(line.quantityReceived),
                    tabular: true,
                  ),
                ),
                const SizedBox(width: KiteSpace.lg),
                Expanded(
                  child: Meta(
                    label: 'Qty invoiced',
                    value: formatQuantity(line.quantityInvoiced),
                    crossAxisAlignment: CrossAxisAlignment.end,
                    tabular: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: KiteSpace.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Meta(
                    label: 'Unit cost',
                    value: formatAmount(line.unitCost),
                    tabular: true,
                  ),
                ),
                const SizedBox(width: KiteSpace.lg),
                Expanded(
                  child: Meta(
                    label: 'Amount incl. VAT',
                    value: formatAmount(line.amountIncludingVat),
                    crossAxisAlignment: CrossAxisAlignment.end,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
