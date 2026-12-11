import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/features/payee/domain/payee_rules.dart';

void main() {
  test('a PayPal.Me name or the own link', () {
    for (final input in [
      'AliceA1',
      ' AliceA1 ',
      'paypal.me/AliceA1',
      'https://paypal.me/AliceA1',
      'http://www.paypal.me/AliceA1/',
      'https://www.PayPal.Me/AliceA1/12.50EUR',
      'https://paypal.me/AliceA1?country.x=DE&locale.x=de_DE',
      'paypal.me/AliceA1#top',
    ]) {
      expect(paypalMeName(input), 'AliceA1', reason: input);
    }
    expect(paypalMeLink('AliceA1').toString(), 'https://paypal.me/AliceA1');
    for (final input in [
      '',
      'paypal.me/',
      'https://evil.example/paypal.me/AliceA1',
      'https://paypal.me.evil.example/AliceA1',
      'https://www.paypal.com/paypalme/AliceA1',
      'Alice A',
      'abcdefghijklmnopqrstu',
    ]) {
      expect(paypalMeName(input), isNull, reason: input);
    }
  });

  test('an IBAN with its length and check digits', () {
    expect(
      normalizeIban('de89 3704 0044 0532 0130 00'),
      'DE89370400440532013000',
    );
    expect(normalizeIban('NO9386011117947'), 'NO9386011117947');
    for (final input in [
      '',
      'DE88370400440532013000',
      'DE8937040044053201300',
      'XX89370400440532013000',
    ]) {
      expect(normalizeIban(input), isNull, reason: input);
    }
    expect(formatIban('DE89370400440532013000'), 'DE89 3704 0044 0532 0130 00');
  });

  test('a Wero contact', () {
    expect(normalizeWero('+49 170 1234567'), '+491701234567');
    expect(normalizeWero('0049 (170) 123-45.67'), '+491701234567');
    expect(normalizeWero('+49 (0)170 1234567'), '+491701234567');
    expect(normalizeWero('alice@example.org'), 'alice@example.org');
    for (final input in [
      '0170 1234567',
      '+49 170 abc',
      '+123456',
      'alice@',
      'alice@example',
      'a b@example.org',
    ]) {
      expect(normalizeWero(input), isNull, reason: input);
    }
  });
}
