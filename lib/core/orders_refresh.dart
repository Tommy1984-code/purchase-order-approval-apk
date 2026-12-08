import 'package:flutter/foundation.dart';

/// Signals that the pending-orders list changed because an order was approved
/// or rejected.
///
/// Both the dashboard and the orders list listen to this, so they reload at the
/// same time and the handled order disappears from both immediately.
class OrdersRefresh extends ChangeNotifier {
  void notifyChanged() => notifyListeners();
}
