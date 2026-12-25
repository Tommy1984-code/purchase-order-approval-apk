import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/format.dart';
import '../core/orders_refresh.dart';
import '../core/orders_store.dart';
import '../widgets/order_card.dart';
import '../widgets/soft_icon_button.dart';
import '../widgets/states.dart';
import '../widgets/welcome_banner.dart';
import 'order_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.auth,
    required this.store,
    required this.refresh,
    required this.onOpenPendingOrders,
    required this.onOpenReleasedOrders,
  });

  final AuthController auth;
  final OrdersStore store;
  final OrdersRefresh refresh;
  final VoidCallback onOpenPendingOrders;
  final VoidCallback onOpenReleasedOrders;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// Reloads the dashboard data (pending orders and released count) only.
  Future<void> _refresh() async {
    await Future.wait([
      widget.store.loadPendingOrders(force: true),
      widget.store.loadReleasedCount(force: true),
    ]);
  }

  void _open(String orderNo) {
    Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(
          auth: widget.auth,
          orderNo: orderNo,
          refresh: widget.refresh,
        ),
      ),
    );
  }

  String _errorText(Object? error) =>
      error is ApiException ? error.message : 'Unable to load pending orders.';

  @override
  Widget build(BuildContext context) {
    final text = KiteText.of(context);
    final mobile = KiteBreak.isMobile(context);
    final horizontal = mobile ? KiteSpace.lg : KiteSpace.xl;

    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final orders = store.pendingOrders;
        final waiting = store.pendingLoading && orders == null;
        final error = store.pendingError;

        return Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                horizontal,
                horizontal,
                horizontal,
                KiteSpace.lg,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Overview',
                      style: text.h3.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  SoftIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh',
                    onPressed: _refresh,
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: Builder(
                  builder: (context) {
                    if (waiting) {
                      return _scrollable(
                        const LoadingView(label: 'Loading pending orders…'),
                      );
                    }
                    if (error != null) {
                      return _scrollable(
                        ErrorView(
                          message: _errorText(error),
                          onRetry: _refresh,
                        ),
                      );
                    }
                    return _scrollable(
                      _content(
                        context,
                        orders ?? const <PurchaseOrder>[],
                        horizontal,
                        mobile,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Makes every dashboard state scrollable, which is what lets the
  /// pull-to-refresh gesture work on the loading, empty and error views too.
  Widget _scrollable(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: child,
          ),
        );
      },
    );
  }

  /// Greets the user with a summary of both pending and released orders.
  Widget _welcomeBanner(int pending) {
    final store = widget.store;
    final released = store.releasedCount;
    final pendingMessage = pending > 0
        ? '$pending pending ${pending == 1 ? 'order needs' : 'orders need'} your review'
        : 'Nothing is pending your review';
    final releasedMessage = released != null
        ? released > 0
              ? '$released released ${released == 1 ? 'order is' : 'orders are'} waiting for invoice'
              : 'No released orders waiting for invoice'
        : store.releasedCountError != null
        ? 'Released orders unavailable'
        : 'Checking released orders…';
    return WelcomeBanner(
      name: widget.auth.user?.displayName ?? '',
      pendingMessage: pendingMessage,
      releasedMessage: releasedMessage,
      hasNotification: pending > 0 || (released ?? 0) > 0,
    );
  }

  Widget _releasedCountTile() {
    return Builder(
      builder: (context) {
        final store = widget.store;
        final count = store.releasedCount;
        final value = count != null
            ? '$count'
            : store.releasedCountError != null
            ? '—'
            : '…';
        return KiteStat(
          label: 'Released orders',
          value: value,
          delta: count != null && count > 0 ? 'Waiting for invoice' : null,
          deltaTone: count != null && count > 0
              ? KiteTone.success
              : KiteTone.neutral,
          icon: Icons.verified_rounded,
          tone: KiteTone.success,
          onTap: widget.onOpenReleasedOrders,
        );
      },
    );
  }

  Widget _content(
    BuildContext context,
    List<PurchaseOrder> orders,
    double horizontal,
    bool mobile,
  ) {
    final text = KiteText.of(context);
    final hasPending = orders.isNotEmpty;

    final total = orders.fold<double>(
      0,
      (sum, order) => sum + order.totalAmount,
    );
    final lines = orders.fold<int>(0, (sum, order) => sum + order.lineCount);
    final largest = hasPending
        ? orders.reduce((a, b) => a.totalAmount >= b.totalAmount ? a : b)
        : null;
    final largestLabel = largest == null
        ? ''
        : largest.vendor.isEmpty
        ? largest.orderNo
        : largest.vendor;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        horizontal,
        0,
        horizontal,
        mobile ? KiteSpace.lg : KiteSpace.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _welcomeBanner(orders.length),
              const SizedBox(height: KiteSpace.lg),
              KiteStatGrid(
                children: [
                  KiteStat(
                    label: 'Pending orders',
                    value: '${orders.length}',
                    delta: hasPending ? 'Awaiting your decision' : null,
                    deltaTone: hasPending
                        ? KiteTone.warning
                        : KiteTone.neutral,
                    icon: Icons.receipt_long_rounded,
                    tone: KiteTone.warning,
                    onTap: widget.onOpenPendingOrders,
                  ),
                  _releasedCountTile(),
                  if (hasPending) ...[
                    KiteStat(
                      label: 'Pending value',
                      value: formatCompactAmount(total),
                      delta: '$lines order lines',
                      icon: Icons.payments_rounded,
                      tone: KiteTone.info,
                    ),
                    KiteStat(
                      label: 'Largest order',
                      value: formatCompactAmount(largest?.totalAmount ?? 0),
                      delta: largestLabel,
                      icon: Icons.shopping_bag_rounded,
                      tone: KiteTone.info,
                    ),
                  ],
                ],
              ),
              if (hasPending) ...[
                const SizedBox(height: KiteSpace.xl),
                KiteCard(
                  title: 'Latest pending orders',
                  trailing: Text(
                    '${orders.length} total',
                    style: text.muted.copyWith(fontSize: 12),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < orders.length && i < 6; i++) ...[
                        if (i > 0) const SizedBox(height: KiteSpace.sm),
                        OrderCard(
                          order: orders[i],
                          onTap: () => _open(orders[i].orderNo),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
