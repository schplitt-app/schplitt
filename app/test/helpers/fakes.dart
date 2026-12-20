import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/auth_session.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_store.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/receipt_files.dart';
import 'package:schplitt_api/schplitt_api.dart';

class InMemoryServerUrlStore implements ServerUrlStore {
  InMemoryServerUrlStore([this.url]);

  Uri? url;

  @override
  Uri? read() => url;

  @override
  Future<void> write(Uri? url) async => this.url = url;
}

class InMemoryTokenStore implements TokenStore {
  InMemoryTokenStore([this.session]);

  AuthSession? session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> write(AuthSession session) async => this.session = session;

  @override
  Future<void> delete() async => session = null;
}

/// The server the tests talk to unless they choose another.
final Uri testServer = Uri.parse('https://schplitt.example');

/// An unsigned access token named [name] for [audience] (ADR 0002); the
/// app only reads `aud` from it.
String accessTokenFor(String name, {Object? audience}) {
  String part(Map<String, Object?> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final payload = part({'jti': name, 'aud': audience ?? '$testServer'});
  return '${part({'alg': 'none'})}.$payload.signature';
}

AuthSession sessionExpiringAt(
  DateTime expiresAt, {
  String token = 'old',
  String idToken = 'id',
}) => AuthSession(
  issuer: 'https://auth.example/realms/schplitt',
  clientId: 'schplitt-app',
  accessToken: token,
  accessTokenExpiresAt: expiresAt,
  refreshToken: 'refresh',
  idToken: idToken,
);

/// An unsigned ID token for [subject], who signs in with [username].
String idTokenFor(String subject, {String? username}) {
  String part(Map<String, Object?> json) =>
      base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  final claims = part({'sub': subject, 'preferred_username': ?username});
  return '${part({'alg': 'none'})}.$claims.signature';
}

/// Answers refreshes with numbered tokens, or with [refreshError].
class FakeAuthenticator implements Authenticator {
  int refreshes = 0;
  int signOuts = 0;

  /// Whose ID token signing in brings.
  String subject = 'alice';
  Exception? refreshError;

  /// Who the access tokens are for (`aud`).
  Object audience = testServer.toString();

  /// Thrown by signing in instead, e.g. a cancelled sign-in.
  Exception? signInError;
  bool revokes = true;

  @override
  Future<AuthSession> signIn(AuthConfigResponse config, Uri server) async {
    if (signInError case final error?) throw error;
    return sessionExpiringAt(
      DateTime.utc(2100),
      token: accessTokenFor('signed-in', audience: audience),
      idToken: idTokenFor(subject),
    );
  }

  /// The parameters of each request to change the account.
  final accountRequests = <Map<String, String>>[];
  Exception? accountError;

  @override
  Future<void> changeAccount(
    AuthSession session,
    Map<String, String> parameters,
  ) async {
    accountRequests.add(parameters);
    if (accountError case final error?) throw error;
  }

  @override
  Future<void> deleteCredential(
    AuthSession session,
    Map<String, String> parameters,
  ) => changeAccount(session, parameters);

  @override
  Future<String> signInAgain(
    AuthSession session,
    Map<String, String> parameters, {
    required AuthConfigResponse config,
    required Uri server,
  }) async {
    await changeAccount(session, parameters);
    return 'fresh-token';
  }

  int browserSignOuts = 0;

  @override
  Future<void> signOutOfBrowser(AuthSession session) async => browserSignOuts++;

  @override
  Future<AuthSession> refresh(AuthSession session) async {
    refreshes++;
    // Let concurrent callers queue up behind this refresh.
    await Future<void>.delayed(Duration.zero);
    if (refreshError case final error?) throw error;
    return sessionExpiringAt(
      DateTime.utc(2100),
      token: accessTokenFor('fresh-$refreshes', audience: audience),
    );
  }

  @override
  Future<bool> signOut(AuthSession session) async {
    signOuts++;
    return revokes;
  }
}

/// Receipt files in directories that do not exist: nothing to clear, and
/// no platform channel for the app's directories.
ReceiptFiles noReceiptFiles() => ReceiptFiles(
  uploads: () async => Directory('${Directory.systemTemp.path}/no-uploads'),
  cache: () async => Directory('${Directory.systemTemp.path}/no-cache'),
);

/// Someone signed in, for pages that show the server's groups only then
/// (ADR 0007).
Override get signedIn => initialSessionProvider.overrideWithValue(
  sessionExpiringAt(DateTime.utc(2100)),
);
