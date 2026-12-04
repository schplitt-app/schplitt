import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/auth/auth_session.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_audience.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/receipt_files.dart';

/// No session (any more): the user has to sign in.
class SignedOutException implements Exception {
  const SignedOutException();
}

/// Who the offline store belongs to with [session] on [server]; `null`
/// without an ID token to tell users apart.
String? storeOwner(Uri server, AuthSession session) =>
    switch (session.subject) {
      final subject? => '$server ${session.issuer} $subject',
      null => null,
    };

/// The session read from the [TokenStore] at start; set in `main`.
final initialSessionProvider = Provider<AuthSession?>((ref) => null);

/// What time it is; tests set it.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// The signed-in user's session, or `null`.
final authControllerProvider = NotifierProvider<AuthController, AuthSession?>(
  AuthController.new,
);

class AuthController extends Notifier<AuthSession?> {
  /// Access tokens this close to expiring are refreshed before use.
  static const refreshMargin = Duration(seconds: 30);

  Future<String>? _refreshing;

  @override
  AuthSession? build() => ref.watch(initialSessionProvider);

  /// Signs in at the provider the chosen server names. Throws
  /// [ForeignSignInException] if the provider's token is meant for
  /// another server; the app then forgets it unused.
  Future<void> signIn() async {
    final server = ref.read(serverUrlProvider);
    if (server == null) throw StateError('no server chosen');
    final config = await ref.read(authConfigClientProvider).fetch(server);
    final session = await ref
        .read(authenticatorProvider)
        .signIn(config, server);
    if (!isMeantFor(session.accessToken, server)) {
      throw const ForeignSignInException();
    }
    // Someone else's offline data goes; the same user's unpushed changes
    // stay. Without an ID token nobody can tell, so it goes too.
    final cleared = await ref
        .read(databaseProvider)
        .claimFor(storeOwner(server, session) ?? newId());
    if (cleared) await _clearReceiptFiles();
    await ref.read(tokenStoreProvider).write(session);
    state = session;
  }

  /// A valid access token, refreshed if it is about to expire or if
  /// [force]d (after the server answered 401).
  ///
  /// Throws [SignedOutException] if there is no session or the provider
  /// ended it; other errors mean the provider could not be reached.
  Future<String> accessToken({bool force = false}) {
    final session = state;
    if (session == null) return Future.error(const SignedOutException());
    final now = ref.read(clockProvider)();
    if (!force && !session.expiresWithin(refreshMargin, now)) {
      return Future.value(session.accessToken);
    }
    // Requests that need a token meanwhile wait for the same refresh.
    return _refreshing ??= _refresh(session).whenComplete(() {
      _refreshing = null;
    });
  }

  Future<String> _refresh(AuthSession session) async {
    final AuthSession fresh;
    try {
      fresh = await ref.read(authenticatorProvider).refresh(session);
    } on SessionEndedException {
      await forget();
      throw const SignedOutException();
    }
    // The server URL changed under the session, or the provider now
    // issues tokens for someone else: they must not reach the server.
    final server = ref.read(serverUrlProvider);
    if (server == null || !isMeantFor(fresh.accessToken, server)) {
      await forget();
      throw const SignedOutException();
    }
    // Signed out, or signed in anew, while the refresh ran: the result
    // belongs to a session that is gone.
    if (!identical(state, session)) {
      final current = state;
      if (current == null) throw const SignedOutException();
      return current.accessToken;
    }
    await ref.read(tokenStoreProvider).write(fresh);
    state = fresh;
    return fresh.accessToken;
  }

  /// Signs out here and at the provider, and empties the offline store,
  /// unpushed changes included. Returns whether the provider revoked the
  /// session; the app forgets it either way.
  Future<bool> signOut() async {
    final session = state;
    if (session == null) return true;
    // While the session can still delete the device on the server.
    await ref.read(deviceRegistrationProvider).unregister();
    await forget();
    await ref.read(databaseProvider).clear();
    await _clearReceiptFiles();
    return await ref.read(authenticatorProvider).signOut(session);
  }

  /// After the server deleted the account (ADR 0004): forgets the
  /// session and empties the offline store; the server deleted the device
  /// with the account. If the account at the provider stays,
  /// [signOutAtProvider] ends the session there too, so that signing in
  /// again asks who signs in instead of creating a new, empty account.
  Future<void> accountDeleted({required bool signOutAtProvider}) async {
    final session = state;
    await forget();
    await ref.read(databaseProvider).clear();
    await _clearReceiptFiles();
    if (signOutAtProvider && session != null) {
      await ref.read(authenticatorProvider).signOut(session);
    }
  }

  /// Deletes the receipt files of the server's groups; those of local
  /// groups stay with them.
  Future<void> _clearReceiptFiles() async {
    final keep = await ref.read(databaseProvider).localUploadIds();
    await ref.read(receiptFilesProvider).clear(keep: keep);
  }

  /// Forgets the session without asking the provider, e.g. when the server
  /// no longer accepts its tokens. The offline store stays, so the
  /// user's unpushed changes survive signing in again.
  Future<void> forget() async {
    state = null;
    await ref.read(tokenStoreProvider).delete();
    await ref.read(deviceRegistrationProvider).forget();
  }
}
