import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/settings/server_address.dart';

void main() {
  Uri? valid(String input, {bool allowHttp = false}) =>
      switch (parseServerAddress(input, allowHttp: allowHttp)) {
        ValidServerAddress(:final uri) => uri,
        InvalidServerAddress() => null,
      };

  ServerAddressError? errorOf(String input, {bool allowHttp = false}) =>
      switch (parseServerAddress(input, allowHttp: allowHttp)) {
        ValidServerAddress() => null,
        InvalidServerAddress(:final error) => error,
      };

  test('adds https to a bare host', () {
    expect(
      valid('  schplitt.example.org '),
      Uri.parse('https://schplitt.example.org'),
    );
  });

  test('keeps a path and port but drops trailing slashes', () {
    expect(
      valid('https://example.org:8443/schplitt//'),
      Uri.parse('https://example.org:8443/schplitt'),
    );
    expect(valid('https://example.org/'), Uri.parse('https://example.org'));
  });

  test('refuses http unless allowed', () {
    expect(errorOf('http://localhost:8080'), ServerAddressError.insecure);
    expect(
      valid('http://localhost:8080', allowHttp: true),
      Uri.parse('http://localhost:8080'),
    );
  });

  test('refuses what is no server address', () {
    for (final input in [
      '',
      '   ',
      'ftp://example.org',
      'https://',
      'https://example.org/?a=1',
      'https://example.org/#x',
      'https://user:pw@example.org',
    ]) {
      expect(errorOf(input), ServerAddressError.invalid, reason: input);
    }
  });
}
