import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/format.dart';
import '../core/orders_refresh.dart';
import '../widgets/dialogs.dart';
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
    } catch (_) {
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
            _DetailTopBar(
              orderNo: widget.orderNo,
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
                      children: [
                        Expanded(
                          child: Text(
                            order.vendor.isEmpty
                                ? 'Unknown vendor'
                                : order.vendor,
                            style: text.h4,
                          ),
                        ),
                        KiteBadge(
                          '${order.lineCount} '
                          '${order.lineCount == 1 ? 'line' : 'lines'}',
                          tone: KiteTone.info,
                        ),
                      ],
                    ),
                    const SizedBox(height: KiteSpace.lg),
                    Wrap(
                      spacing: KiteSpace.xxl,
                      runSpacing: KiteSpace.lg,
                      children: [
                        _Meta(label: 'Order number', value: order.orderNo),
                        _Meta(
                          label: 'Posting date',
                          value: formatDate(order.postingDate),
                        ),
                        _Meta(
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

class _DetailTopBar extends StatelessWidget {
  const _DetailTopBar({required this.orderNo, required this.onBack});

  final String orderNo;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: KiteSpace.sm),
      decoration: BoxDecoration(
        color: colors.card,
        border: BorderDirectional(bottom: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back),
            color: colors.mutedForeground,
            onPressed: onBack,
          ),
          const SizedBox(width: KiteSpace.xs),
          Expanded(
            child: Text(
              'Order $orderNo',
              style: text.large,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const KiteBadge('Pending', tone: KiteTone.warning),
          const SizedBox(width: KiteSpace.lg),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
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

/// The approval workflow of one order, shown inside the header card.
///
/// The number of steps is decided by NAV, so the list is rendered from the
/// response without any fixed limit.
class _ApprovalWorkflow extends StatelessWidget {
  const _ApprovalWorkflow({required this.history});

  final Future<ApprovalHistory> history;

  static KiteTone _toneFor(String status) {
    return switch (status.toLowerCase()) {
      'approved' => KiteTone.success,
      'open' || 'pending' => KiteTone.warning,
      'rejected' => KiteTone.danger,
      _ => KiteTone.neutral,
    };
  }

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
                      SizedBox(
                        width: 22,
                        child: Text(
                          '${step.sequenceNo}',
                          style: text.muted.copyWith(
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          step.approverId.isEmpty ? '—' : step.approverId,
                          style: text.small,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: KiteSpace.sm),
                      KiteBadge(
                        step.status.isEmpty ? 'Unknown' : step.status,
                        tone: _toneFor(step.status),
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
    required this.showDivider,
  });

  final AuthController auth;
  final String orderNo;

  /// 1-based position of this item in the order, as NAV expects it.
  final int lineIndex;
  final OrderLine item;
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
    final item = widget.item;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: KiteSpace.lg),
      decoration: widget.showDivider
          ? BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: colors.mutedForeground.withValues(alpha: 0.55),
                  width: 2,
                ),
              ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: _Meta(
                  label: 'Item',
                  value: item.description.isEmpty
                      ? 'No description'
                      : item.description,
                ),
              ),
              if (item.locationCode.isNotEmpty) ...[
                const SizedBox(width: KiteSpace.lg),
                Expanded(
                  child: _Meta(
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
                child: _Meta(
                  label: 'Qty',
                  value: _quantityLabel,
                ),
              ),
              const SizedBox(width: KiteSpace.lg),
              Expanded(
                child: _Meta(
                  label: 'In stock',
                  value: formatQuantity(item.currentInventory),
                ),
              ),
              const SizedBox(width: KiteSpace.lg),
              Expanded(
                flex: 2,
                child: _Meta(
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
                child: _Meta(
                  label: 'Current unit price',
                  value: formatAmount(item.currentUnitCost),
                  tabular: true,
                ),
              ),
              const SizedBox(width: KiteSpace.lg),
              Expanded(
                child: _Meta(
                  label: 'Previous unit price',
                  value: formatAmount(item.previousUnitCost),
                  crossAxisAlignment: CrossAxisAlignment.end,
                  tabular: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: KiteSpace.md),
          Container(
            padding: const EdgeInsets.only(top: KiteSpace.md),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Last Purchase Information',
                  style: KiteText.of(context).small.copyWith(
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                  ),
                ),
                const SizedBox(height: KiteSpace.sm),
                FutureBuilder<ItemPurchaseHistory>(
                  future: _purchaseHistory,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting &&
                        !snapshot.hasData) {
                      return _loadingRow(context);
                    }
                    if (snapshot.hasError) {
                      return _errorRow(context);
                    }
                    final purchase = snapshot.data?.previousPurchase;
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
        ],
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
              child: _Meta(
                label: 'Vendor',
                value: purchase.vendor.isEmpty ? '—' : purchase.vendor,
              ),
            ),
            const SizedBox(width: KiteSpace.lg),
            Expanded(
              flex: 2,
              child: _Meta(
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
              child: _Meta(
                label: 'Quantity',
                value: formatQuantity(purchase.quantity),
              ),
            ),
            const SizedBox(width: KiteSpace.lg),
            Expanded(
              flex: 2,
              child: _Meta(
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
      child: const Text('Reject'),
    );
    final approve = KiteButton(
      enabled: !busy,
      leading: const Icon(Icons.check, size: 16),
      onPressed: onApprove,
      child: const Text('Approve'),
    );

    return Container(
      padding: const EdgeInsets.all(KiteSpace.lg),
      decoration: BoxDecoration(
        color: colors.card,
        border: Border.all(color: colors.border),
        borderRadius: KiteRadius.allLg,
      ),
      child: mobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Decision', style: text.small.copyWith(
                  fontWeight: FontWeight.w600,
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
                          fontWeight: FontWeight.w600,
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
