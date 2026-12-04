// The server's arithmetic for rates and splits (ADR 0003), so what the app
// stores before a sync matches what the server will store, to the cent.

/// [minor] units of a currency with [fromDecimals] in one with
/// [toDecimals] at [rate] (a decimal string as `parseRate` gives),
/// rounding half away from zero like the server.
int convert(int minor, String rate, int fromDecimals, int toDecimals) {
  final [whole, ...rest] = rate.split('.');
  final fraction = rest.isEmpty ? '' : rest.single;
  final mantissa = BigInt.parse(whole + fraction);
  final numerator =
      BigInt.from(minor) * mantissa * BigInt.from(10).pow(toDecimals);
  final denominator = BigInt.from(10).pow(fraction.length + fromDecimals);
  return _divideHalfAway(numerator, denominator).toInt();
}

BigInt _divideHalfAway(BigInt numerator, BigInt denominator) {
  final quotient = numerator ~/ denominator;
  final remainder = numerator.remainder(denominator);
  if (remainder.abs() * BigInt.two >= denominator) {
    return quotient + (numerator.isNegative ? -BigInt.one : BigInt.one);
  }
  return quotient;
}

/// Splits [total] in proportion to the weights (member ID to weight):
/// everyone gets the floor of their exact share, and the units left over
/// go one each to the largest remainders, ties to the lower member ID, as
/// on the server. Results come in input order.
List<int> largestRemainder(int total, List<(String, int)> weights) {
  final sum = weights.fold(BigInt.zero, (acc, w) => acc + BigInt.from(w.$2));
  if (sum == BigInt.zero) return [for (final _ in weights) 0];
  final big = BigInt.from(total);
  final amounts = [
    for (final (_, weight) in weights) big * BigInt.from(weight) ~/ sum,
  ];
  final order =
      [
        for (final (index, (member, weight)) in weights.indexed)
          (index: index, member: member, rest: big * BigInt.from(weight) % sum),
      ]..sort((a, b) {
        final byRest = b.rest.compareTo(a.rest);
        return byRest != 0 ? byRest : a.member.compareTo(b.member);
      });
  var left = (big - amounts.fold(BigInt.zero, (a, b) => a + b)).toInt();
  for (final entry in order) {
    if (left <= 0) break;
    amounts[entry.index] += BigInt.one;
    left--;
  }
  return [for (final amount in amounts) amount.toInt()];
}

/// The shares of an expense in the base currency: the total converted
/// once and split in the proportions of [shares] (member ID to minor
/// units), so they add up to [baseTotal], as on the server.
Map<String, int> convertShares(Map<String, int> shares, int baseTotal) {
  final weights = [
    for (final MapEntry(:key, :value) in shares.entries) (key, value),
  ];
  final amounts = largestRemainder(baseTotal, weights);
  return {
    for (final (index, (member, _)) in weights.indexed) member: amounts[index],
  };
}
