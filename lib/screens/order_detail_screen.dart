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
    final text = KiteText.of(context);
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Text(
          label,
          style: text.muted.copyWith(fontSize: 12),
          textAlign: crossAxisAlignment == CrossAxisAlignment.end
              ? TextAlign.end
              : TextAlign.start,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: text.small.copyWith(
            fontWeight: FontWeight.w600,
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

class _ItemBlock extends StatelessWidget {
  const _ItemBlock({required this.item, required this.showDivider});

  final OrderLine item;
  final bool showDivider;

  String get _quantityLabel {
    final value = formatQuantity(item.quantity);
    return item.unitOfMeasure.isEmpty
        ? value
        : '$value ${item.unitOfMeasure}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: KiteSpace.lg),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Item',
            style: text.muted.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  item.description.isEmpty ? 'No description' : item.description,
                  style: text.small.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              if (item.locationCode.isNotEmpty) ...[
                const SizedBox(width: KiteSpace.md),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    'Location: ${item.locationCode}',
                    style: text.muted.copyWith(fontSize: 12),
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
        ],
      ),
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
