import 'package:flutter/foundation.dart';

/// Coordinates reloads of the pending-orders screens.
///
/// Both the dashboard and the orders list listen to this, so they reload at the
/// same time when an order is approved or rejected, or when either screen is
/// refreshed by the user.
class OrdersRefresh extends ChangeNotifier {
  Object? _source;

  /// Notify every listener. Pass [source] when the caller has already reloaded
  /// itself, so it can skip the duplicate request.
  void notifyChanged({Object? source}) {
    _source = source;
    try {
      notifyListeners();
    } finally {
      _source = null;
    }
  }

  /// True while a notification is being delivered for [candidate].
  bool isSource(Object candidate) => identical(_source, candidate);
}
