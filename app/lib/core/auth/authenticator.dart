import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/auth/auth_session.dart';
import 'package:schplitt/core/auth/token_audience.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Where the provider sends the browser back to the app. The identity
/// provider must allow it for the app's client
/// (`deploy/examples/keycloak/config/realm-schplitt.yaml`). With a host, which some
/// providers require (ADR 0002).
const redirectUrl = 'de.schepel.schplitt://oauth';

/// The provider's discovery document; issuers may end with a slash.
Uri discoveryUrl(String issuer) => Uri.parse(
  '${issuer.endsWith('/') ? issuer.substring(0, issuer.length - 1) : issuer}'
  '/.well-known/openid-configuration',
);

/// The user closed the sign-in page.
class SignInCancelledException implements Exception {
  const SignInCancelledException();
}

/// Signing in did not work; [unavailable] if the provider could not be
/// reached.
class SignInFailedException implements Exception {
  const SignInFailedException({required this.unavailable});

  final bool unavailable;
}

/// The change went to another account: the browser was signed in to the
/// provider with it.
class OtherAccountException implements Exception {
  const OtherAccountException();
}

/// The provider no longer accepts the refresh token: the user has to sign
/// in again.
class SessionEndedException implements Exception {
  const SessionEndedException();
}

/// Talks to the OIDC provider: authorization code flow with PKCE in the
/// system browser (ADR 0002).
abstract interface class Authenticator {
  /// Signs in for [server]. Throws [SignInCancelledException] or
  /// [SignInFailedException].
  Future<AuthSession> signIn(AuthConfigResponse config, Uri server);

  /// Sends the user to the provider of [session] to change something about
  /// their account, such as adding a passkey, with the server's
  /// [parameters] for it (e.g. `addPasskeyParameters`). Leaves [session]
  /// as it is. Throws [SignInCancelledException], [OtherAccountException]
  /// or [SignInFailedException].
  Future<void> changeAccount(
    AuthSession session,
    Map<String, String> parameters,
  );

  /// Sends the user to the provider of [session] to delete a passkey or an
  /// authenticator app, with its [parameters] (`deletionParameters`); the
  /// provider asks first. Throws [SignInCancelledException] or
  /// [SignInFailedException].
  Future<void> deleteCredential(
    AuthSession session,
    Map<String, String> parameters,
  );

  /// Has the provider of [session] ask who the user is, unless they just
  /// signed in there, with the server's [parameters] for it. Returns an
  /// access token for [server] that tells so, requested like the one of
  /// [signIn]; [session] stays as it is. Throws
  /// [SignInCancelledException], [OtherAccountException],
  /// [SignInFailedException] or [ForeignSignInException].
  Future<String> signInAgain(
    AuthSession session,
    Map<String, String> parameters, {
    required AuthConfigResponse config,
    required Uri server,
  });

  /// Opens the page where the provider of [session] signs the browser out,
  /// with whichever account; [session] itself stays. Never throws.
  Future<void> signOutOfBrowser(AuthSession session);

  /// New tokens for [session]. Throws [SessionEndedException] if the
  /// provider refuses; other errors mean it could not be asked.
  Future<AuthSession> refresh(AuthSession session);

  /// Revokes the refresh token and ends the provider's session in the
  /// browser. Returns whether the token was revoked; never throws.
  Future<bool> signOut(AuthSession session);
}

class AppAuthAuthenticator implements Authenticator {
  AppAuthAuthenticator({
    required this._appAuth,
    required this._dio,
    required bool allowInsecureConnections,
  }) : _allowInsecure = allowInsecureConnections;

  final FlutterAppAuth _appAuth;
  final Dio _dio;

  /// Development builds reach a provider on the computer over HTTP
  /// (Android only; iOS always needs HTTPS).
  final bool _allowInsecure;

