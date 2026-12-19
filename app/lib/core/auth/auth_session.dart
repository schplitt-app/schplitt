import 'dart:convert';

import 'package:flutter/foundation.dart';

/// The user [idToken] is for (`sub`), if it names one. Not verified: it only
/// tells accounts apart.
String? subjectOf(String? idToken) => _claimOf(idToken, 'sub');

/// A text claim of [idToken], not verified; `null` if it has none.
String? _claimOf(String? idToken, String name) {
  final parts = idToken?.split('.');
  if (parts == null || parts.length != 3) return null;
  try {
    final payload = utf8.decode(
      base64Url.decode(base64Url.normalize(parts[1])),
    );
    final claims = jsonDecode(payload);
    if (claims is! Map<String, dynamic>) return null;
    final value = claims[name];
    return value is String ? value : null;
  } on FormatException {
    return null;
  }
}

/// The tokens of a signed-in user and where they came from.
@immutable
class AuthSession {
  const AuthSession({
    required this.issuer,
    required this.clientId,
    required this.accessToken,
    required this.accessTokenExpiresAt,
    required this.refreshToken,
    required this.idToken,
  });

  /// Throws [FormatException] if [source] is not what [toJson] wrote.
  factory AuthSession.fromJson(String source) {
    if (jsonDecode(source) case {
      'issuer': final String issuer,
      'clientId': final String clientId,
      'accessToken': final String accessToken,
      'accessTokenExpiresAt': final String expiresAt,
      'refreshToken': final String? refreshToken,
      'idToken': final String? idToken,
    }) {
      return AuthSession(
        issuer: issuer,
        clientId: clientId,
        accessToken: accessToken,
        accessTokenExpiresAt: DateTime.parse(expiresAt),
        refreshToken: refreshToken,
        idToken: idToken,
      );
    }
    throw const FormatException('not a stored session');
  }

  /// The OIDC issuer the tokens are from; refreshing and signing out go
  /// there.
  final String issuer;
  final String clientId;
  final String accessToken;
  final DateTime accessTokenExpiresAt;

  /// Missing if the provider issues none; the user then signs in again
  /// when the access token expires.
  final String? refreshToken;

  /// For signing out at the provider.
  final String? idToken;

  /// The user's ID at the provider (`sub` of the ID token), if there is
  /// an ID token to read it from.
  String? get subject => subjectOf(idToken);

  /// What the user signs in with at the provider, to fill in its sign-in
  /// page (`login_hint`), if the ID token tells.
  String? get loginHint =>
      _claimOf(idToken, 'preferred_username') ?? _claimOf(idToken, 'email');

  /// Whether the access token expires within [margin] of [now].
  bool expiresWithin(Duration margin, DateTime now) =>
      !accessTokenExpiresAt.isAfter(now.add(margin));

  String toJson() => jsonEncode({
    'issuer': issuer,
    'clientId': clientId,
    'accessToken': accessToken,
    'accessTokenExpiresAt': accessTokenExpiresAt.toUtc().toIso8601String(),
    'refreshToken': refreshToken,
    'idToken': idToken,
  });

  /// Never prints tokens.
  @override
  String toString() => 'AuthSession($issuer, expires $accessTokenExpiresAt)';
}
