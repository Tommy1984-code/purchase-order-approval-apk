import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/orders_refresh.dart';
import '../core/orders_store.dart';
import '../widgets/order_card.dart';
import '../widgets/soft_icon_button.dart';
import '../widgets/states.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({
    super.key,
    required this.auth,
    required this.store,
    required this.refresh,
  });

  final AuthController auth;
  final OrdersStore store;
  final OrdersRefresh refresh;

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  /// Reloads only the pending orders list.
  Future<void> _refresh() => widget.store.loadPendingOrders(force: true);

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
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final orders = store.pendingOrders;
        if (store.pendingLoading &&
            orders == null &&
            store.pendingError == null) {
          return const LoadingView(label: 'Loading pending orders…');
        }
        if (store.pendingError != null) {
          return ErrorView(
            message: _errorText(store.pendingError),
            onRetry: _refresh,
          );
        }
        return _list(context, orders ?? const <PurchaseOrder>[]);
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
