import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/models.dart';

abstract class TokenStore {
  Future<SessionUser?> read();
  Future<void> write(SessionUser user);
  Future<void> clear();
}

/// Persists the bearer token in the platform keystore.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'abg_access_token';
  static const String _identityKey = 'abg_identity';

  @override
  Future<SessionUser?> read() async {
    final token = await _storage.read(key: _tokenKey);
    final identity = await _storage.read(key: _identityKey);
    if (token == null || token.isEmpty || identity == null) return null;
    return SessionUser(token: token, identity: identity);
  }

  @override
  Future<void> write(SessionUser user) async {
    await _storage.write(key: _tokenKey, value: user.token);
    await _storage.write(key: _identityKey, value: user.identity);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _identityKey);
  }
}
