import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../api/api_client.dart';
import '../api/api_exception.dart';
import '../api/models.dart';
import '../app_log.dart';
import 'token_store.dart';

enum AuthStatus { restoring, signedOut, signedIn }

/// Owns the session: login, logout, token restore, and 401 handling.
///
/// It also owns the single [http.Client] used for every request (companies,
/// login, orders, approvals…), so no call leaks a new unclosed client.
class AuthController extends ChangeNotifier {
  AuthController({
    required this.baseUrl,
    required this.store,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client(),
       _ownsHttpClient = httpClient == null;

  final String baseUrl;
  final TokenStore store;
  final http.Client _httpClient;
  final bool _ownsHttpClient;

  AuthStatus _status = AuthStatus.restoring;
  SessionUser? _user;
  ApiClient? _api;
  String? _preferredCompany;

  AuthStatus get status => _status;
  SessionUser? get user => _user;

  /// Company used at the last successful login; preselected after sign-out.
  String? get preferredCompany => _preferredCompany ?? _user?.company;

  ApiClient get api {
    final client = _api;
    if (client == null) {
      throw StateError('No active session');
    }
    return client;
  }

  Future<void> restore() async {
    try {
      _preferredCompany = await store.readPreferredCompany();
    } catch (error, stackTrace) {
      AppLog.warn('Could not read the preferred company', error, stackTrace);
      _preferredCompany = null;
    }

    SessionUser? saved;
    try {
      saved = await store.read();
    } catch (error, stackTrace) {
      AppLog.warn('Could not read the saved session', error, stackTrace);
      saved = null;
    }
    if (saved == null) {
      _status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }

    // A saved token is only shown as signed-in after the server accepts it.
    final client = _clientFor(saved.token, saved.company);
    try {
      await client.pendingCount();
      _user = saved;
      _preferredCompany = saved.company;
      _api = client;
      _status = AuthStatus.signedIn;
    } on ApiException catch (error, stackTrace) {
      if (error.statusCode == 401) {
        AppLog.warn('Saved session was rejected by the server', error, stackTrace);
        await _clearSavedSession();
      } else {
        AppLog.warn('Could not verify the saved session', error, stackTrace);
      }
      _user = null;
      _api = null;
      _status = AuthStatus.signedOut;
    } catch (error, stackTrace) {
      AppLog.warn('Could not verify the saved session', error, stackTrace);
      _user = null;
      _api = null;
      _status = AuthStatus.signedOut;
    }
    notifyListeners();
  }

  Future<void> _clearSavedSession() async {
    try {
      await store.clear();
    } catch (error, stackTrace) {
      AppLog.warn('Could not clear the saved session', error, stackTrace);
    }
  }

  /// Companies offered on the login screen, or null when the backend cannot
  /// be reached. The login screen keeps its current list on failure instead of
  /// downgrading it to the ASKU-only fallback.
  Future<List<CompanyInfo>?> loadCompanies() async {
    try {
      final client = ApiClient(baseUrl: baseUrl, httpClient: _httpClient);
      final companies = await client.companies();
      if (companies.isNotEmpty) return companies;
    } catch (error, stackTrace) {
      AppLog.warn('Loading companies failed', error, stackTrace);
    }
    return null;
  }

  Future<void> signIn({
    required String username,
    required String password,
    required String company,
  }) async {
    final client = ApiClient(
      baseUrl: baseUrl,
      company: company,
      httpClient: _httpClient,
    );
    final session = await client.login(username: username, password: password);
    await store.write(session);
    _user = session;
    _preferredCompany = session.company;
    _api = _clientFor(session.token, session.company);
    _status = AuthStatus.signedIn;
    notifyListeners();
  }

  Future<void> signOut() async {
    final client = _api;
    _api = null;
    _user = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
    try {
      await client?.logout();
    } catch (error, stackTrace) {
      // The token is being discarded anyway.
      AppLog.warn('Server logout failed', error, stackTrace);
    }
    try {
      await store.clear();
    } catch (error, stackTrace) {
      // Nothing else to do if the keystore is unavailable.
      AppLog.warn('Could not clear the saved session', error, stackTrace);
    }
  }

  ApiClient _clientFor(String token, String company) => ApiClient(
    baseUrl: baseUrl,
    token: token,
    company: company,
    httpClient: _httpClient,
    onUnauthorized: () => unawaited(_expire()),
  );

  Future<void> _expire() async {
    if (_status != AuthStatus.signedIn) return;
    _api = null;
    _user = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
    // Ignore keystore failures while expiring.
    await _clearSavedSession();
  }

  @override
  void dispose() {
    if (_ownsHttpClient) _httpClient.close();
    super.dispose();
  }
}
