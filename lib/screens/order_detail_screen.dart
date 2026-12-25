import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/app_log.dart';
import '../core/auth/auth_controller.dart';
import '../core/format.dart';
import '../core/orders_refresh.dart';
import '../core/theme/abg_palette.dart';
import '../widgets/approval_status.dart';
import '../widgets/detail_top_bar.dart';
import '../widgets/dialogs.dart';
import '../widgets/meta.dart';
import '../widgets/states.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.auth,
    required this.orderNo,
    required this.refresh,
  });

  final AuthController auth;
  final String orderNo;
  final OrdersRefresh refresh;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  late Future<PurchaseOrder> _order;
  late Future<ApprovalHistory> _history;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _order = widget.auth.api.order(widget.orderNo);
    _history = widget.auth.api.orderHistory(widget.orderNo);
  }

  void _reload() {
    setState(() {
      _order = widget.auth.api.order(widget.orderNo);
      _history = widget.auth.api.orderHistory(widget.orderNo);
    });
  }

  Future<void> _approve() async {
    final confirmed = await confirmAction(
      context,
      title: 'Approve order',
      message:
          'Approve Purchase Order ${widget.orderNo}? This sends the approval '
          'to the service.',
      confirmLabel: 'Approve',
    );
    if (!confirmed || !mounted) return;
    await _run(() => widget.auth.api.approve(widget.orderNo));
  }

  Future<void> _reject() async {
    final confirmed = await confirmAction(
      context,
      title: 'Reject order',
      message:
          'Reject Purchase Order ${widget.orderNo}? This cannot be undone.',
      confirmLabel: 'Reject',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await _run(() => widget.auth.api.reject(widget.orderNo));
  }

  Future<void> _run(Future<ApprovalResult> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await action();
      if (!mounted) return;
      KiteToast.show(
        context,
        title: result.message.isEmpty ? 'Done' : result.message,
        tone: KiteTone.success,
      );
      // Refresh the dashboard and the orders list together so the handled
      // order disappears from both straight away.
      widget.refresh.notifyChanged();
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      KiteToast.show(
        context,
        title: 'Action failed',
        description: error.message,
        tone: KiteTone.danger,
      );
    } catch (error, stackTrace) {
      AppLog.error('Approval action failed unexpectedly', error, stackTrace);
      if (!mounted) return;
      setState(() => _busy = false);
      KiteToast.show(
        context,
        title: 'Action failed',
        description: 'Please try again.',
        tone: KiteTone.danger,
      );
    }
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
              badgeLabel: 'Pending',
              badgeTone: KiteTone.warning,
              onBack: () => Navigator.of(context).pop(false),
            ),
            Expanded(
              child: FutureBuilder<PurchaseOrder>(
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

  Widget _body(BuildContext context, PurchaseOrder order) {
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
                            color: KiteColors.of(context).warningSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.receipt_long_rounded,
                            size: 22,
                            color: KiteColors.of(context).warning,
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
                            '${order.lineCount} '
                            '${order.lineCount == 1 ? 'line' : 'lines'}',
                            tone: KiteTone.info,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: KiteSpace.lg),
                    Wrap(
                      spacing: KiteSpace.xxl,
                      runSpacing: KiteSpace.lg,
                      children: [
                        Meta(label: 'Order number', value: order.orderNo),
                        Meta(
                          label: 'Posting date',
                          value: formatDate(order.postingDate),
                        ),
                        Meta(
                          label: 'Total amount',
                          value: formatAmount(order.totalAmount),
                        ),
                      ],
                    ),
                    _ApprovalWorkflow(history: _history),
                  ],
                ),
              ),
              const SizedBox(height: KiteSpace.xl),
              KiteCard(
                title: 'Items (${order.items.length})',
                child: Column(
                  children: [
                    if (order.items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: KiteSpace.lg),
                        child: Text(
                          'No item lines were returned for this order.',
                          style: text.muted,
                        ),
                      )
                    else
                      for (var i = 0; i < order.items.length; i++)
                        _ItemBlock(
                          key: ValueKey(
                            '${order.orderNo}-${i + 1}-${order.items[i].itemNo}',
                          ),
                          auth: widget.auth,
                          orderNo: order.orderNo,
                          lineIndex: i + 1,
                          item: order.items[i],
                          totalItems: order.items.length,
                          showDivider: i < order.items.length - 1,
                        ),
                  ],
                ),
              ),
              const SizedBox(height: KiteSpace.xl),
              _ActionBar(
                busy: _busy,
                mobile: mobile,
                onApprove: _approve,
                onReject: _reject,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The approval workflow of one order, shown inside the header card.
///
/// The number of steps is decided by NAV, so the list is rendered from the
/// response without any fixed limit.
class _ApprovalWorkflow extends StatelessWidget {
  const _ApprovalWorkflow({required this.history});

  final Future<ApprovalHistory> history;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return FutureBuilder<ApprovalHistory>(
      future: history,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Padding(
            padding: const EdgeInsets.only(top: KiteSpace.lg),
            child: Row(
              children: [
                SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.mutedForeground,
                  ),
                ),
                const SizedBox(width: KiteSpace.sm),
                Text(
                  'Loading approval workflow…',
                  style: text.muted.copyWith(fontSize: 12),
                ),
              ],
            ),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.only(top: KiteSpace.lg),
            child: Text(
              'Approval workflow unavailable',
              style: text.muted.copyWith(fontSize: 12),
            ),
          );
        }
        final data = snapshot.data;
        if (data == null || data.steps.isEmpty) {
          return const SizedBox.shrink();
        }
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
                child: Row(
                  children: [
                    Text(
                      'Approval workflow',
                      style: text.small.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: KiteSpace.md),
                    Expanded(
                      child: Text(
                        data.senderName.isEmpty
                            ? ''
                            : 'Requested by: ${data.senderName}',
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.muted.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: KiteSpace.md),
              for (final step in data.steps)
                Padding(
                  padding: const EdgeInsets.only(bottom: KiteSpace.sm),
                  child: Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.muted,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${step.sequenceNo}',
                          style: text.muted.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(width: KiteSpace.sm),
                      Expanded(
                        child: Text(
                          step.approverId.isEmpty ? '—' : step.approverId,
                          style: text.small.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: KiteSpace.sm),
                      KiteBadge(
                        step.status.isEmpty ? 'Unknown' : step.status,
                        tone: approvalStatusTone(step.status),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ItemBlock extends StatefulWidget {
  const _ItemBlock({
    super.key,
    required this.auth,
    required this.orderNo,
    required this.lineIndex,
    required this.item,
    required this.totalItems,
    required this.showDivider,
  });

  final AuthController auth;
  final String orderNo;

  /// 1-based position of this item in the order, as NAV expects it.
  final int lineIndex;
  final OrderLine item;
  final int totalItems;
  final bool showDivider;

  @override
  State<_ItemBlock> createState() => _ItemBlockState();
}

class _ItemBlockState extends State<_ItemBlock> {
  late Future<ItemPurchaseHistory> _purchaseHistory;

  @override
  void initState() {
    super.initState();
    _purchaseHistory = _loadHistory();
  }

  Future<ItemPurchaseHistory> _loadHistory() {
    return widget.auth.api.lastPurchaseHistory(
      widget.orderNo,
      widget.lineIndex,
    );
  }

  void _retryHistory() {
    setState(() {
      _purchaseHistory = _loadHistory();
    });
  }

  String get _quantityLabel {
    final value = formatQuantity(widget.item.quantity);
    return widget.item.unitOfMeasure.isEmpty
        ? value
        : '$value ${widget.item.unitOfMeasure}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final palette = AbgColors.of(context);
    final text = KiteText.of(context);
    final item = widget.item;
    return Container(
      padding: EdgeInsets.only(
        top: KiteSpace.sm,
        bottom: widget.showDivider ? KiteSpace.md : KiteSpace.sm,
      ),
      decoration: widget.showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: colors.border,
                  width: 2,
                ),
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
                  'Item ${widget.lineIndex} of ${widget.totalItems}',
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
                    value: item.description.isEmpty
                        ? 'No description'
                        : item.description,
                  ),
                ),
                if (item.locationCode.isNotEmpty) ...[
                  const SizedBox(width: KiteSpace.lg),
                  Expanded(
                    child: Meta(
                      label: 'Location',
                      value: item.locationCode,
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
                    value: _quantityLabel,
                  ),
                ),
                const SizedBox(width: KiteSpace.lg),
                Expanded(
                  child: Meta(
                    label: 'In stock',
                    value: formatQuantity(item.currentInventory),
                  ),
                ),
                const SizedBox(width: KiteSpace.lg),
                Expanded(
                  flex: 2,
                  child: Meta(
                    label: 'Amount incl. VAT',
                    value: formatAmount(item.amountIncludingVat),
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
                    label: 'Current unit price',
                    value: formatAmount(item.currentUnitCost),
                    tabular: true,
                  ),
                ),
                const SizedBox(width: KiteSpace.lg),
                Expanded(
                  child: Meta(
                    label: 'Previous unit price',
                    value: formatAmount(item.previousUnitCost),
                    crossAxisAlignment: CrossAxisAlignment.end,
                    tabular: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: KiteSpace.md),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(17, 12, 14, 12),
                    color: palette.amberSoft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.history_rounded,
                              size: 16,
                              color: palette.amber,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Last Purchase Information',
                              style: KiteText.of(context).small.copyWith(
                                fontWeight: FontWeight.w600,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: KiteSpace.sm),
                        FutureBuilder<ItemPurchaseHistory>(
                          future: _purchaseHistory,
                          builder: (context, snapshot) {
                            if (snapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !snapshot.hasData) {
                              return _loadingRow(context);
                            }
                            if (snapshot.hasError) {
                              return _errorRow(context);
                            }
                            final purchase =
                                snapshot.data?.previousPurchase;
                            if (purchase == null) {
                              return Text(
                                'No previous purchase history.',
                                style: KiteText.of(
                                  context,
                                ).muted.copyWith(fontSize: 12),
                              );
                            }
                            return _purchaseInfo(context, purchase);
                          },
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 3, color: palette.amber),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingRow(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Row(
      children: [
        SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: colors.mutedForeground,
          ),
        ),
        const SizedBox(width: KiteSpace.sm),
        Text(
          'Loading purchase history…',
          style: text.muted.copyWith(fontSize: 12),
        ),
      ],
    );
  }

  Widget _errorRow(BuildContext context) {
    final text = KiteText.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            'Could not load purchase history.',
            style: text.muted.copyWith(fontSize: 12),
          ),
        ),
        TextButton(
          onPressed: _retryHistory,
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(0, 28),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.compact,
          ),
          child: const Text('Try again'),
        ),
      ],
    );
  }

  /// The last purchase in a 2x2 grid: Vendor | Posting date,
  /// Quantity | Total price.
  Widget _purchaseInfo(BuildContext context, PreviousPurchase purchase) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Meta(
                label: 'Vendor',
                value: purchase.vendor.isEmpty ? '—' : purchase.vendor,
              ),
            ),
            const SizedBox(width: KiteSpace.lg),
            Expanded(
              flex: 2,
              child: Meta(
                label: 'Posting date',
                value: formatDate(purchase.postingDate),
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
              flex: 3,
              child: Meta(
                label: 'Quantity',
                value: formatQuantity(purchase.quantity),
              ),
            ),
            const SizedBox(width: KiteSpace.lg),
            Expanded(
              flex: 2,
              child: Meta(
                label: 'Total price',
                value: formatAmount(purchase.totalPrice),
                crossAxisAlignment: CrossAxisAlignment.end,
                tabular: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.busy,
    required this.mobile,
    required this.onApprove,
    required this.onReject,
  });

  final bool busy;
  final bool mobile;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);

    final reject = KiteButton.outline(
      enabled: !busy,
      onPressed: onReject,
      foregroundColor: colors.destructive,
      child: const Text('Reject'),
    );
    final approve = KiteButton(
      enabled: !busy,
      leading: const Icon(Icons.check_rounded, size: 17),
      onPressed: onApprove,
      backgroundColor: colors.success,
      hoverBackgroundColor: const Color(0xFF059669),
      pressedBackgroundColor: const Color(0xFF065F46),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF047857), Color(0xFF10B981)],
      ),
      shadows: [
        BoxShadow(
          color: colors.success.withValues(alpha: 0.32),
          blurRadius: 18,
          offset: const Offset(0, 8),
          spreadRadius: -4,
        ),
      ],
      child: const Text('Approve'),
    );

    return Container(
      padding: const EdgeInsets.all(KiteSpace.lg),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.border),
        borderRadius: KiteRadius.allLg,
        boxShadow: [
          BoxShadow(
            color: colors.shadow,
            blurRadius: 24,
            offset: const Offset(0, 10),
            spreadRadius: -12,
          ),
        ],
      ),
      child: mobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Decision', style: text.small.copyWith(
                  fontWeight: FontWeight.w700,
                )),
                const SizedBox(height: 2),
                Text(
                  'Approve or reject this Purchase Order.',
                  style: text.muted.copyWith(fontSize: 12),
                ),
                const SizedBox(height: KiteSpace.md),
                Row(
                  children: [
                    Expanded(child: reject),
                    const SizedBox(width: KiteSpace.md),
                    Expanded(child: approve),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Decision',
                        style: text.small.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Approve or reject this Purchase Order.',
                        style: text.muted.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                reject,
                const SizedBox(width: KiteSpace.md),
                approve,
              ],
            ),
    );
  }
}
