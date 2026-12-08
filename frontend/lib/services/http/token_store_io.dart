import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'token_store_base.dart';

RefreshTokenStore createRefreshTokenStore() => SecureRefreshTokenStore();

/// Android Keystore-backed storage (iOS: Keychain). A failure reads as "no token", so the user simply signs in again.
class SecureRefreshTokenStore implements RefreshTokenStore {
  static const _key = 'devlink.refresh_token';
  final FlutterSecureStorage _storage;

  SecureRefreshTokenStore([this._storage = const FlutterSecureStorage()]);

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String? token) async {
    try {
      if (token == null) {
        await _storage.delete(key: _key);
      } else {
        await _storage.write(key: _key, value: token);
      }
    } catch (_) {
      // Not stored: the next launch asks the user to sign in.
    }
  }
}
