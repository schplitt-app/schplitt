import 'dart:convert';

/// The identity provider issued a token for another server: the server
/// the app talks to named a provider that is not its own (ADR 0002).
class ForeignSignInException implements Exception {
  const ForeignSignInException();
}

/// Whether [accessToken] names [server] in its audience (`aud`), so that
/// the app may send it there (ADR 0002). The server's `PUBLIC_URL` is the
/// audience; origins are compared, so a trailing slash does not matter.
///
/// Not a verification: the server checks the signature. This only keeps
/// a token for one deployment from going to another.
bool isMeantFor(String accessToken, Uri server) {
  final expected = _origin(server);
  if (expected == null) return false;
  final parts = accessToken.split('.');
  if (parts.length != 3) return false;
  try {
    final payload = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    );
    final audiences = switch (payload) {
      {'aud': final String audience} => [audience],
      {'aud': final List<dynamic> audiences} => audiences.whereType<String>(),
      _ => const <String>[],
    };
    return audiences.any(
      (audience) => switch (Uri.tryParse(audience)) {
        final uri? => _origin(uri) == expected,
        null => false,
      },
    );
  } on FormatException {
    return false;
  }
}

/// `https://host[:port]` of an http(s) URL, else `null`.
String? _origin(Uri url) =>
    (url.isScheme('http') || url.isScheme('https')) && url.host.isNotEmpty
    ? url.origin
    : null;
