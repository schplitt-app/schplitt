import 'package:dio/dio.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_audience.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/fakes.dart';

/// Records the sign-in request and answers with a token.
class RecordingAppAuth implements FlutterAppAuth {
  AuthorizationTokenRequest? request;

  /// What the provider adds to its answer.
  Map<String, dynamic>? answer;
  String idToken = 'id';
  String accessToken = 'access';

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) async {
    this.request = request;
    return AuthorizationTokenResponse(
      accessToken,
      'refresh',
      null,
      idToken,
      'Bearer',
      null,
      answer,
      null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AuthConfigResponse config({required bool resourceIndicator}) =>
    AuthConfigResponse(
      (b) => b
        ..issuer = 'https://auth.example/auth/v1/'
        ..clientId = 'schplitt-app'
        ..scopes.addAll(['openid'])
        ..resourceIndicator = resourceIndicator,
    );

void main() {
  test('finds the discovery document with or without a trailing slash', () {
    const expected =
        'https://auth.example/auth/v1/.well-known/openid-configuration';
    expect(discoveryUrl('https://auth.example/auth/v1').toString(), expected);
    expect(discoveryUrl('https://auth.example/auth/v1/').toString(), expected);
  });

  test('redirects to a URI with a host, which every provider takes', () {
    expect(Uri.parse(redirectUrl).host, 'oauth');
  });

  test('names its own server as the resource only when asked to', () async {
    final appAuth = RecordingAppAuth();
    final authenticator = AppAuthAuthenticator(
      appAuth: appAuth,
      dio: Dio(),
      allowInsecureConnections: false,
    );
    final server = Uri.parse('https://schplitt.example/');

    await authenticator.signIn(config(resourceIndicator: false), server);
    expect(appAuth.request?.additionalParameters, isNull);

    await authenticator.signIn(config(resourceIndicator: true), server);
    expect(appAuth.request?.additionalParameters, {
      'resource': 'https://schplitt.example',
    });
    expect(appAuth.request?.redirectUrl, 'de.schepel.schplitt://oauth');
  });

  test('adds a passkey at the provider and reports how it went', () async {
    final appAuth = RecordingAppAuth();
    final authenticator = AppAuthAuthenticator(
      appAuth: appAuth,
      dio: Dio(),
      allowInsecureConnections: false,
    );
    final session = sessionExpiringAt(
      DateTime.utc(2100),
      idToken: idTokenFor('alice', username: 'alice@example.com'),
    );
    appAuth.idToken = idTokenFor('alice');
    Future<void> add() =>
        authenticator.changeAccount(session, {'kc_action': 'x'});

    appAuth.answer = {'kc_action_status': 'success'};
    await add();
    expect(appAuth.request?.issuer, session.issuer);
    expect(appAuth.request?.clientId, session.clientId);
    expect(appAuth.request?.scopes, ['openid']);
    expect(appAuth.request?.loginHint, 'alice@example.com');
    expect(appAuth.request?.additionalParameters, {'kc_action': 'x'});

    appAuth.idToken = idTokenFor('bob');
    await expectLater(add(), throwsA(isA<OtherAccountException>()));
    appAuth.idToken = 'unreadable';
    await expectLater(add(), throwsA(isA<SignInFailedException>()));

    appAuth.answer = {'kc_action_status': 'cancelled'};
    await expectLater(add(), throwsA(isA<SignInCancelledException>()));
    appAuth.answer = {'kc_action_status': 'error'};
    await expectLater(add(), throwsA(isA<SignInFailedException>()));
    appAuth.answer = null;
    await expectLater(add(), throwsA(isA<SignInFailedException>()));
  });

  test(
    'a new sign-in gives its token only to the user of the session',
    () async {
      final appAuth = RecordingAppAuth()..idToken = idTokenFor('alice');
      final authenticator = AppAuthAuthenticator(
        appAuth: appAuth,
        dio: Dio(),
        allowInsecureConnections: false,
      );
      final session = sessionExpiringAt(
        DateTime.utc(2100),
        idToken: idTokenFor('alice'),
      );
      final server = Uri.parse('https://schplitt.example/');
      Future<String> again({bool resourceIndicator = false}) =>
          authenticator.signInAgain(
            session,
            {'max_age': '300'},
            config: config(resourceIndicator: resourceIndicator).rebuild(
              (b) => b.scopes.replace(['openid', 'api', 'offline_access']),
            ),
            server: server,
          );

      appAuth.accessToken = accessTokenFor(
        'alice',
        audience: 'https://schplitt.example',
      );
      expect(await again(), appAuth.accessToken);
      expect(appAuth.request?.additionalParameters, {'max_age': '300'});
      expect(appAuth.request?.scopes, ['openid', 'api']);
      await again(resourceIndicator: true);
      expect(appAuth.request?.additionalParameters, {
        'max_age': '300',
        'resource': 'https://schplitt.example',
      });

      appAuth.idToken = idTokenFor('bob');
      await expectLater(again(), throwsA(isA<OtherAccountException>()));

      // A token for another server never gets to this one.
      appAuth
        ..idToken = idTokenFor('alice')
        ..accessToken = accessTokenFor(
          'alice',
          audience: 'https://other.example',
        );
      await expectLater(again(), throwsA(isA<ForeignSignInException>()));
    },
  );
}
