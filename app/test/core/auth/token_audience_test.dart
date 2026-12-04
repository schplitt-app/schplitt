import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/auth/token_audience.dart';

import '../../helpers/fakes.dart';

void main() {
  final server = Uri.parse('https://schplitt.example');

  test('accepts the server as the audience, alone or among others', () {
    for (final audience in [
      'https://schplitt.example',
      'https://schplitt.example/',
      'https://SCHPLITT.example:443',
      ['account', 'https://schplitt.example'],
    ]) {
      expect(
        isMeantFor(accessTokenFor('t', audience: audience), server),
        isTrue,
        reason: '$audience',
      );
    }
    expect(
      isMeantFor(
        accessTokenFor('t', audience: 'https://schplitt.example'),
        Uri.parse('https://schplitt.example/'),
      ),
      isTrue,
    );
  });

  test('refuses tokens for other servers and garbage', () {
    for (final audience in [
      'https://other.example',
      'https://schplitt.example.evil',
      'http://schplitt.example',
      'https://schplitt.example:8443',
      'schplitt-api',
      ['account'],
      <String>[],
    ]) {
      expect(
        isMeantFor(accessTokenFor('t', audience: audience), server),
        isFalse,
        reason: '$audience',
      );
    }
    expect(isMeantFor('opaque', server), isFalse);
    expect(isMeantFor('a.!!!.c', server), isFalse);
    expect(isMeantFor('a.bnVsbA.c', server), isFalse);
  });
}
