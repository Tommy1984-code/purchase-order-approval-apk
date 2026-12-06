import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../api/api_client.dart';
import '../api/models.dart';
import 'token_store.dart';

enum AuthStatus { restoring, signedOut, signedIn }

/// Owns the session: login, logout, token restore, and 401 handling.
class AuthController extends ChangeNotifier {
  AuthController({
    required this.baseUrl,
    required this.store,
    http.Client? httpClient,
    // ignore: prefer_initializing_formals
  }) : _httpClient = httpClient;

  final String baseUrl;
  final TokenStore store;
  final http.Client? _httpClient;

  AuthStatus _status = AuthStatus.restoring;
  SessionUser? _user;
  ApiClient? _api;

  AuthStatus get status => _status;
  SessionUser? get user => _user;

  ApiClient get api {
    final client = _api;
    if (client == null) {
      throw StateError('No active session');
    }
    return client;
  }

  Future<void> restore() async {
    try {
      final saved = await store.read();
      if (saved == null) {
        _status = AuthStatus.signedOut;
      } else {
        _user = saved;
        _api = _clientFor(saved.token);
        _status = AuthStatus.signedIn;
      }
    } catch (_) {
      _status = AuthStatus.signedOut;
    }
    notifyListeners();
  }

  Future<void> signIn({
    required String username,
    required String password,
  }) async {
    final client = ApiClient(baseUrl: baseUrl, httpClient: _httpClient);
    final session = await client.login(username: username, password: password);
    await store.write(session);
    _user = session;
    _api = _clientFor(session.token);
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
    } catch (_) {
      // The token is being discarded anyway.
    }
    try {
      await store.clear();
    } catch (_) {
      // Nothing else to do if the keystore is unavailable.
    }
  }

  ApiClient _clientFor(String token) => ApiClient(
    baseUrl: baseUrl,
    token: token,
    httpClient: _httpClient,
    onUnauthorized: () => unawaited(_expire()),
  );

  Future<void> _expire() async {
    if (_status != AuthStatus.signedIn) return;
    _api = null;
    _user = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
    try {
      await store.clear();
    } catch (_) {
      // Ignore keystore failures while expiring.
    }
  }
}
