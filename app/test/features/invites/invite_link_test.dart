import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/invites/domain/invite_link.dart';

const token = 'abc_123-XYZabc_123-XYZabc_123-XYZabc_123-XY';

InviteLink? parse(String text, {bool allowHttp = false}) =>
    parseInviteLink(text, allowHttp: allowHttp);

void main() {
  test('reads the link the web app shares', () {
    final link = parse('https://schplitt.example/invite#$token');
    expect(link?.server, Uri.parse('https://schplitt.example'));
    expect(link?.token, token);
    expect(link?.shared, Uri.parse('https://schplitt.example/invite#$token'));
  });

  test('keeps a port and a path below which the server runs', () {
    expect(
      parse('https://example.org:8443/schplitt/invite#$token')?.server,
      Uri.parse('https://example.org:8443/schplitt'),
    );
  });

  test('reads the app link from the invite page', () {
    final server = Uri.encodeComponent('https://schplitt.example');
    final link = parse('schplitt://invite?server=$server#$token');
    expect(link?.server, Uri.parse('https://schplitt.example'));
    expect(link?.token, token);
  });

  test('finds the link in a pasted message', () {
    final link = parse(
      'Komm in die Gruppe „Rom“ bei Schplitt: '
      'https://schplitt.example/invite#$token\n',
    );
    expect(link?.token, token);
  });

  test('leaves out punctuation after the link', () {
    for (final text in [
      'Komm rein: https://schplitt.example/invite#$token.',
      '(https://schplitt.example/invite#$token)',
      '„https://schplitt.example/invite#$token“!',
    ]) {
      expect(parse(text)?.token, token, reason: text);
    }
  });

  test('takes http only where allowed', () {
    const text = 'http://localhost:8080/invite#$token';
    expect(parse(text), isNull);
    expect(
      parse(text, allowHttp: true)?.server,
      Uri.parse('http://localhost:8080'),
    );
    final app =
        'schplitt://invite?server=${Uri.encodeComponent('http://10.0.2.2:8080')}#$token';
    expect(parse(app), isNull);
    expect(
      parse(app, allowHttp: true)?.server,
      Uri.parse('http://10.0.2.2:8080'),
    );
  });

  test('refuses everything else', () {
    for (final text in [
      '',
      'no link here',
      'https://schplitt.example/invite',
      'https://schplitt.example/invite#',
      'https://schplitt.example/invite#to%20ken',
      'https://schplitt.example/invite#${'a' * 129}',
      'https://schplitt.example/invites#$token',
      'https://schplitt.example/invite?x=1#$token',
      'https://user@schplitt.example/invite#$token',
      'ftp://schplitt.example/invite#$token',
      'schplitt://invite#$token',
      'schplitt://other?server=https%3A%2F%2Fschplitt.example#$token',
      'schplitt://invite?server=javascript%3Aalert(1)#$token',
    ]) {
      expect(parse(text, allowHttp: true), isNull, reason: text);
    }
  });

  test('never shows the token when printed', () {
    final link = parse('https://schplitt.example/invite#$token')!;
    expect(link.toString(), isNot(contains(token)));
  });
}
