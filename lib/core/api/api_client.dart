import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_log.dart';
import 'api_exception.dart';
import 'models.dart';

/// Thin client for the Purchase Approval API.
///
/// Every response uses the backend envelope `{success, message, data}`.
/// Non-2xx responses become [ApiException]s with the backend message.
class ApiClient {
  ApiClient({
    required String baseUrl,
    String? token,
    String? company,
    http.Client? httpClient,
    this.onUnauthorized,
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       // ignore: prefer_initializing_formals
       _token = token,
       // ignore: prefer_initializing_formals
       _company = company,
       _http = httpClient ?? http.Client();

  final String _baseUrl;
  final String? _token;
  final String? _company;
  final http.Client _http;

  /// Called when an authenticated request is rejected with 401.
  final void Function()? onUnauthorized;

  static const Duration _timeout = Duration(seconds: 30);

  Uri _uri(String path) => Uri.parse('$_baseUrl/api/v1$path');

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
    if (_company != null && _company.isNotEmpty) 'X-Company': _company,
  };

  /// Companies served by the backend, used by the login selector.
  Future<List<CompanyInfo>> companies() async {
    final data = await _request('GET', '/companies');
    final raw = data['companies'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) CompanyInfo.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<SessionUser> login({
    required String username,
    required String password,
  }) async {
    final data = await _request(
      'POST',
      '/auth/login',
      body: {'username': username, 'password': password},
    );
    final token = data['access_token'];
    final identity = data['identity'];
    if (token is! String || token.isEmpty) {
      throw const ApiException('The server returned an unexpected response.');
    }
    final company = data['company'];
    return SessionUser(
      token: token,
      identity: identity is String ? identity : username,
      company: company is String && company.isNotEmpty ? company : 'ASKU',
    );
  }

  Future<void> logout() async {
    await _request('POST', '/auth/logout');
  }

  Future<int> pendingCount() async {
    final data = await _request('GET', '/approvals/count');
    final value = data['count'];
    return value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  }

  Future<List<PurchaseOrder>> pendingOrders() async {
    final data = await _request('GET', '/approvals');
    final raw = data['orders'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map) PurchaseOrder.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<PurchaseOrder> order(String orderNo) async {
    final data = await _request(
      'GET',
      '/approvals/${Uri.encodeComponent(orderNo)}',
    );
    return PurchaseOrder.fromJson(data);
  }

  Future<ApprovalHistory> orderHistory(String orderNo) async {
    final data = await _request(
      'GET',
      '/approvals/${Uri.encodeComponent(orderNo)}/history',
    );
    return ApprovalHistory.fromJson(data);
  }

  Future<ItemPurchaseHistory> lastPurchaseHistory(
    String orderNo,
    int lineIndex,
  ) async {
    final data = await _request(
      'GET',
      '/approvals/${Uri.encodeComponent(orderNo)}/lines/$lineIndex/last-purchase',
    );
    return ItemPurchaseHistory.fromJson(data);
  }

  Future<ApprovalResult> approve(String orderNo) async {
    final data = await _request(
      'POST',
      '/approvals/${Uri.encodeComponent(orderNo)}/approve',
    );
    return ApprovalResult.fromJson(data);
  }

  Future<ApprovalResult> reject(String orderNo) async {
    final data = await _request(
      'POST',
      '/approvals/${Uri.encodeComponent(orderNo)}/reject',
    );
    return ApprovalResult.fromJson(data);
  }

  Future<int> releasedCount() async {
    final data = await _request('GET', '/released-orders/count');
    final value = data['count'];
    return value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  }

  Future<List<ReleasedOrderSummary>> releasedOrders() async {
    final data = await _request('GET', '/released-orders');
    final raw = data['orders'];
    if (raw is! List) return const [];
    return [
      for (final item in raw)
        if (item is Map)
          ReleasedOrderSummary.fromJson(Map<String, dynamic>.from(item)),
    ];
  }

  Future<ReleasedOrder> releasedOrder(String orderNo) async {
    final data = await _request(
      'GET',
      '/released-orders/${Uri.encodeComponent(orderNo)}',
    );
    return ReleasedOrder.fromJson(data);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    http.Response response;
    try {
      final request = http.Request(method, _uri(path))
        ..headers.addAll(_headers);
      if (body != null) {
        request.body = jsonEncode(body);
      }
      final streamed = await _http.send(request).timeout(_timeout);
      response = await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException catch (error, stackTrace) {
      AppLog.warn('Request timed out: $method $path', error, stackTrace);
      throw const ApiException(
        'The server took too long to respond. Please try again.',
      );
    } catch (error, stackTrace) {
      if (error is ApiException) rethrow;
      AppLog.warn('Request failed: $method $path', error, stackTrace);
      throw const ApiException(
        'Cannot reach the server. Check your network connection and the '
        'server address.',
      );
    }

    Map<String, dynamic>? decoded;
    try {
      final text = utf8.decode(response.bodyBytes);
      final value = text.isEmpty ? null : jsonDecode(text);
      if (value is Map<String, dynamic>) decoded = value;
    } catch (error, stackTrace) {
      // Log only the error type: parser messages can include response data.
      AppLog.warn(
        'Could not decode server response: $method $path',
        error.runtimeType,
        stackTrace,
      );
      decoded = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (decoded == null || decoded['success'] == false) {
        throw ApiException(
          'The server returned an unexpected response.',
          statusCode: response.statusCode,
        );
      }
      final data = decoded['data'];
      if (data is Map<String, dynamic>) return data;
      throw ApiException(
        'The server returned an unexpected response.',
        statusCode: response.statusCode,
      );
    }

    final code = decoded?['error_code']?.toString();
    final message = decoded?['message']?.toString().trim();
    if (response.statusCode == 401 && code != 'INVALID_CREDENTIALS') {
      onUnauthorized?.call();
    }
    throw ApiException(
      message != null && message.isNotEmpty
          ? message
          : _statusMessage(response.statusCode),
      code: code,
      statusCode: response.statusCode,
    );
  }

  static String _statusMessage(int status) => switch (status) {
    400 => 'The request was rejected. Check the details and try again.',
    401 => 'Your session has expired. Please sign in again.',
    403 => 'You are not authorized to perform this action.',
    404 => 'The order was not found or is no longer pending.',
    409 => 'The service rejected this action.',
    422 => 'The request contained invalid data.',
    429 => 'Too many attempts. Please wait and try again.',
    500 => 'The server encountered an error.',
    502 || 503 || 504 => 'The Purchase Approval service is unavailable.',
    _ => 'The request failed (HTTP $status).',
  };
}
