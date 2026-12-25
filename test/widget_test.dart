import 'dart:async';
import 'dart:convert';

import 'package:abg_purchase_approval/core/api/models.dart';
import 'package:abg_purchase_approval/core/auth/auth_controller.dart';
import 'package:abg_purchase_approval/core/auth/token_store.dart';
import 'package:abg_purchase_approval/core/format.dart';
import 'package:abg_purchase_approval/core/orders_refresh.dart';
import 'package:abg_purchase_approval/core/orders_store.dart';
import 'package:abg_purchase_approval/core/theme/app_theme.dart';
import 'package:abg_purchase_approval/screens/home_shell.dart';
import 'package:abg_purchase_approval/screens/login_screen.dart';
import 'package:abg_purchase_approval/screens/order_detail_screen.dart';
import 'package:abg_purchase_approval/screens/released_order_detail_screen.dart';
import 'package:abg_purchase_approval/widgets/states.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kite_ui/kite_ui.dart';
import 'package:kite_ui/shadcn.dart';

class _MemoryTokenStore implements TokenStore {
  SessionUser? _user;
  String? _preferred;

  @override
  Future<void> clear() async => _user = null;

  @override
  Future<SessionUser?> read() async => _user;

  @override
  Future<void> write(SessionUser user) async {
    _user = user;
    _preferred = user.company;
  }

  @override
  Future<String?> readPreferredCompany() async => _preferred;
}

const _ordersPayload = {
  'success': true,
  'message': 'Purchase Orders retrieved successfully',
  'data': {
    'total': 2,
    'orders': [
      {
        'order_no': 'PO-1001',
        'vendor': 'Acme Supplies',
        'posting_date': '2026-12-01',
        'total_amount': 1250.5,
        'line_count': 2,
        'items': [
          {
            'item_no': '10000',
            'description': 'Paper',
            'quantity': 10,
            'unit_of_measure': 'PCS',
            'location_code': '10-A-RM-W',
            'current_inventory': 18,
            'current_unit_cost': 5,
            'previous_unit_cost': 4.8,
            'amount_including_vat': 500.0,
          },
          {
            'item_no': '20000',
            'description': 'Ink',
            'quantity': 5,
            'unit_of_measure': 'BOX',
            'location_code': '20-B-SH-1',
            'current_inventory': 3,
            'current_unit_cost': 6.5,
            'previous_unit_cost': 6.25,
            'amount_including_vat': 750.5,
          },
        ],
      },
      {
        'order_no': 'PO-1002',
        'vendor': 'Office World',
        'posting_date': '2026-12-02',
        'total_amount': 320.0,
        'line_count': 1,
        'items': [
          {
            'item_no': '30000',
            'description': 'Stapler',
            'quantity': 4,
            'unit_of_measure': '',
            'location_code': '',
            'current_inventory': 0,
            'amount_including_vat': 320.0,
          },
        ],
      },
    ],
  },
};

const _detailPayload = {
  'success': true,
  'message': 'Purchase Order retrieved successfully',
  'data': {
    'order_no': 'PO-1001',
    'vendor': 'Acme Supplies',
    'posting_date': '2026-12-01',
    'total_amount': 1250.5,
    'line_count': 2,
    'items': [
      {
        'item_no': '10000',
        'description': 'Paper',
        'quantity': 10,
        'unit_of_measure': 'PCS',
        'location_code': '10-A-RM-W',
        'current_inventory': 18,
        'current_unit_cost': 2.72,
        'previous_unit_cost': 2.55,
        'amount_including_vat': 500.0,
      },
      {
        'item_no': '20000',
        'description': 'Ink',
        'quantity': 5,
        'unit_of_measure': 'BOX',
        'location_code': '20-B-SH-1',
        'current_inventory': 3,
        'current_unit_cost': 2.65,
        'previous_unit_cost': 2.60,
        'amount_including_vat': 750.5,
      },
    ],
  },
};

const _purchaseHistoryPayload = {
  'success': true,
  'message': 'Last purchase history retrieved',
  'data': {
    'order_no': 'PO-1001',
    'line_index': 1,
    'previous_purchase': {
      'vendor': 'Berbero Petro Chemical plc',
      'item': 'Paper',
      'posting_date': '2017-03-03',
      'quantity': 51359,
      'total_price': 57290.96,
    },
  },
};

const _noPurchaseHistoryPayload = {
  'success': true,
  'message': 'No previous purchase history',
  'data': {'order_no': 'PO-1001', 'line_index': 2, 'previous_purchase': null},
};

const _historyPayload = {
  'success': true,
  'message': 'Approval history retrieved',
  'data': {
    'order_no': 'PO-1001',
    'sender_id': r'EXAMPLE\jdoe',
    'approval_history': [
      {'sequence_no': 1, 'approver_id': 'supervisor', 'status': 'Approved'},
      {
        'sequence_no': 2,
        'approver_id': 'procurement manager',
        'status': 'Open',
      },
    ],
  },
};

const _releasedCountPayload = {
  'success': true,
  'message': 'Released order count retrieved',
  'data': {'count': 2},
};

const _releasedOrdersPayload = {
  'success': true,
  'message': 'Released Purchase Orders retrieved successfully',
  'data': {
    'total': 2,
    'orders': [
      {
        'order_no': '19PO-000392',
        'vendor': 'Burayu Factory Fuel (Fantu )',
        'approved_on': '2026-12-15T08:37:19.89Z',
        'total_amount': 112.08,
      },
      {
        'order_no': '19PO-000387',
        'vendor': 'ABC Trading',
        'approved_on': '2026-12-14T13:05:00.5Z',
        'total_amount': 15400.0,
      },
    ],
  },
};

