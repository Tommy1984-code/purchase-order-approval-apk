import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/orders_refresh.dart';
import '../widgets/order_card.dart';
import '../widgets/soft_icon_button.dart';
import '../widgets/states.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    super.key,
    required this.auth,
    required this.refresh,
  });

  final AuthController auth;
  final OrdersRefresh refresh;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<List<PurchaseOrder>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = widget.auth.api.pendingOrders();
    widget.refresh.addListener(_onSharedRefresh);
  }

  @override
  void dispose() {
    widget.refresh.removeListener(_onSharedRefresh);
    super.dispose();
  }

  void _onSharedRefresh() {
    if (!mounted || widget.refresh.isSource(this)) return;
    setState(() {
      _orders = widget.auth.api.pendingOrders();
    });
  }

  /// Reloads the orders list and asks the dashboard to reload as well, so one
  /// refresh action updates both tabs with a single request each.
  Future<void> _refresh() async {
    final future = widget.auth.api.pendingOrders();
    setState(() {
      _orders = future;
    });
    widget.refresh.notifyChanged(source: this);
    try {
      await future;
    } catch (_) {
      // The FutureBuilder renders the failure.
    }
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

  String _errorText(Object? error) => error is ApiException
      ? error.message
      : 'Unable to load pending orders.';

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<PurchaseOrder>>(
      future: _orders,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const LoadingView(label: 'Loading pending orders…');
        }
        if (snapshot.hasError) {
          return ErrorView(
            message: _errorText(snapshot.error),
            onRetry: _refresh,
          );
        }
        return _list(context, snapshot.data ?? const <PurchaseOrder>[]);
      },
    );
  }

  Widget _list(BuildContext context, List<PurchaseOrder> orders) {
    final text = KiteText.of(context);
    final mobile = KiteBreak.isMobile(context);
    final horizontal = mobile ? KiteSpace.lg : KiteSpace.xl;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(horizontal, horizontal, horizontal, KiteSpace.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pending Orders',
                  style: text.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  orders.isEmpty
                      ? 'Nothing is waiting for approval.'
                      : '${orders.length} '
                            '${orders.length == 1 ? 'order' : 'orders'} '
                            'waiting for approval',
                  style: text.muted,
                ),
              ],
            ),
          ),
          SoftIconButton(
            icon: Icons.refresh_rounded,
            tooltip: 'Refresh',
            onPressed: _refresh,
          ),
        ],
      ),
    );

    if (orders.isEmpty) {
      return Column(
        children: [
          header,
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 80),
                  EmptyView(
                    title: 'No pending orders',
                    message:
                        'There are no Purchase Orders waiting for your '
                        'approval.',
                    icon: Icons.task_alt,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        header,
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontal,
                0,
                horizontal,
                KiteSpace.xl,
              ),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: KiteSpace.md),
              itemBuilder: (context, index) {
                final order = orders[index];
                return OrderCard(
                  order: order,
                  onTap: () => _open(order.orderNo),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
