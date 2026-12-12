import 'package:intl/intl.dart';

/// [minor] units of [currency] for people to read, e.g. "42,50 €" in German
/// and "€42.50" in English (ADR 0003). Exact for every amount: the digits
/// come from integers, the locale only adds grouping, separator and
/// symbol.
String formatMoney(int minor, String currency, int decimals, String locale) {
  // Symbols such as € and $, but codes rather than abbreviations such as
  // "din" or "kr", which say little on their own.
  final simple = NumberFormat.simpleCurrency(
    locale: locale,
    name: currency,
  ).currencySymbol;
  final symbol = RegExp(r'^[A-Za-z]+$').hasMatch(simple) ? currency : simple;
  final format = NumberFormat.currency(
    locale: locale,
    name: currency,
    symbol: symbol,
    decimalDigits: decimals,
  );
  var scale = 1;
  for (var i = 0; i < decimals; i++) {
    scale *= 10;
  }
  final whole = minor.abs() ~/ scale;
  final fraction = minor.abs() % scale;

  // The whole units with zero decimals, e.g. "42,00 €", then the zeros
  // replaced by the actual decimals.
  final positive = format.format(whole);
  final start = format.positivePrefix.length;
  final end = positive.length - format.positiveSuffix.length;
  var number = positive.substring(start, end);
  if (decimals > 0) {
    number =
        number.substring(0, number.length - decimals) +
        fraction.toString().padLeft(decimals, '0');
  }
  return minor < 0
      ? '${format.negativePrefix}$number${format.negativeSuffix}'
      : '${format.positivePrefix}$number${format.positiveSuffix}';
}

/// Decimals of [currency] among [minorUnits] (code to decimals); 2 for
/// codes the app does not know yet.
int decimalsOf(Map<String, int> minorUnits, String currency) =>
    minorUnits[currency] ?? 2;

/// Largest amount the server accepts, in minor units (10¹², ADR 0005).
const maxAmount = 1000000000000;

/// The decimal separator of [locale], "," in German and "." in English.
String decimalSeparator(String locale) =>
    NumberFormat.decimalPattern(locale).symbols.DECIMAL_SEP;

/// [minor] as text with [decimals] places and no grouping, e.g. "-12.50";
/// exact, unlike dividing a number. Also what app actions answer with.
String decimalText(int minor, int decimals) {
  final sign = minor < 0 ? '-' : '';
  final digits = minor.abs().toString().padLeft(decimals + 1, '0');
  if (decimals == 0) return '$sign$digits';
  final split = digits.length - decimals;
  return '$sign${digits.substring(0, split)}.${digits.substring(split)}';
}

/// The amount as people type it in [locale], e.g. "42,50"; for editing.
String amountInput(int minor, int decimals, String locale) =>
    decimalText(minor, decimals).replaceFirst('.', decimalSeparator(locale));

/// Reads an amount such as "42,50", "1.234,5" or "1,234.50" into minor
/// units, as the web app does. Points and commas both work: with both, the
/// last one separates the decimals; one alone separates them too, unless
/// it is [locale]'s grouping mark followed by exactly three digits ("1.000"
/// in German). Grouping marks must separate groups of three digits.
/// `null` for anything else, more decimals than [decimals] (except zeros),
/// zero, or more than [maxAmount].
int? parseAmount(String input, int decimals, String locale) {
  // `\s` covers no-break and narrow no-break spaces too.
  final text = input.replaceAll(RegExp(r"[\s']"), '');
  if (!RegExp(r'^[\d.,]+$').hasMatch(text)) return null;
  final marks = text.split('').where((c) => c == '.' || c == ',').toList();
  var whole = text;
  var fraction = '';
  if (marks.isNotEmpty) {
    final last = text.lastIndexOf('.') > text.lastIndexOf(',')
        ? text.lastIndexOf('.')
        : text.lastIndexOf(',');
    final mark = text[last];
    final grouping = decimalSeparator(locale) == ',' ? '.' : ',';
    final afterLast = text.length - last - 1;
    final onlyGrouping =
        marks.toSet().length == 1 &&
        (marks.length > 1 || (mark == grouping && afterLast == 3));
    if (onlyGrouping) {
      if (!_isGrouped(text, mark)) return null;
      whole = text.replaceAll(mark, '');
    } else {
      // Every other mark groups digits, and must be the other kind.
      final head = text.substring(0, last);
      final other = mark == '.' ? ',' : '.';
      if (head.contains(mark) ||
          (head.contains(other) && !_isGrouped(head, other))) {
        return null;
      }
      whole = head.replaceAll(other, '');
      fraction = text.substring(last + 1);
    }
  }
  if (whole.isEmpty && fraction.isEmpty) return null;
  fraction = fraction.replaceFirst(RegExp(r'0+$'), '');
  if (fraction.length > decimals) return null;
  final digits =
      (whole.isEmpty ? '0' : whole) + fraction.padRight(decimals, '0');
  // More digits than any allowed amount has; also keeps int.parse in range.
  final significant = digits.replaceFirst(RegExp('^0+'), '');
  if (significant.length > 13) return null;
  final minor = int.parse(digits);
  return minor <= 0 || minor > maxAmount ? null : minor;
}

/// Digits in groups of three after the first, such as "1.234.567"; a typo
/// like "1.000.00" is not.
bool _isGrouped(String digits, String mark) {
  final [first, ...rest] = digits.split(mark);
  return RegExp(r'^\d{1,3}$').hasMatch(first) &&
      rest.every(RegExp(r'^\d{3}$').hasMatch);
}

const _maxRateDecimals = 10;
const _maxRateWholeDigits = 10;

/// A rate as the server takes it: digits with an optional point, at most
/// 10 decimals and 10 whole digits, above zero (ADR 0005). A comma counts
/// as the point. `null` if it does not fit.
String? parseRate(String input) {
  final text = input.trim().replaceFirst(',', '.');
  final match = RegExp(r'^(\d+)(?:\.(\d+))?$').firstMatch(text);
  if (match == null) return null;
  final whole = match.group(1)!.replaceFirst(RegExp('^0+'), '');
  final fraction = (match.group(2) ?? '').replaceFirst(RegExp(r'0+$'), '');
  if (whole.length > _maxRateWholeDigits ||
      fraction.length > _maxRateDecimals) {
    return null;
  }
  if (whole.isEmpty && fraction.isEmpty) return null;
  return fraction.isEmpty ? whole : '${whole.isEmpty ? '0' : whole}.$fraction';
}

/// A rate the server sent, e.g. "0.8950948801", for [locale]:
/// "0,8950948801".
String rateInput(String rate, String locale) =>
    rate.replaceFirst('.', decimalSeparator(locale));
