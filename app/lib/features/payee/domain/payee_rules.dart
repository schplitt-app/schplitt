// Where users want to be paid back (ADR 0011). The server checks every
// value again; these checks only spare a round trip and show the link.

final _name = RegExp(r'^[A-Za-z0-9]{1,20}$');
final _link = RegExp(
  r'^(?:https?://)?(?:www\.)?paypal\.me/([^/?#]*)',
  caseSensitive: false,
);

/// The PayPal.Me name in [input]: a name, or the user's own
/// `paypal.me/<name>` link, of which only the name counts. `null` for
/// anything else, such as another address.
String? paypalMeName(String input) {
  final text = input.trim();
  var name = text;
  if (text.contains('/') || text.contains('.')) {
    final match = _link.firstMatch(text);
    if (match == null) return null;
    name = match.group(1)!;
  }
  return _name.hasMatch(name) ? name : null;
}

/// The link Schplitt builds for a name, never with an amount.
Uri paypalMeLink(String name) => Uri.https('paypal.me', '/$name');

const _ibanLengths = {
  'NO': 15,
  'BE': 16,
  'DK': 18,
  'FI': 18,
  'FO': 18,
  'GL': 18,
  'NL': 18,
  'SD': 18,
  'MK': 19,
  'SI': 19,
  'AT': 20,
  'BA': 20,
  'EE': 20,
  'KZ': 20,
  'LT': 20,
  'LU': 20,
  'XK': 20,
  'CH': 21,
  'CR': 21,
  'HR': 21,
  'LI': 21,
  'LV': 21,
  'BG': 22,
  'BH': 22,
  'DE': 22,
  'GB': 22,
  'GE': 22,
  'IE': 22,
  'ME': 22,
  'RS': 22,
  'VA': 22,
  'AE': 23,
  'GI': 23,
  'IL': 23,
  'IQ': 23,
  'OM': 23,
  'TL': 23,
  'AD': 24,
  'CZ': 24,
  'ES': 24,
  'MD': 24,
  'PK': 24,
  'RO': 24,
  'SA': 24,
  'SE': 24,
  'SK': 24,
  'TN': 24,
  'VG': 24,
  'LY': 25,
  'PT': 25,
  'ST': 25,
  'IS': 26,
  'TR': 26,
  'FR': 27,
  'GR': 27,
  'IT': 27,
  'MC': 27,
  'MR': 27,
  'SM': 27,
  'AL': 28,
  'AZ': 28,
  'BY': 28,
  'CY': 28,
  'DO': 28,
  'GT': 28,
  'HU': 28,
  'LB': 28,
  'PL': 28,
  'SV': 28,
  'BR': 29,
  'EG': 29,
  'PS': 29,
  'QA': 29,
  'UA': 29,
  'JO': 30,
  'KW': 30,
  'MU': 30,
  'MT': 31,
  'SC': 31,
  'LC': 32,
  'RU': 33,
};

final _ibanShape = RegExp(r'^[A-Z]{2}[0-9]{2}[A-Z0-9]+$');

/// The IBAN in its electronic form if it fits its country's length and
/// its check digits (ISO 13616), else `null`.
String? normalizeIban(String input) {
  final iban = input.replaceAll(RegExp(r'\s'), '').toUpperCase();
  if (!_ibanShape.hasMatch(iban)) return null;
  if (_ibanLengths[iban.substring(0, 2)] != iban.length) return null;
  var remainder = 0;
  for (final char in (iban.substring(4) + iban.substring(0, 4)).split('')) {
    final value = int.parse(char, radix: 36);
    remainder = (remainder * (value < 10 ? 10 : 100) + value) % 97;
  }
  return remainder == 1 ? iban : null;
}

/// An IBAN in groups of four, as people read it.
String formatIban(String iban) => [
  for (var i = 0; i < iban.length; i += 4)
    iban.substring(i, i + 4 > iban.length ? iban.length : i + 4),
].join(' ');

final _email = RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$');

/// A Wero contact as the server stores it: a phone number starting with
/// `+` or `00` becomes `+` and digits; anything with an `@` is an e-mail
/// address. `null` if it is neither.
String? normalizeWero(String input) {
  final text = input.trim();
  if (text.contains('@')) {
    return text.length <= 254 && _email.hasMatch(text) ? text : null;
  }
  final rest = text.startsWith('+')
      ? text.substring(1)
      : text.startsWith('00')
      ? text.substring(2)
      : null;
  if (rest == null || RegExp(r'[^0-9 \-./()]').hasMatch(rest)) return null;
  // "+49 (0)170 …": the national trunk zero is not part of the number.
  final digits = rest.replaceFirst('(0)', '').replaceAll(RegExp(r'\D'), '');
  return digits.length >= 7 && digits.length <= 15 && !digits.startsWith('0')
      ? '+$digits'
      : null;
}
