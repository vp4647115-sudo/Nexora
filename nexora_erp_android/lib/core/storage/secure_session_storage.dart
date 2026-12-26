import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores session tokens and non-sensitive identifiers securely on Android Keystore.
/// Never stores plaintext passwords.
class SecureSessionStorage {
  SecureSessionStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(aOptions: AndroidOptions());

  final FlutterSecureStorage _storage;

  static const _kSessionToken = 'nx_session_token';
  static const _kLastDenId = 'nx_last_den_id';
  static const _kApiBaseUrl = 'nx_api_base_url';

  Future<String?> getSessionToken() => _storage.read(key: _kSessionToken);

  Future<void> setSessionToken(String? token) async {
    if (token == null || token.isEmpty) {
      await _storage.delete(key: _kSessionToken);
    } else {
      await _storage.write(key: _kSessionToken, value: token);
    }
  }

  Future<String?> getLastDenId() => _storage.read(key: _kLastDenId);

  Future<void> setLastDenId(String? denId) async {
    if (denId == null || denId.isEmpty) {
      await _storage.delete(key: _kLastDenId);
    } else {
      await _storage.write(key: _kLastDenId, value: denId);
    }
  }

  Future<String?> getApiBaseUrl() => _storage.read(key: _kApiBaseUrl);

  Future<void> setApiBaseUrl(String? url) async {
    if (url == null || url.trim().isEmpty) {
      await _storage.delete(key: _kApiBaseUrl);
    } else {
      await _storage.write(key: _kApiBaseUrl, value: url.trim());
    }
  }

  Future<void> clearSession() async {
    await _storage.delete(key: _kSessionToken);
  }
}
