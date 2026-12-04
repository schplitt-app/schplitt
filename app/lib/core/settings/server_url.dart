import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the server's address between starts.
abstract interface class ServerUrlStore {
  Uri? read();
  Future<void> write(Uri? url);
}

/// [ServerUrlStore] in shared preferences; the address is no secret.
class PreferencesServerUrlStore implements ServerUrlStore {
  PreferencesServerUrlStore(this._preferences);

  static const key = 'server_url';

  final SharedPreferencesWithCache _preferences;

  @override
  Uri? read() {
    final value = _preferences.getString(key);
    return value == null ? null : Uri.tryParse(value);
  }

  @override
  Future<void> write(Uri? url) => url == null
      ? _preferences.remove(key)
      : _preferences.setString(key, url.toString());
}

/// Set in `main` (and in tests).
final serverUrlStoreProvider = Provider<ServerUrlStore>(
  (ref) => throw UnimplementedError('override serverUrlStoreProvider'),
);

/// The server the app talks to; `null` until the user chose one.
final serverUrlProvider = NotifierProvider<ServerUrlController, Uri?>(
  ServerUrlController.new,
);

class ServerUrlController extends Notifier<Uri?> {
  @override
  Uri? build() => ref.watch(serverUrlStoreProvider).read();

  Future<void> set(Uri? url) async {
    await ref.read(serverUrlStoreProvider).write(url);
    state = url;
  }
}
