import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../api/models.dart';

abstract class TokenStore {
  Future<SessionUser?> read();
  Future<void> write(SessionUser user);
  Future<void> clear();

  /// Company used last time the user signed in. Survives sign-out.
  Future<String?> readPreferredCompany();
}

/// Persists the bearer token in the platform keystore.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              encryptedSharedPreferences: true,
              resetOnError: true,
            ),
          );

  final FlutterSecureStorage _storage;

  static const String _tokenKey = 'abg_access_token';
  static const String _identityKey = 'abg_identity';
  static const String _companyKey = 'abg_company';
  static const String _preferredCompanyKey = 'abg_last_company';

  @override
  Future<SessionUser?> read() async {
    final token = await _storage.read(key: _tokenKey);
    final identity = await _storage.read(key: _identityKey);
    if (token == null || token.isEmpty || identity == null) return null;
    final company = await _storage.read(key: _companyKey);
    return SessionUser(
      token: token,
      identity: identity,
      company: company == null || company.isEmpty ? 'ASKU' : company,
    );
  }

  @override
  Future<void> write(SessionUser user) async {
    await _storage.write(key: _tokenKey, value: user.token);
    await _storage.write(key: _identityKey, value: user.identity);
    await _storage.write(key: _companyKey, value: user.company);
    await _storage.write(key: _preferredCompanyKey, value: user.company);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _identityKey);
    await _storage.delete(key: _companyKey);
    // _preferredCompanyKey is deliberately kept so the next login preselects
    // the company that was used last.
  }

  @override
  Future<String?> readPreferredCompany() async {
    final company = await _storage.read(key: _preferredCompanyKey);
    if (company == null || company.isEmpty) return null;
    return company;
  }
}
