import 'package:dio/dio.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Records the sign-in request and answers with a token.
class RecordingAppAuth implements FlutterAppAuth {
  AuthorizationTokenRequest? request;

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) async {
    this.request = request;
    return AuthorizationTokenResponse(
      'access',
      'refresh',
      null,
      'id',
      'Bearer',
      null,
      null,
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
}