const _releasedDetailPayload = {
  'success': true,
  'message': 'Released Purchase Order retrieved successfully',
  'data': {
    'order_no': '19PO-000392',
    'vendor': 'Burayu Factory Fuel (Fantu )',
    'posting_date': '2026-12-15',
    'status': 'Released',
    'approved_on': '2026-12-15T08:37:19.89Z',
    'total_amount': 112.08,
    'lines_total': 2,
    'approvals': [
      {
        'sequence': 1,
        'approver': 'supervisour',
        'status': 'Approved',
        'approved_on': '2026-12-15T08:31:40.81Z',
      },
      {
        'sequence': 2,
        'approver': 'ceo',
        'status': 'Approved',
        'approved_on': '2026-12-15T08:37:19.89Z',
      },
    ],
    'lines': [
      {
        'line_no': 1,
        'type': 'Item',
        'item_no': '200007',
        'description': 'Preform 20.8gm Blue',
        'unit_of_measure': 'PCS',
        'location_code': '10-A-RM-W',
        'quantity': 22,
        'quantity_received': 0,
        'quantity_invoiced': 0,
        'quantity_remaining': 22,
        'unit_cost': 4.43,
        'amount_including_vat': 112.08,
        'invoice_status': 'not_invoiced',
      },
      {
        'line_no': 2,
        'type': 'Item',
        'item_no': '200008',
        'description': 'Preform 20.8gm Red',
        'unit_of_measure': 'PCS',
        'location_code': '20-B-SH-1',
        'quantity': 10,
        'quantity_received': 8,
        'quantity_invoiced': 5,
        'quantity_remaining': 5,
        'unit_cost': 2.5,
        'amount_including_vat': 25.0,
        'invoice_status': 'partially_invoiced',
      },
    ],
  },
};

http.Response _jsonResponse(Object payload, {int status = 200}) {
  return http.Response(
    jsonEncode(payload),
    status,
    headers: {'content-type': 'application/json'},
  );
}

/// Successful answer for the authenticated session check that runs when a
/// saved session is restored.
http.Response _approvalCountResponse([int count = 0]) {
  return _jsonResponse({
    'success': true,
    'message': 'Pending approval count retrieved',
    'data': {'count': count},
  });
}

