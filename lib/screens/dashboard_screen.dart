import 'package:flutter/material.dart';
import 'package:kite_ui/kite_ui.dart';

import '../core/api/api_exception.dart';
import '../core/api/models.dart';
import '../core/auth/auth_controller.dart';
import '../core/format.dart';
import '../widgets/order_card.dart';
import '../widgets/states.dart';
import 'order_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<List<PurchaseOrder>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = widget.auth.api.pendingOrders();
  }

  void _reload() {
    setState(() => _orders = widget.auth.api.pendingOrders());
  }

  Future<void> _open(String orderNo) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            OrderDetailScreen(auth: widget.auth, orderNo: orderNo),
      ),
    );
    if (!mounted) return;
    if (changed == true) _reload();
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
            onRetry: _reload,
          );
        }
        final orders = snapshot.data ?? const <PurchaseOrder>[];
        if (orders.isEmpty) {
          return const EmptyView(
            title: 'No pending orders',
            message:
                'There are no Purchase Orders waiting for your approval.',
            icon: Icons.task_alt,
          );
        }
        return _content(context, orders);
      },
    );
  }

  Widget _content(BuildContext context, List<PurchaseOrder> orders) {
    final colors = KiteColors.of(context);
    final text = KiteText.of(context);
    final mobile = KiteBreak.isMobile(context);

    final total = orders.fold<double>(0, (sum, order) => sum + order.totalAmount);
    final lines = orders.fold<int>(0, (sum, order) => sum + order.lineCount);
    final largest = orders.reduce(
      (a, b) => a.totalAmount >= b.totalAmount ? a : b,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(mobile ? KiteSpace.lg : KiteSpace.xl),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Overview', style: text.h3),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Refresh',
                    onPressed: _reload,
                    color: colors.mutedForeground,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: KiteSpace.xl),
              KiteStatGrid(
                children: [
                  KiteStat(
                    label: 'Pending orders',
                    value: '${orders.length}',
                    delta: 'Awaiting your decision',
                  ),
                  KiteStat(
                    label: 'Pending value',
                    value: formatCompactAmount(total),
                    delta: '$lines order lines',
                  ),
                  KiteStat(
                    label: 'Largest order',
                    value: formatCompactAmount(largest.totalAmount),
                    delta: largest.vendor.isEmpty
                        ? largest.orderNo
                        : largest.vendor,
                  ),
                ],
              ),
              const SizedBox(height: KiteSpace.xl),
              KiteCard(
                title: 'Latest pending orders',
                trailing: Text(
                  '${orders.length} total',
                  style: text.muted.copyWith(fontSize: 12),
                ),
                child: Column(
                  children: [
                    for (var i = 0;
                        i < orders.length && i < 6;
                        i++) ...[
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
          ),
        ),
      ),
    );
  }
}
