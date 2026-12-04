// What people enter to split an expense, checked and previewed as the
// server will split it (ADR 0003, ADR 0005); the web app's split.ts.

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/features/entries/domain/conversion.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// How an expense is split; the API's [SplitMethod] as a Dart enum, so
/// switches over it are checked for completeness.
enum SplitKind {
  equal,
  shares,
  percent,
  exact;

  SplitMethod get api => SplitMethod.valueOf(name);
}

/// 100 % in basis points.
const hundredPercent = 10000;

/// Largest weight the server takes (u32).
const _maxWeight = 4294967295;

/// A member taking part, with the text typed for them (unused for
/// `equal`).
typedef Participant = ({String member, String value});

/// What the split comes to, or why it does not work.
@immutable
sealed class SplitPreview {
  const SplitPreview();
}

class SplitOk extends SplitPreview {
  const SplitOk(this.shares, this.values);

  /// Minor units of the expense's currency per member, in input order.
  final Map<String, int> shares;

  /// What the request sends per member: `null` for an equal split.
  final Map<String, int?> values;
}

class NoParticipants extends SplitPreview {
  const NoParticipants();
}

/// The values typed for [members] do not fit the method.
class InvalidValues extends SplitPreview {
  const InvalidValues(this.members);

  final List<String> members;
}

/// [members] would pay nothing, e.g. as the locked values take
/// everything.
class ZeroValues extends SplitPreview {
  const ZeroValues(this.members);

  final List<String> members;
}

/// Percentages or amounts do not add up; [missing] is what is still
/// open, in basis points or minor units, below zero if too much.
class SumMismatch extends SplitPreview {
  const SumMismatch(this.method, this.missing);

  final SplitKind method;
  final int missing;
}

/// The whole-number value typed for a member, or `null` if it does not
/// fit [method].
int? parseValue(SplitKind method, String text, int decimals, String locale) {
  switch (method) {
    case SplitKind.shares:
      if (!RegExp(r'^\s*\d+\s*$').hasMatch(text)) return null;
      final weight = int.tryParse(text.trim());
      return weight != null && weight >= 1 && weight <= _maxWeight
          ? weight
          : null;
    case SplitKind.percent:
      // Hundredths of a percent are basis points.
      final basisPoints = parseAmount(text, 2, locale);
      return basisPoints != null && basisPoints <= hundredPercent
          ? basisPoints
          : null;
    case SplitKind.exact:
      return parseAmount(text, decimals, locale);
    case SplitKind.equal:
      return null;
  }
}

/// The shares in minor units of the expense's currency and the values to
/// send, or why the input does not split [amount] (minor units).
SplitPreview previewSplit(
  SplitKind method,
  int amount,
  List<Participant> participants,
  int decimals,
  String locale,
) {
  if (participants.isEmpty) return const NoParticipants();
  if (method == SplitKind.equal) {
    final amounts = largestRemainder(amount, [
      for (final p in participants) (p.member, 1),
    ]);
    return _done(participants, amounts, (_) => null);
  }
  // Fields left empty or at zero count as nothing towards the sum, so the
  // form can say what is still open while people type.
  final values = [
    for (final p in participants) _numberOf(method, p.value, decimals, locale),
  ];
  final invalid = [
    for (final (index, p) in participants.indexed)
      if (values[index] == null) p.member,
  ];
  if (invalid.isNotEmpty) return InvalidValues(invalid);
  final numbers = values.cast<int>();
  final sum = numbers.fold(0, (a, b) => a + b);
  if (method == SplitKind.percent && sum != hundredPercent) {
    return SumMismatch(method, hundredPercent - sum);
  }
  if (method == SplitKind.exact && sum != amount) {
    return SumMismatch(method, amount - sum);
  }
  // The server needs a positive value for everyone who shares.
  final zero = [
    for (final p in participants)
      if (_isZero(p.value)) p.member,
  ];
  if (zero.isNotEmpty) return ZeroValues(zero);
  final empty = [
    for (final p in participants)
      if (p.value.trim().isEmpty) p.member,
  ];
  if (empty.isNotEmpty) return InvalidValues(empty);
  final amounts = method == SplitKind.exact
      ? numbers
      : largestRemainder(amount, [
          for (final (index, p) in participants.indexed)
            (p.member, numbers[index]),
        ]);
  return _done(participants, amounts, (index) => numbers[index]);
}

