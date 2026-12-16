import 'dart:convert';

import 'package:abg_purchase_approval/core/api/models.dart';
import 'package:abg_purchase_approval/core/auth/auth_controller.dart';
import 'package:abg_purchase_approval/core/auth/token_store.dart';
import 'package:abg_purchase_approval/core/orders_refresh.dart';
import 'package:abg_purchase_approval/core/theme/app_theme.dart';
import 'package:abg_purchase_approval/screens/home_shell.dart';
import 'package:abg_purchase_approval/screens/login_screen.dart';
import 'package:abg_purchase_approval/screens/order_detail_screen.dart';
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
  'data': {
    'order_no': 'PO-1001',
    'line_index': 2,
    'previous_purchase': null,
  },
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

  testWidgets('dashboard and orders render real pending orders', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/approvals') {
        return http.Response(
          jsonEncode(_ordersPayload),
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

    expect(requested, contains('/api/v1/approvals/PO-1001/lines/1/last-purchase'));
    expect(requested, contains('/api/v1/approvals/PO-1001/lines/2/last-purchase'));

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

  testWidgets('dashboard refresh reloads both tabs with one request each', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    var orderRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/approvals') {
        orderRequests++;
        return http.Response(
          jsonEncode(_ordersPayload),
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
        home: HomeShell(auth: auth, onToggleTheme: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    // The dashboard and the orders list each load once when the shell opens.
    expect(orderRequests, 2);
    expect(find.byTooltip('Refresh'), findsOneWidget);
    expect(
      find.byTooltip('Refresh', skipOffstage: false),
      findsNWidgets(2),
    );

    await tester.tap(find.byTooltip('Refresh'));
    await tester.pumpAndSettle();

    // One tap reloads the dashboard and the orders list, with no duplicates.
    expect(orderRequests, 4);
    expect(find.text('Overview'), findsOneWidget);
  });

  testWidgets('dashboard can pull to refresh, even with no pending orders', (
    tester,
  ) async {
    final store = _MemoryTokenStore();
    await store.write(
      const SessionUser(token: 'token', identity: r'EXAMPLE\jdoe'),
    );
    var orderRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path == '/api/v1/approvals') {
        orderRequests++;
        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'ok',
            'data': {'total': 0, 'orders': []},
          }),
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
        home: HomeShell(auth: auth, onToggleTheme: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(orderRequests, 2);
    expect(find.byType(RefreshIndicator), findsOneWidget);
    expect(
      find.byType(RefreshIndicator, skipOffstage: false),
      findsNWidgets(2),
    );
    expect(find.byTooltip('Refresh'), findsOneWidget);
    expect(
      find.byTooltip('Refresh', skipOffstage: false),
      findsNWidgets(2),
    );
    expect(find.text('No pending orders'), findsWidgets);

    final dashboardList = find.descendant(
      of: find.byType(RefreshIndicator).first,
      matching: find.byType(SingleChildScrollView),
    );
    expect(dashboardList, findsOneWidget);

    await tester.fling(dashboardList, const Offset(0, 320), 1000);
    await tester.pumpAndSettle();

    // The dashboard and the orders list both reloaded.
    expect(orderRequests, 4);
  });
}
