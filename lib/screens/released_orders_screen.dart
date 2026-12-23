import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/orders_refresh.dart';
import '../widgets/order_card.dart';
import '../widgets/soft_icon_button.dart';
import '../widgets/states.dart';
import 'released_order_detail_screen.dart';

/// The Released tab: approved orders that are released and not yet fully
/// invoiced, laid out like the Pending Orders tab.
class ReleasedOrdersScreen extends StatefulWidget {
  const ReleasedOrdersScreen({
    super.key,
    required this.auth,
    required this.refresh,
  });

  final AuthController auth;
  final OrdersRefresh refresh;

  @override
  State<ReleasedOrdersScreen> createState() => _ReleasedOrdersScreenState();
}

class _ReleasedOrdersScreenState extends State<ReleasedOrdersScreen> {
  late Future<List<ReleasedOrderSummary>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = widget.auth.api.releasedOrders();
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
      _orders = widget.auth.api.releasedOrders();
    });
  }

  /// Reloads the released list and asks the other tabs to reload as well, so
  /// one refresh action updates every tab with a single request each.
  Future<void> _refresh() async {
    final future = widget.auth.api.releasedOrders();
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
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ReleasedOrderDetailScreen(
          auth: widget.auth,
          orderNo: orderNo,
        ),
      ),
    );
  }

  String _errorText(Object? error) => error is ApiException
      ? error.message
      : 'Unable to load released orders.';

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ReleasedOrderSummary>>(
      future: _orders,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const LoadingView(label: 'Loading released orders…');
        }
        if (snapshot.hasError) {
          return ErrorView(
            message: _errorText(snapshot.error),
            onRetry: _refresh,
          );
        }
        return _list(
          context,
          snapshot.data ?? const <ReleasedOrderSummary>[],
        );
      },
    );
  }

  Widget _list(BuildContext context, List<ReleasedOrderSummary> orders) {
    final text = KiteText.of(context);
    final mobile = KiteBreak.isMobile(context);
    final horizontal = mobile ? KiteSpace.lg : KiteSpace.xl;

    final header = Padding(
      padding: EdgeInsets.fromLTRB(
        horizontal,
        horizontal,
        horizontal,
        KiteSpace.lg,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Released Orders',
                  style: text.h3.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  orders.isEmpty
                      ? 'Nothing is waiting for invoice.'
                      : '${orders.length} '
                            '${orders.length == 1 ? 'order' : 'orders'} '
                            'released and waiting for invoice',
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
                    title: 'No released orders',
                    message:
                        'There are no released Purchase Orders waiting for '
                        'invoice.',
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
                return ReleasedOrderCard(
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