/// Text that is a zero, such as "0" or "0,00".
bool _isZero(String text) => RegExp(r'^\s*[0.,]*0[0.,]*\s*$').hasMatch(text);

/// The value typed, with nothing typed or a zero as 0; `null` if invalid.
int? _numberOf(SplitKind method, String text, int decimals, String locale) =>
    text.trim().isEmpty || _isZero(text)
    ? 0
    : parseValue(method, text, decimals, locale);

SplitOk _done(
  List<Participant> participants,
  List<int> amounts,
  int? Function(int index) valueOf,
) => SplitOk(
  {for (final (index, p) in participants.indexed) p.member: amounts[index]},
  {for (final (index, p) in participants.indexed) p.member: valueOf(index)},
);

/// [total] in equal whole parts, e.g. 500 for three as 167, 167, 166: the
/// units left over go one each to the first. For prefilling the form.
List<int> equalParts(int total, int count) {
  if (count <= 0) return const [];
  final base = total ~/ count;
  final left = total - base * count;
  return [for (var i = 0; i < count; i++) base + (i < left ? 1 : 0)];
}

/// A participant's field: the text in it and whether it is locked, i.e.
/// kept when the open fields are filled.
typedef SplitField = ({String value, bool locked});

/// The participants' fields with the open ones filled in: one share each,
/// or equal parts of what the locked values leave of 100 % or of the
/// amount (nothing if they leave nothing). Locked fields stay as they are,
/// empty ones counting as nothing. Open fields stay as well while a locked
/// value does not parse, and for `equal`, which has no values; open
/// amounts are empty while [amount] is unknown.
List<String> fillOpen(
  SplitKind method,
  int? amount,
  List<SplitField> fields,
  int decimals,
  String locale,
) {
  if (method == SplitKind.equal) return [for (final f in fields) f.value];
  // What each open field gets, in order.
  final Iterable<String> open;
  if (method == SplitKind.shares) {
    open = Iterable.generate(fields.length, (_) => '1');
  } else if (method == SplitKind.exact && amount == null) {
    open = Iterable.generate(fields.length, (_) => '');
  } else {
    final total = method == SplitKind.percent ? hundredPercent : amount!;
    var taken = 0;
    for (final f in fields) {
      if (!f.locked) continue;
      final number = _numberOf(method, f.value, decimals, locale);
      if (number == null) return [for (final f in fields) f.value];
      taken += number;
    }
    final count = fields.where((f) => !f.locked).length;
    open = equalParts(math.max(total - taken, 0), count).map(
      (part) => method == SplitKind.exact
          ? amountInput(part, decimals, locale)
          : _percentInput(part, locale),
    );
  }
  final next = open.iterator;
  return [
    for (final f in fields)
      if (f.locked) f.value else (next..moveNext()).current,
  ];
}

/// Basis points as typed, without decimals for whole percentages.
String _percentInput(int basisPoints, String locale) => basisPoints % 100 == 0
    ? '${basisPoints ~/ 100}'
    : amountInput(basisPoints, 2, locale);

/// A stored share's value as typed for [method].
String valueInput(SplitKind method, int? value, int decimals, String locale) =>
    switch ((method, value)) {
      (_, null) => '',
      (SplitKind.shares, final value?) => '$value',
      (SplitKind.percent, final value?) => amountInput(value, 2, locale),
      (_, final value?) => amountInput(value, decimals, locale),
    };
