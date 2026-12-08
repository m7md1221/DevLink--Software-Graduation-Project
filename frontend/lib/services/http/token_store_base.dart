/// Where the app keeps its refresh token between launches (P17). The web app keeps none: the browser holds it in an
/// HttpOnly cookie. The mobile app gets it in the response body and keeps it in the platform's secure storage.
abstract class RefreshTokenStore {
  Future<String?> read();

  /// Stores [token], or deletes the stored one when it is null.
  Future<void> write(String? token);
}

/// Keeps nothing (web, and tests that do not care).
class NoRefreshTokenStore implements RefreshTokenStore {
  const NoRefreshTokenStore();

  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String? token) async {}
}

/// In memory only, for tests.
class MemoryRefreshTokenStore implements RefreshTokenStore {
  String? token;
  MemoryRefreshTokenStore([this.token]);

  @override
  Future<String?> read() async => token;

  @override
  Future<void> write(String? value) async => token = value;
}