  @override
  Future<AuthSession> signIn(AuthConfigResponse config, Uri server) async {
    try {
      final response = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          config.clientId,
          redirectUrl,
          issuer: config.issuer,
          scopes: config.scopes.toList(),
          additionalParameters: switch (_resource(config, server)) {
            final resource when resource.isEmpty => null,
            final resource => resource,
          },
          allowInsecureConnections: _allowInsecure,
        ),
      );
      final accessToken = response.accessToken;
      if (accessToken == null) {
        throw const SignInFailedException(unavailable: false);
      }
      return AuthSession(
        issuer: config.issuer,
        clientId: config.clientId,
        accessToken: accessToken,
        accessTokenExpiresAt: _expiry(response.accessTokenExpirationDateTime),
        refreshToken: response.refreshToken,
        idToken: response.idToken,
      );
    } on FlutterAppAuthUserCancelledException {
      throw const SignInCancelledException();
    } on FlutterAppAuthPlatformException catch (error) {
      throw SignInFailedException(
        unavailable: _isNetworkError(error.platformErrorDetails),
      );
    }
  }

  @override
  Future<void> changeAccount(
    AuthSession session,
    Map<String, String> parameters,
  ) async {
    // The tokens only tell whose account it was: the browser may be signed
    // in with another, which must not replace the session.
    _compare(session, await _change(session, parameters));
  }

  @override
  Future<void> deleteCredential(
    AuthSession session,
    Map<String, String> parameters,
  ) async {
    // The provider deletes only what belongs to whoever is signed in there.
    await _change(session, parameters);
  }

  @override
  Future<String> signInAgain(
    AuthSession session,
    Map<String, String> parameters, {
    required AuthConfigResponse config,
    required Uri server,
  }) async {
    final response = await _openWith(
      session,
      {...parameters, ..._resource(config, server)},
      // A single token, so nothing that outlives it.
      scopes: [
        for (final scope in config.scopes)
          if (scope != 'offline_access') scope,
      ],
    );
    _compare(session, response);
    final token = response.accessToken;
    if (token == null) throw const SignInFailedException(unavailable: false);
    if (!isMeantFor(token, server)) throw const ForeignSignInException();
    return token;
  }

  /// RFC 8707: the server as the app knows it, never as the server says,
  /// so a hostile server cannot ask for another's (ADR 0002).
  static Map<String, String> _resource(AuthConfigResponse config, Uri server) =>
      config.resourceIndicator ? {'resource': server.origin} : const {};

  /// Throws unless it was the user of [session] who signed in.
  static void _compare(
    AuthSession session,
    AuthorizationTokenResponse response,
  ) {
    final subject = subjectOf(response.idToken);
    if (subject == null) throw const SignInFailedException(unavailable: false);
    if (subject != session.subject) throw const OtherAccountException();
  }

  /// Has the provider do what [parameters] ask for; returns the tokens of
  /// whoever was signed in there.
  Future<AuthorizationTokenResponse> _change(
    AuthSession session,
    Map<String, String> parameters,
  ) async {
    final response = await _openWith(session, parameters);
    // Keycloak says how it went.
    return switch (response
        .authorizationAdditionalParameters?['kc_action_status']) {
      'success' => response,
      'cancelled' => throw const SignInCancelledException(),
      _ => throw const SignInFailedException(unavailable: false),
    };
  }

  /// Opens the provider's page with [parameters] in the request.
  Future<AuthorizationTokenResponse> _openWith(
    AuthSession session,
    Map<String, String> parameters, {
    List<String> scopes = const ['openid'],
  }) async {
    try {
      return await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          session.clientId,
          redirectUrl,
          issuer: session.issuer,
          scopes: scopes,
          // Signing in with offline_access leaves no session in the
          // browser at Keycloak, so it asks the user to sign in again.
          loginHint: session.loginHint,
          additionalParameters: {...parameters},
          allowInsecureConnections: _allowInsecure,
        ),
      );
    } on FlutterAppAuthUserCancelledException {
      throw const SignInCancelledException();
    } on FlutterAppAuthPlatformException catch (error) {
      throw SignInFailedException(
        unavailable: _isNetworkError(error.platformErrorDetails),
      );
    }
  }

  @override
  Future<void> signOutOfBrowser(AuthSession session) async {
    try {
      // Without an ID token the provider asks and then stays on its page,
      // so this ends with the user closing it.
      await _appAuth.endSession(
        EndSessionRequest(
          issuer: session.issuer,
          allowInsecureConnections: _allowInsecure,
        ),
      );
    } on Exception {
      // Closed, or the provider has no such page.
    }
  }

  @override
  Future<AuthSession> refresh(AuthSession session) async {
    final refreshToken = session.refreshToken;
    if (refreshToken == null) throw const SessionEndedException();
    try {
      final response = await _appAuth.token(
        TokenRequest(
          session.clientId,
          redirectUrl,
          issuer: session.issuer,
          refreshToken: refreshToken,
          allowInsecureConnections: _allowInsecure,
        ),
      );
      final accessToken = response.accessToken;
      if (accessToken == null) throw const SessionEndedException();
      return AuthSession(
        issuer: session.issuer,
        clientId: session.clientId,
        accessToken: accessToken,
        accessTokenExpiresAt: _expiry(response.accessTokenExpirationDateTime),
        // Providers may keep the refresh token and send none.
        refreshToken: response.refreshToken ?? refreshToken,
        idToken: response.idToken ?? session.idToken,
      );
    } on FlutterAppAuthPlatformException catch (error) {
      final oauthError = error.platformErrorDetails.error;
      if (oauthError == FlutterAppAuthOAuthError.invalidGrant ||
          oauthError == FlutterAppAuthOAuthError.invalidClient) {
        throw const SessionEndedException();
      }
      rethrow;
    }
  }

  @override
  Future<bool> signOut(AuthSession session) async {
    final revoked = await _revoke(session);
    try {
      await _appAuth.endSession(
        EndSessionRequest(
          idTokenHint: session.idToken,
          postLogoutRedirectUrl: session.idToken == null ? null : redirectUrl,
          issuer: session.issuer,
          allowInsecureConnections: _allowInsecure,
        ),
      );
    } on Exception {
      // Closing the browser page or a provider without end_session only
      // leaves the browser signed in; the next sign-in may skip the
      // password.
    }
    return revoked;
  }

  /// Revokes the refresh token (RFC 7009), which ends an offline session
  /// that signing out in the browser would leave alone.
  Future<bool> _revoke(AuthSession session) async {
    final refreshToken = session.refreshToken;
    if (refreshToken == null) return true;
    try {
      final discovery = await _dio.getUri<Map<String, dynamic>>(
        discoveryUrl(session.issuer),
      );
      final endpoint = discovery.data?['revocation_endpoint'];
      if (endpoint is! String) return false;
      await _dio.post<void>(
        endpoint,
        data: {
          'token': refreshToken,
          'token_type_hint': 'refresh_token',
          'client_id': session.clientId,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return true;
    } on DioException {
      return false;
    }
  }

  /// Without an expiry, the token is assumed to last five minutes; a 401
  /// before that refreshes it anyway.
  static DateTime _expiry(DateTime? expiresAt) =>
      expiresAt ?? DateTime.now().add(const Duration(minutes: 5));

  /// AppAuth's network error: Android's general error 3, iOS's -5.
  static bool _isNetworkError(FlutterAppAuthPlatformErrorDetails details) =>
      (details.type == '0' && details.code == '3') ||
      (details.domain == 'org.openid.appauth.general' && details.code == '-5');
}

final authenticatorProvider = Provider<Authenticator>(
  (ref) => AppAuthAuthenticator(
    appAuth: const FlutterAppAuth(),
    dio: Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    ),
    allowInsecureConnections: kDebugMode,
  ),
);
