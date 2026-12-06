import 'dart:convert';

import 'package:abg_purchase_approval/core/api/models.dart';
import 'package:abg_purchase_approval/core/auth/auth_controller.dart';
import 'package:abg_purchase_approval/core/auth/token_store.dart';
import 'package:abg_purchase_approval/core/theme/app_theme.dart';
import 'package:abg_purchase_approval/screens/home_shell.dart';
import 'package:abg_purchase_approval/screens/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kite_ui/kite_ui.dart';
import 'package:kite_ui/shadcn.dart';

class _MemoryTokenStore implements TokenStore {
  SessionUser? _user;

  @override
  Future<void> clear() async => _user = null;

  @override
  Future<SessionUser?> read() async => _user;

  @override
  Future<void> write(SessionUser user) async => _user = user;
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
            'amount_including_vat': 500.0,
          },
          {
            'item_no': '20000',
            'description': 'Ink',
            'quantity': 5,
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
            'amount_including_vat': 320.0,
          },
        ],
      },
    ],
  },
};

void main() {
  testWidgets('login shows only username and password', (tester) async {
    final auth = AuthController(
      baseUrl: 'http://localhost:8010',
      store: _MemoryTokenStore(),
    );

    await tester.pumpWidget(
      ShadApp(
        theme: AbgTheme.light(),
        home: LoginScreen(auth: auth),
      ),
    );

    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.widgetWithText(KiteButton, 'Sign in'), findsOneWidget);
    expect(find.text('Domain'), findsNothing);
    expect(find.text('Create account'), findsNothing);
    expect(find.text('Forgot password'), findsNothing);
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
}
