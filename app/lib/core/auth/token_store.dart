import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:schplitt/core/auth/auth_session.dart';

/// Keeps the [AuthSession] between starts.
abstract interface class TokenStore {
  Future<AuthSession?> read();
  Future<void> write(AuthSession session);
  Future<void> delete();
}

/// [TokenStore] in the Android Keystore or the iOS Keychain.
class SecureTokenStore implements TokenStore {
  const SecureTokenStore(this._storage);

  static const _key = 'auth_session';

  final FlutterSecureStorage _storage;

  @override
  Future<AuthSession?> read() async {
    try {
      final value = await _storage.read(key: _key);
      return value == null ? null : AuthSession.fromJson(value);
    } on PlatformException {
      // The key is gone, e.g. after restoring a backup onto another
      // device: the user signs in again.
      await delete();
      return null;
    } on FormatException {
      await delete();
      return null;
    }
  }

  @override
  Future<void> write(AuthSession session) =>
      _storage.write(key: _key, value: session.toJson());

  @override
  Future<void> delete() async {
    try {
      await _storage.delete(key: _key);
    } on PlatformException {
      // Nothing readable is left either way.
    }
  }
}

/// Set in `main` (and in tests).
final tokenStoreProvider = Provider<TokenStore>(
  (ref) => throw UnimplementedError('override tokenStoreProvider'),
);
