import 'package:flutter/foundation.dart';

import 'api/models.dart';
import 'app_log.dart';
import 'auth/auth_controller.dart';

/// Shared cache for the data shown on the Dashboard, Pending Orders and
/// Released Orders tabs.
///
/// One instance lives in `HomeShell` and is shared by all three tabs so each
/// dataset is fetched at most once, concurrent loads share one request, and a
/// refresh only reloads what the visible tab needs.
class OrdersStore extends ChangeNotifier {
  OrdersStore(this._auth);

  final AuthController _auth;

  List<PurchaseOrder>? _pendingOrders;
  Object? _pendingError;
  bool _pendingLoading = false;
  Future<void>? _pendingInFlight;

  List<ReleasedOrderSummary>? _releasedOrders;
  Object? _releasedError;
  bool _releasedLoading = false;
  bool _releasedStale = false;
  Future<void>? _releasedInFlight;

  int? _releasedCount;
  Object? _releasedCountError;
  bool _releasedCountLoading = false;
  Future<void>? _releasedCountInFlight;

  bool _disposed = false;

  List<PurchaseOrder>? get pendingOrders => _pendingOrders;
  Object? get pendingError => _pendingError;
  bool get pendingLoading => _pendingLoading;

  List<ReleasedOrderSummary>? get releasedOrders => _releasedOrders;
  Object? get releasedError => _releasedError;
  bool get releasedLoading => _releasedLoading;

  int? get releasedCount => _releasedCount;
  Object? get releasedCountError => _releasedCountError;
  bool get releasedCountLoading => _releasedCountLoading;

  /// Loads pending orders if they are not cached yet, or always when [force]
  /// is true. Concurrent callers share the same request.
  Future<void> loadPendingOrders({bool force = false}) {
    final inFlight = _pendingInFlight;
    if (inFlight != null) return inFlight;
    if (!force && _pendingOrders != null && _pendingError == null) {
      return Future.value();
    }
    _pendingError = null;
    _pendingLoading = true;
    _notify();
    final future = () async {
      try {
        final orders = await _auth.api.pendingOrders();
        _pendingOrders = orders;
        _pendingError = null;
      } catch (error, stackTrace) {
        AppLog.warn('Loading pending orders failed', error, stackTrace);
        _pendingError = error;
        _pendingOrders = null;
      } finally {
        _pendingLoading = false;
        _pendingInFlight = null;
        _notify();
      }
    }();
    _pendingInFlight = future;
    return future;
  }

  /// Loads the released orders waiting for invoice. Cached data is reused
  /// unless it was marked stale, missing, failed, or [force] is true.
  Future<void> loadReleasedOrders({bool force = false}) {
    final inFlight = _releasedInFlight;
    if (inFlight != null) return inFlight;
    if (!force &&
        !_releasedStale &&
        _releasedOrders != null &&
        _releasedError == null) {
      return Future.value();
    }
    _releasedStale = false;
    _releasedError = null;
    _releasedLoading = true;
    _notify();
    final future = () async {
      try {
        final orders = await _auth.api.releasedOrders();
        _releasedOrders = orders;
        _releasedError = null;
      } catch (error, stackTrace) {
        AppLog.warn('Loading released orders failed', error, stackTrace);
        _releasedError = error;
        _releasedOrders = null;
      } finally {
        _releasedLoading = false;
        _releasedInFlight = null;
        _notify();
      }
    }();
    _releasedInFlight = future;
    return future;
  }

  /// Loads the released-orders count shown on the Dashboard.
  Future<void> loadReleasedCount({bool force = false}) {
    final inFlight = _releasedCountInFlight;
    if (inFlight != null) return inFlight;
    if (!force && _releasedCount != null && _releasedCountError == null) {
      return Future.value();
    }
    _releasedCountError = null;
    _releasedCountLoading = true;
    _notify();
    final future = () async {
      try {
        final count = await _auth.api.releasedCount();
        _releasedCount = count;
        _releasedCountError = null;
      } catch (error, stackTrace) {
        AppLog.warn('Loading released order count failed', error, stackTrace);
        _releasedCountError = error;
        _releasedCount = null;
      } finally {
        _releasedCountLoading = false;
        _releasedCountInFlight = null;
        _notify();
      }
    }();
    _releasedCountInFlight = future;
    return future;
  }

  /// Marks the cached released list as outdated (for example after an order
  /// was approved or rejected), so it reloads the next time it is shown.
  void markReleasedStale() {
    _releasedStale = true;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