void main() {
  testWidgets('login shows the company selector, username and password', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/companies')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Companies retrieved successfully',
            'data': {
              'total': 2,
              'companies': [
                {'id': 'asku', 'title': 'ASKU'},
                {'id': 'girum', 'title': 'Girum Hospital'},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });

    final auth = AuthController(
      baseUrl: 'http://test',
      store: _MemoryTokenStore(),
      httpClient: client,
    );

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: LoginScreen(auth: auth),
      ),
    );
    await tester.pump();

    expect(find.text('Company'), findsOneWidget);
    expect(find.text('ASKU'), findsWidgets);
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.widgetWithText(KiteButton, 'Sign in'), findsOneWidget);
    expect(find.text('Domain'), findsNothing);
    expect(find.text('Create account'), findsNothing);
    expect(find.text('Forgot password'), findsNothing);
  });

  test('login sends the selected company as the X-Company header', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/auth/login')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login successful',
            'data': {
              'access_token': 'token-123',
              'token_type': 'bearer',
              'expires_in': 900,
              'identity': r'EXAMPLE\jdoe',
              'company': 'Girum Hospital',
              'company_id': 'girum',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'ok',
          'data': {'count': 0},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final auth = AuthController(
      baseUrl: 'http://test',
      store: _MemoryTokenStore(),
      httpClient: client,
    );

    await auth.signIn(
      username: 'jdoe',
      password: 'secret',
      company: 'Girum Hospital',
    );

    String? headerOf(http.Request request, String name) =>
        request.headers[name] ?? request.headers[name.toLowerCase()];

    expect(headerOf(requests.first, 'X-Company'), 'Girum Hospital');
    expect(auth.user?.company, 'Girum Hospital');

    await auth.api.pendingCount();

    expect(requests, hasLength(2));
    expect(headerOf(requests.last, 'X-Company'), 'Girum Hospital');
    expect(headerOf(requests.last, 'Authorization'), 'Bearer token-123');
  });

  test('signing out remembers the company that was used', () async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/auth/login')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Login successful',
            'data': {
              'access_token': 'token-123',
              'token_type': 'bearer',
              'expires_in': 900,
              'identity': r'EXAMPLE\jdoe',
              'company': 'Girum Hospital',
              'company_id': 'girum',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Logged out',
          'data': {'logged_out': true},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final store = _MemoryTokenStore();
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );

    await auth.signIn(
      username: 'jdoe',
      password: 'secret',
      company: 'Girum Hospital',
    );
    await auth.signOut();

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.preferredCompany, 'Girum Hospital');
    expect(await store.readPreferredCompany(), 'Girum Hospital');
  });

  test('restore waits for the server to confirm a saved session', () async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(
        token: 'token-123',
        identity: r'EXAMPLE\jdoe',
        company: 'Girum Hospital',
      ),
    );
    final gate = Completer<void>();
    http.Request? captured;
    final client = MockClient((request) async {
      captured = request;
      await gate.future;
      return _approvalCountResponse(3);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );

    final restoring = auth.restore();
    await Future<void>.delayed(const Duration(milliseconds: 10));

    // The app stays on the splash screen until the server answers.
    expect(auth.status, AuthStatus.restoring);
    expect(captured?.url.path, '/api/v1/approvals/count');
    expect(captured?.headers['Authorization'], 'Bearer token-123');
    expect(captured?.headers['X-Company'], 'Girum Hospital');

    gate.complete();
    await restoring;

    expect(auth.status, AuthStatus.signedIn);
    expect(auth.user?.identity, r'EXAMPLE\jdoe');
    expect(auth.preferredCompany, 'Girum Hospital');
  });

  test(
    'restore signs out and clears the token when the server rejects it',
    () async {
      final store = _MemoryTokenStore();
      await store.write(
        const SessionUser(
          token: 'expired-token',
          identity: r'EXAMPLE\jdoe',
          company: 'Girum Hospital',
        ),
      );
      final client = MockClient((request) async {
        return _jsonResponse({
          'success': false,
          'message': 'Your session has expired. Please sign in again.',
          'error_code': 'SESSION_EXPIRED',
        }, status: 401);
      });
      final auth = AuthController(
        baseUrl: 'http://test',
        store: store,
        httpClient: client,
      );

      await auth.restore();

      expect(auth.status, AuthStatus.signedOut);
      expect(auth.user, isNull);
      expect(await store.read(), isNull);
      // The company is still remembered for the next login.
      expect(auth.preferredCompany, 'Girum Hospital');
    },
  );

  test('restore keeps the saved token when the server is unreachable', () async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(
        token: 'token-123',
        identity: r'EXAMPLE\jdoe',
        company: 'Girum Hospital',
      ),
    );
    final client = MockClient((request) async {
      throw http.ClientException('offline', request.url);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );

    await auth.restore();

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.user, isNull);
    final kept = await store.read();
    expect(kept, isNotNull);
    expect(kept?.token, 'token-123');
    expect(auth.preferredCompany, 'Girum Hospital');
  });

  testWidgets('login preselects the company used last time', (tester) async {
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/companies')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Companies retrieved successfully',
            'data': {
              'total': 2,
              'companies': [
                {'id': 'asku', 'title': 'ASKU'},
                {'id': 'girum', 'title': 'Girum Hospital'},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(
        token: 'token',
        identity: r'EXAMPLE\jdoe',
        company: 'Girum Hospital',
      ),
    );
    await store.clear();
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    expect(auth.status, AuthStatus.signedOut);
    expect(auth.preferredCompany, 'Girum Hospital');

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: LoginScreen(auth: auth),
      ),
    );
    await tester.pump();

    expect(find.text('Girum Hospital'), findsWidgets);
    expect(find.text('ASKU'), findsNothing);
  });

  testWidgets('a failed company refresh keeps Girum in the selector', (
    tester,
  ) async {
    var companyRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/companies')) {
        companyRequests++;
        if (companyRequests > 1) {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'The Purchase Approval service is unavailable.',
              'error_code': 'SERVICE_UNAVAILABLE',
            }),
            503,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Companies retrieved successfully',
            'data': {
              'total': 2,
              'companies': [
                {'id': 'asku', 'title': 'ASKU'},
                {'id': 'girum', 'title': 'Girum Hospital'},
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(
        token: 'token',
        identity: r'EXAMPLE\jdoe',
        company: 'Girum Hospital',
      ),
    );
    await store.clear();
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: LoginScreen(auth: auth),
      ),
    );
    await tester.pumpAndSettle();

    expect(companyRequests, 1);
    expect(find.text('Girum Hospital'), findsWidgets);
    expect(find.text('ASKU'), findsNothing);

    // Touching the selector re-fetches the companies; if that request fails
    // the list and the selected Girum company must stay intact.
    await tester.tap(find.byType(KiteSelect<String>));
    await tester.pumpAndSettle();

    expect(companyRequests, 2);
    expect(find.text('Girum Hospital'), findsWidgets);
    final selector = tester.widget<KiteSelect<String>>(
      find.byType(KiteSelect<String>),
    );
    expect(selector.value, 'Girum Hospital');
    expect(selector.options, ['ASKU', 'Girum Hospital']);
  });

  testWidgets('company loading retries back off up to 30 seconds', (
    tester,
  ) async {
    var companyRequests = 0;
    final client = MockClient((request) async {
      companyRequests++;
      return _jsonResponse({
        'success': false,
        'message': 'The Purchase Approval service is unavailable.',
        'error_code': 'SERVICE_UNAVAILABLE',
      }, status: 503);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: _MemoryTokenStore(),
      httpClient: client,
    );

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: LoginScreen(auth: auth),
      ),
    );
    await tester.pump();
    expect(companyRequests, 1);

    // First retry after 4 seconds.
    await tester.pump(const Duration(seconds: 3));
    expect(companyRequests, 1);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(companyRequests, 2);

    // Second retry after 8 seconds.
    await tester.pump(const Duration(seconds: 7));
    expect(companyRequests, 2);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(companyRequests, 3);

    // Third retry after 16 seconds.
    await tester.pump(const Duration(seconds: 15));
    expect(companyRequests, 3);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(companyRequests, 4);

    // Further retries are capped at 30 seconds.
    await tester.pump(const Duration(seconds: 29));
    expect(companyRequests, 4);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(companyRequests, 5);
    await tester.pump(const Duration(seconds: 30));
    await tester.pump();
    expect(companyRequests, 6);

    // Dispose the screen so its retry timer is cancelled.
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('dashboard and orders render real pending orders', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (request.url.path == '/api/v1/approvals') {
        return _jsonResponse(_ordersPayload);
      }
      if (request.url.path == '/api/v1/released-orders/count') {
        return _jsonResponse(_releasedCountPayload);
      }
      if (request.url.path == '/api/v1/released-orders') {
        return _jsonResponse(_releasedOrdersPayload);
      }
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Not found',
          'error_code': 'ORDER_NOT_FOUND',
        }),
        404,
        headers: {'content-type': 'application/json'},
      );
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: HomeShell(auth: auth, onToggleTheme: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Pending orders'), findsOneWidget);
    expect(find.text('PO-1001'), findsWidgets);
    expect(find.text('Acme Supplies'), findsWidgets);
  });

  test('order line parses unit of measure and location', () {
    final line = OrderLine.fromJson({
      'item_no': '200004',
      'description': 'Preform Blue 1.0 ltr',
      'quantity': 50,
      'unit_of_measure': 'PCS',
      'location_code': '10-A-RM-W',
      'current_inventory': 12,
      'current_unit_cost': 1.0,
      'previous_unit_cost': 0.97,
      'amount_including_vat': 171.35,
    });

    expect(line.itemNo, '200004');
    expect(line.quantity, 50);
    expect(line.unitOfMeasure, 'PCS');
    expect(line.locationCode, '10-A-RM-W');
    expect(line.currentInventory, 12);
    expect(line.currentUnitCost, 1.0);
    expect(line.previousUnitCost, 0.97);
  });

  test('order line tolerates missing unit and location', () {
    final line = OrderLine.fromJson({
      'item_no': '10000',
      'description': 'Paper',
      'quantity': 2,
      'amount_including_vat': 20.0,
    });

    expect(line.unitOfMeasure, '');
    expect(line.locationCode, '');
    expect(line.currentInventory, 0);
    expect(line.currentUnitCost, 0);
    expect(line.previousUnitCost, 0);
  });

  test('last purchase history parses a previous purchase or null', () {
    final history = ItemPurchaseHistory.fromJson({
      'order_no': 'PO-1001',
      'line_index': 1,
      'previous_purchase': {
        'vendor': 'Berbero Petro Chemical plc',
        'item': 'Preform Blue 0.5 ml',
        'posting_date': '2017-03-03',
        'quantity': 51359,
        'total_price': 57290.96,
      },
    });

    expect(history.orderNo, 'PO-1001');
    expect(history.lineIndex, 1);
    expect(history.previousPurchase?.vendor, 'Berbero Petro Chemical plc');
    expect(history.previousPurchase?.postingDate, DateTime(2017, 3, 3));
    expect(history.previousPurchase?.quantity, 51359);
    expect(history.previousPurchase?.totalPrice, 57290.96);

    final empty = ItemPurchaseHistory.fromJson({
      'order_no': 'PO-1001',
      'line_index': 2,
      'previous_purchase': null,
    });
    expect(empty.previousPurchase, isNull);
  });

  test('approval history parses a dynamic workflow', () {
    final history = ApprovalHistory.fromJson({
      'order_no': '19PO-000373',
      'sender_id': r'ABG\sender user',
      'approval_history': [
        {'sequence_no': 1, 'approver_id': 'supervisor', 'status': 'Approved'},
        {
          'sequence_no': 2,
          'approver_id': 'procurment manager',
          'status': 'Open',
        },
        {'sequence_no': 3, 'approver_id': 'finance', 'status': 'Open'},
      ],
    });

    expect(history.senderName, 'sender user');
    expect(history.steps, hasLength(3));
    expect(history.steps.last.sequenceNo, 3);
    expect(history.steps.last.approverId, 'finance');
  });

  test('approval history tolerates a missing workflow', () {
    final history = ApprovalHistory.fromJson({'order_no': 'PO-1'});

    expect(history.steps, isEmpty);
    expect(history.senderName, '');
  });

  testWidgets('order detail shows the approval workflow in the top card', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    final requested = <String>[];
    final client = MockClient((request) async {
      final path = request.url.path;
      requested.add(path);
      if (path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (path == '/api/v1/approvals/PO-1001/history') {
        return http.Response(
          jsonEncode(_historyPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path == '/api/v1/approvals/PO-1001/lines/1/last-purchase') {
        return http.Response(
          jsonEncode(_purchaseHistoryPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path == '/api/v1/approvals/PO-1001/lines/2/last-purchase') {
        return http.Response(
          jsonEncode(_noPurchaseHistoryPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path == '/api/v1/approvals/PO-1001') {
        return http.Response(
          jsonEncode(_detailPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Not found',
          'error_code': 'ORDER_NOT_FOUND',
        }),
        404,
        headers: {'content-type': 'application/json'},
      );
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: OrderDetailScreen(
          auth: auth,
          orderNo: 'PO-1001',
          refresh: OrdersRefresh(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Approval workflow'), findsOneWidget);
    expect(find.text('Requested by: jdoe'), findsOneWidget);
    expect(find.text('supervisor'), findsOneWidget);
    expect(find.text('procurement manager'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('10 PCS'), findsOneWidget);
    expect(find.text('In stock'), findsNWidgets(2));
    expect(find.text('Location'), findsNWidgets(2));
    expect(find.text('10-A-RM-W'), findsOneWidget);
    expect(find.text('20-B-SH-1'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);

    expect(
      requested,
      contains('/api/v1/approvals/PO-1001/lines/1/last-purchase'),
    );
    expect(
      requested,
      contains('/api/v1/approvals/PO-1001/lines/2/last-purchase'),
    );

    // The two new unit prices are shown on every item.
    expect(find.text('Current unit price'), findsNWidgets(2));
    expect(find.text('Previous unit price'), findsNWidgets(2));
    expect(find.text('2.72 ETB'), findsOneWidget);
    expect(find.text('2.55 ETB'), findsOneWidget);
    expect(find.text('2.65 ETB'), findsOneWidget);
    expect(find.text('2.60 ETB'), findsOneWidget);

    // Each item has its own underlined Last Purchase Information section.
    expect(find.text('Last Purchase Information'), findsNWidgets(2));
    final heading = tester.widget<Text>(
      find.text('Last Purchase Information').first,
    );
    expect(heading.style?.decoration, TextDecoration.underline);

    expect(find.text('Vendor'), findsOneWidget);
    expect(find.text('Posting date'), findsNWidgets(2));
    expect(find.text('Berbero Petro Chemical plc'), findsOneWidget);
    expect(find.text('03 Mar 2017'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('51359'), findsOneWidget);
    expect(find.text('Total price'), findsOneWidget);
    expect(find.text('57,290.96 ETB'), findsOneWidget);
    expect(find.text('No previous purchase history.'), findsOneWidget);

    // Labels are larger, dark and slightly bold; values are smaller, muted
    // and regular weight.
    final label = tester.widget<Text>(find.text('Item').first);
    expect(label.style?.fontSize, 14);
    expect(label.style?.fontWeight, FontWeight.w600);
    final value = tester.widget<Text>(find.text('Paper'));
    expect(value.style?.fontSize, 12);
    expect(value.style?.fontWeight, FontWeight.w400);
    expect(label.style?.color?.a, 1.0);
    expect(value.style?.color?.a, closeTo(0.72, 0.001));
    expect(value.style?.color, isNot(label.style?.color));
    final historyLabel = tester.widget<Text>(find.text('Vendor'));
    expect(historyLabel.style?.fontSize, 14);
    expect(historyLabel.style?.fontWeight, FontWeight.w600);
    final historyValue = tester.widget<Text>(
      find.text('Berbero Petro Chemical plc'),
    );
    expect(historyValue.style?.fontSize, 12);
    expect(historyValue.style?.fontWeight, FontWeight.w400);

    // The separator between two items is stronger than the inner soft line.
    final separator = tester.widget<Container>(
      find.byWidgetPredicate((widget) {
        if (widget is! Container || widget.decoration is! BoxDecoration) {
          return false;
        }
        final border = (widget.decoration! as BoxDecoration).border;
        return border is Border && border.bottom.width == 2;
      }),
    );
    expect(separator, isNotNull);
  });

  testWidgets('last purchase history can be retried for one item', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    var lineOneRequests = 0;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (path == '/api/v1/approvals/PO-1001/history') {
        return http.Response(
          jsonEncode(_historyPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path == '/api/v1/approvals/PO-1001/lines/1/last-purchase') {
        lineOneRequests++;
        if (lineOneRequests == 1) {
          return http.Response(
            jsonEncode({
              'success': false,
              'message': 'The Purchase Approval service is unavailable.',
              'error_code': 'SERVICE_UNAVAILABLE',
            }),
            503,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode(_purchaseHistoryPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path == '/api/v1/approvals/PO-1001/lines/2/last-purchase') {
        return http.Response(
          jsonEncode(_noPurchaseHistoryPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (path == '/api/v1/approvals/PO-1001') {
        return http.Response(
          jsonEncode(_detailPayload),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('{}', 404);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: OrderDetailScreen(
          auth: auth,
          orderNo: 'PO-1001',
          refresh: OrdersRefresh(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load purchase history.'), findsOneWidget);
    expect(find.text('Berbero Petro Chemical plc'), findsNothing);

    await tester.ensureVisible(find.text('Try again'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(lineOneRequests, 2);
    expect(find.text('Could not load purchase history.'), findsNothing);
    expect(find.text('Berbero Petro Chemical plc'), findsOneWidget);
  });

  test('shared refresh can skip the screen that raised it', () {
    final refresh = OrdersRefresh();
    final source = Object();
    final seen = <String>[];
    refresh.addListener(() {
      seen.add(refresh.isSource(source) ? 'source' : 'other');
    });

    refresh.notifyChanged(source: source);
    refresh.notifyChanged();

    expect(seen, ['source', 'other']);
    expect(refresh.isSource(source), isFalse);
  });

  test('orders store dedupes loads and reloads a stale released list', () async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    var orderRequests = 0;
    var releasedRequests = 0;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (path == '/api/v1/approvals') {
        orderRequests++;
        return _jsonResponse(_ordersPayload);
      }
      if (path == '/api/v1/released-orders/count') {
        return _jsonResponse(_releasedCountPayload);
      }
      if (path == '/api/v1/released-orders') {
        releasedRequests++;
        return _jsonResponse(_releasedOrdersPayload);
      }
      return http.Response('{}', 404);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();
    final orders = OrdersStore(auth);
    addTearDown(orders.dispose);

    await Future.wait([
      orders.loadPendingOrders(),
      orders.loadPendingOrders(),
    ]);
    expect(orderRequests, 1);

    await Future.wait([
      orders.loadReleasedOrders(),
      orders.loadReleasedOrders(),
    ]);
    expect(releasedRequests, 1);

    // Cached data is reused.
    await orders.loadReleasedOrders();
    expect(releasedRequests, 1);

    // Marking it stale makes the next open reload it once.
    orders.markReleasedStale();
    await orders.loadReleasedOrders();
    expect(releasedRequests, 2);
  });

  testWidgets('dashboard loads once and refresh only reloads visible data', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    var orderRequests = 0;
    var releasedCountRequests = 0;
    var releasedListRequests = 0;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (path == '/api/v1/approvals') {
        orderRequests++;
        return _jsonResponse(_ordersPayload);
      }
      if (path == '/api/v1/released-orders/count') {
        releasedCountRequests++;
        return _jsonResponse(_releasedCountPayload);
      }
      if (path == '/api/v1/released-orders') {
        releasedListRequests++;
        return _jsonResponse(_releasedOrdersPayload);
      }
      return http.Response('{}', 404);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: HomeShell(auth: auth, onToggleTheme: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    // Only the dashboard loads at sign-in: pending orders once and the
    // released count once. Hidden tabs are not built yet.
    expect(orderRequests, 1);
    expect(releasedCountRequests, 1);
    expect(releasedListRequests, 0);
    expect(find.byTooltip('Refresh'), findsOneWidget);
    expect(find.byTooltip('Refresh', skipOffstage: false), findsOneWidget);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    // Refreshing the dashboard does not touch the hidden lists.
    expect(orderRequests, 2);
    expect(releasedCountRequests, 2);
    expect(releasedListRequests, 0);
    expect(find.text('Overview'), findsOneWidget);

    // The Pending Orders tab reuses the cached pending list.
    await tester.tap(find.text('Pending Orders'));
    await tester.pumpAndSettle();
    expect(orderRequests, 2);
    expect(releasedListRequests, 0);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(orderRequests, 3);
    expect(releasedCountRequests, 2);
    expect(releasedListRequests, 0);

    // The Released tab loads its list once when first opened.
    await tester.tap(find.text('Released Orders'));
    await tester.pumpAndSettle();
    expect(releasedListRequests, 1);

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();
    expect(orderRequests, 3);
    expect(releasedCountRequests, 2);
    expect(releasedListRequests, 2);

    // Switching back and forth does not fetch cached data again.
    await tester.tap(find.text('Pending Orders'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Released Orders'));
    await tester.pumpAndSettle();
    expect(orderRequests, 3);
    expect(releasedListRequests, 2);
  });

  testWidgets('dashboard can pull to refresh, even with no pending orders', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    var orderRequests = 0;
    var releasedCountRequests = 0;
    var releasedListRequests = 0;
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (path == '/api/v1/approvals') {
        orderRequests++;
        return _jsonResponse({
          'success': true,
          'message': 'ok',
          'data': {'total': 0, 'orders': []},
        });
      }
      if (path == '/api/v1/released-orders/count') {
        releasedCountRequests++;
        return _jsonResponse(_releasedCountPayload);
      }
      if (path == '/api/v1/released-orders') {
        releasedListRequests++;
        return _jsonResponse(_releasedOrdersPayload);
      }
      return http.Response('{}', 404);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: HomeShell(auth: auth, onToggleTheme: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(orderRequests, 1);
    expect(releasedCountRequests, 1);
    expect(releasedListRequests, 0);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(
      find.byType(RefreshIndicator, skipOffstage: false),
      findsOneWidget,
    );
    expect(find.byTooltip('Refresh'), findsOneWidget);
    expect(find.byTooltip('Refresh', skipOffstage: false), findsOneWidget);
    // With no pending orders the dashboard still shows the count tiles and
    // drops the pending-only value, largest order and latest list.
    final tiles = tester.widgetList<KiteStat>(find.byType(KiteStat)).toList();
    expect(tiles.map((tile) => tile.label), [
      'Pending orders',
      'Released orders',
    ]);
    expect(tiles[0].value, '0');
    expect(tiles[1].value, '2');
    expect(find.text('Pending value'), findsNothing);
    expect(find.text('Largest order'), findsNothing);
    expect(find.text('Latest pending orders'), findsNothing);
    expect(find.text('No pending orders'), findsNothing);

    final dashboardList = find.descendant(
      of: find.byType(RefreshIndicator).first,
      matching: find.byType(SingleChildScrollView),
    );
    expect(dashboardList, findsOneWidget);

    await tester.fling(dashboardList, const Offset(0, 320), 1000);
    await tester.pumpAndSettle();

    // Pulling to refresh the dashboard reloads its pending list and count,
    // and leaves the hidden lists untouched.
    expect(orderRequests, 2);
    expect(releasedCountRequests, 2);
    expect(releasedListRequests, 0);
  });

  testWidgets(
    'dashboard shows zero counts when nothing is pending or released',
    (tester) async {
      final store = _MemoryTokenStore();
      await store.write(
        const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
      );
      final client = MockClient((request) async {
        final path = request.url.path;
        if (path == '/api/v1/approvals/count') {
          return _approvalCountResponse();
        }
        if (path == '/api/v1/approvals') {
          return _jsonResponse({
            'success': true,
            'message': 'ok',
            'data': {'total': 0, 'orders': []},
          });
        }
        if (path == '/api/v1/released-orders/count') {
          return _jsonResponse({
            'success': true,
            'message': 'Released order count retrieved',
            'data': {'count': 0},
          });
        }
        if (path == '/api/v1/released-orders') {
          return _jsonResponse({
            'success': true,
            'message': 'No released Purchase Orders',
            'data': {'total': 0, 'orders': []},
          });
        }
        return http.Response('{}', 404);
      });
      final auth = AuthController(
        baseUrl: 'http://test',
        store: store,
        httpClient: client,
      );
      await auth.restore();

      await tester.pumpWidget(
        ShadApp(
          theme: AbgTheme.light(),
          home: HomeShell(auth: auth, onToggleTheme: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      final tiles = tester.widgetList<KiteStat>(find.byType(KiteStat)).toList();
      expect(tiles.map((tile) => tile.label), [
        'Pending orders',
        'Released orders',
      ]);
      expect(tiles[0].value, '0');
      expect(tiles[1].value, '0');
      expect(find.text('Pending value'), findsNothing);
      expect(find.text('Largest order'), findsNothing);
      expect(find.text('Latest pending orders'), findsNothing);
      expect(find.text('No pending orders'), findsNothing);
      expect(find.byType(ErrorView), findsNothing);
    },
  );

  testWidgets('dashboard tiles open the pending and released tabs', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (path == '/api/v1/approvals') {
        return _jsonResponse(_ordersPayload);
      }
      if (path == '/api/v1/released-orders/count') {
        return _jsonResponse(_releasedCountPayload);
      }
      if (path == '/api/v1/released-orders') {
        return _jsonResponse(_releasedOrdersPayload);
      }
      return http.Response('{}', 404);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: HomeShell(auth: auth, onToggleTheme: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    final tiles = tester.widgetList<KiteStat>(find.byType(KiteStat)).toList();
    expect(tiles.map((tile) => tile.label), [
      'Pending orders',
      'Released orders',
      'Pending value',
      'Largest order',
    ]);
    expect(tiles[0].value, '2');
    expect(tiles[1].value, '2');
    expect(tiles[0].onTap, isNotNull);
    expect(tiles[1].onTap, isNotNull);

    // The Released orders tile opens the third tab.
    await tester.tap(find.text('Released orders'));
    await tester.pumpAndSettle();

    expect(find.text('19PO-000392'), findsOneWidget);
    expect(find.text('Burayu Factory Fuel (Fantu )'), findsOneWidget);
    expect(find.text('15 Dec 2026, 11:37'), findsOneWidget);
    expect(find.text('14 Dec 2026, 16:05'), findsOneWidget);
    expect(find.text('112.08 ETB'), findsOneWidget);
    expect(find.text('Released'), findsNWidgets(2));

    // Back to the dashboard, then open the Pending Orders tab from its tile.
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pending orders'));
    await tester.tap(find.text('Pending orders'));
    await tester.pumpAndSettle();

    expect(find.text('PO-1001'), findsOneWidget);
    expect(find.text('PO-1002'), findsOneWidget);
    expect(find.text('Pending Orders'), findsWidgets);
  });

  test('released order detail parses the header, approvals and lines', () {
    final order = ReleasedOrder.fromJson(
      Map<String, dynamic>.from(_releasedDetailPayload['data'] as Map),
    );

    expect(order.orderNo, '19PO-000392');
    expect(order.vendor, 'Burayu Factory Fuel (Fantu )');
    expect(order.postingDate, DateTime(2026, 12, 15));
    expect(order.status, 'Released');
    expect(order.approvedOn, DateTime.utc(2026, 12, 15, 8, 37, 19, 890));
    expect(order.totalAmount, 112.08);
    expect(order.linesTotal, 2);
    expect(order.approvals, hasLength(2));
    expect(order.approvals.first.sequence, 1);
    expect(order.approvals.first.approver, 'supervisour');
    expect(order.approvals.first.status, 'Approved');
    expect(
      order.approvals.first.approvedOn,
      DateTime.utc(2026, 12, 15, 8, 31, 40, 810),
    );
    expect(order.lines, hasLength(2));
    expect(order.lines.first.lineNo, 1);
    expect(order.lines.first.description, 'Preform 20.8gm Blue');
    expect(order.lines.first.quantity, 22);
    expect(order.lines.first.quantityReceived, 0);
    expect(order.lines.first.quantityInvoiced, 0);
    expect(order.lines.first.unitCost, 4.43);
    expect(order.lines.first.amountIncludingVat, 112.08);
    expect(order.lines.last.quantityReceived, 8);
    expect(order.lines.last.quantityInvoiced, 5);
    expect(order.lines.last.unitCost, 2.5);

    final summary = ReleasedOrderSummary.fromJson(
      Map<String, dynamic>.from(
        ((_releasedOrdersPayload['data'] as Map)['orders'] as List).first
            as Map,
      ),
    );
    expect(summary.orderNo, '19PO-000392');
    expect(summary.vendor, 'Burayu Factory Fuel (Fantu )');
    expect(summary.approvedOn, DateTime.utc(2026, 12, 15, 8, 37, 19, 890));
    expect(summary.totalAmount, 112.08);
  });

  test('approved timestamps display in Addis Ababa time', () {
    expect(
      formatDateTime(DateTime.utc(2026, 12, 15, 8, 37, 19)),
      '15 Dec 2026, 11:37',
    );
    expect(
      formatDateTime(DateTime.utc(2026, 12, 14, 21, 5)),
      '15 Dec 2026, 00:05',
    );
    expect(formatDateTime(null), '—');
    expect(formatDate(null), '—');
  });

  testWidgets(
    'released order detail shows read-only header, approvers and item columns',
    (tester) async {
      final store = _MemoryTokenStore();
      await store.write(
        const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
      );
      final requested = <String>[];
      final client = MockClient((request) async {
        requested.add(request.url.path);
        if (request.url.path == '/api/v1/approvals/count') {
          return _approvalCountResponse();
        }
        if (request.url.path == '/api/v1/released-orders/19PO-000392') {
          return _jsonResponse(_releasedDetailPayload);
        }
        return _jsonResponse({
          'success': false,
          'message': 'Not found',
          'error_code': 'ORDER_NOT_FOUND',
        }, status: 404);
      });
      final auth = AuthController(
        baseUrl: 'http://test',
        store: store,
        httpClient: client,
      );
      await auth.restore();

      await tester.pumpWidget(
        ShadApp(
          theme: AbgTheme.light(),
          home: ReleasedOrderDetailScreen(auth: auth, orderNo: '19PO-000392'),
        ),
      );
      await tester.pumpAndSettle();

      expect(requested, [
        '/api/v1/approvals/count',
        '/api/v1/released-orders/19PO-000392',
      ]);

      // Top bar: back, order number and the green Released badge.
      expect(find.text('Order 19PO-000392'), findsOneWidget);
      expect(find.text('Pending'), findsNothing);
      final badge = tester.widget<KiteBadge>(
        find.widgetWithText(KiteBadge, 'Released'),
      );
      expect(badge.tone, KiteTone.success);
      expect(find.byTooltip('Back'), findsOneWidget);

      // Header: vendor and the 2x2 summary grid.
      expect(find.text('Burayu Factory Fuel (Fantu )'), findsOneWidget);
      expect(find.text('2 lines'), findsOneWidget);
      expect(find.text('Order number'), findsOneWidget);
      expect(find.text('19PO-000392'), findsOneWidget);
      expect(find.text('Posting date'), findsOneWidget);
      expect(find.text('15 Dec 2026'), findsOneWidget);
      expect(find.text('Total amount'), findsOneWidget);
      expect(find.text('112.08 ETB'), findsNWidgets(2));
      expect(find.text('Approved on'), findsOneWidget);
      expect(find.text('15 Dec 2026, 11:37'), findsNWidgets(2));

      // Approved by section: every approver with their own timestamp.
      expect(find.text('Approved by'), findsOneWidget);
      expect(find.text('Approval workflow'), findsNothing);
      expect(find.textContaining('Requested by'), findsNothing);
      expect(find.text('supervisour'), findsOneWidget);
      expect(find.text('ceo'), findsOneWidget);
      expect(find.text('15 Dec 2026, 11:31'), findsOneWidget);
      expect(find.text('Approved'), findsNWidgets(2));

      // Item blocks: 3 equal quantity columns and 2 amount columns.
      expect(find.text('Item'), findsNWidgets(2));
      expect(find.text('Location'), findsNWidgets(2));
      expect(find.text('Qty'), findsNWidgets(2));
      expect(find.text('Qty received'), findsNWidgets(2));
      expect(find.text('Qty invoiced'), findsNWidgets(2));
      expect(find.text('Unit cost'), findsNWidgets(2));
      expect(find.text('Amount incl. VAT'), findsNWidgets(2));
      expect(find.text('Preform 20.8gm Blue'), findsOneWidget);
      expect(find.text('Preform 20.8gm Red'), findsOneWidget);
      expect(find.text('10-A-RM-W'), findsOneWidget);
      expect(find.text('20-B-SH-1'), findsOneWidget);
      expect(find.text('22'), findsOneWidget);
      expect(find.text('0'), findsNWidgets(2));
      expect(find.text('10'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('4.43 ETB'), findsOneWidget);
      expect(find.text('2.50 ETB'), findsOneWidget);
      expect(find.text('25.00 ETB'), findsOneWidget);

      // Read-only: no last purchase info and no approve/reject actions.
      expect(find.text('Last Purchase Information'), findsNothing);
      expect(find.text('Current unit price'), findsNothing);
      expect(find.text('Approve'), findsNothing);
      expect(find.text('Reject'), findsNothing);
    },
  );

  testWidgets('released order detail shows NAV errors and retries', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    var requests = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      requests++;
      if (requests == 1) {
        return _jsonResponse({
          'success': false,
          'message': 'Purchase Order not found or not authorized',
          'error_code': 'ORDER_NOT_FOUND',
        }, status: 404);
      }
      return _jsonResponse(_releasedDetailPayload);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: ReleasedOrderDetailScreen(auth: auth, orderNo: '19PO-000392'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Order 19PO-000392'), findsOneWidget);
    expect(
      find.text('Purchase Order not found or not authorized'),
      findsOneWidget,
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(requests, 2);
    expect(
      find.text('Purchase Order not found or not authorized'),
      findsNothing,
    );
    expect(find.text('Preform 20.8gm Blue'), findsOneWidget);
  });

  testWidgets('released tab shows an empty state when nothing awaits invoice', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    final client = MockClient((request) async {
      final path = request.url.path;
      if (path == '/api/v1/approvals/count') {
        return _approvalCountResponse();
      }
      if (path == '/api/v1/approvals') {
        return _jsonResponse({
          'success': true,
          'message': 'ok',
          'data': {'total': 0, 'orders': []},
        });
      }
      if (path == '/api/v1/released-orders/count') {
        return _jsonResponse({
          'success': true,
          'message': 'Released order count retrieved',
          'data': {'count': 0},
        });
      }
      if (path == '/api/v1/released-orders') {
        return _jsonResponse({
          'success': true,
          'message': 'No released Purchase Orders',
          'data': {'total': 0, 'orders': []},
        });
      }
      return http.Response('{}', 404);
    });
    final auth = AuthController(
      baseUrl: 'http://test',
      store: store,
      httpClient: client,
    );
    await auth.restore();

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: HomeShell(auth: auth, onToggleTheme: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Released Orders'));
    await tester.pumpAndSettle();

    expect(find.text('No pending orders'), findsNothing);
    expect(find.text('No released orders'), findsOneWidget);
    expect(
      find.text('There are no released Purchase Orders waiting for invoice.'),
      findsOneWidget,
    );
    expect(find.text('Nothing is waiting for invoice.'), findsOneWidget);
  });
}
