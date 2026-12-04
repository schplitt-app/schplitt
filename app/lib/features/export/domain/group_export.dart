// A group's expenses and payments as CSV, and the figures of its PDF
// report (ADR 0006). Built on the device from the offline store, so it
// works offline and includes changes not sent yet. The web app builds the
// same CSV; `test/features/export/group_export_test.dart` and the web's
// `export.test.ts` check the same group.

import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// What an export is made of: the group as the store has it now.
class ExportSource {
  const ExportSource({
    required this.group,
    required this.members,
    required this.categories,
    required this.minorUnits,
    required this.entries,
  });

  final GroupRow group;

  /// All members the store knows, removed ones included.
  final List<MemberRow> members;
  final List<CategoryRow> categories;

  /// Currency code to decimals.
  final Map<String, int> minorUnits;

  /// In any order.
  final List<Entry> entries;
}

/// Oldest first: by date, then by ID.
List<Entry> oldestFirst(Iterable<Entry> entries) =>
    entries.toList()..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });

/// The members that get a column: the user, the other current members by
/// name, then removed ones by name.
List<MemberRow> exportMembers(GroupRow group, Iterable<MemberRow> members) {
  int byName(MemberRow a, MemberRow b) =>
      a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
  final current = members.where((m) => !m.removed).toList()
    ..sort((a, b) {
      if (a.id == group.me) return -1;
      if (b.id == group.me) return 1;
      return byName(a, b);
    });
  final removed = members.where((m) => m.removed).toList()..sort(byName);
  return [...current, ...removed];
}

/// What [entry] moves [memberId]'s balance by, in minor units of the base
/// currency: an expense credits what they paid and debits their share, a
/// payment credits who sent it and debits who received it.
int balanceChange(Entry entry, String memberId) => switch (entry) {
  ExpenseEntry() => entry.basePaidBy(memberId) - entry.baseShareOf(memberId),
  PaymentEntry(:final payment) =>
    payment.fromMemberId == memberId
        ? payment.baseAmount
        : payment.toMemberId == memberId
        ? -payment.baseAmount
        : 0,
};

/// The expense's title, or who paid whom.
String entryDescription(
  AppLocalizations l10n,
  Entry entry,
  MemberNames names,
) => switch (entry) {
  ExpenseEntry(:final expense) => expense.title,
  PaymentEntry(:final payment) => l10n.entryPaymentFromTo(
    names.name(payment.fromMemberId),
    names.name(payment.toMemberId),
  ),
};

/// Everyone who paid, by name.
String payerNames(Entry entry, MemberNames names) => switch (entry) {
  ExpenseEntry(:final payers) =>
    payers.map((payer) => names.name(payer.memberId)).join(', '),
  PaymentEntry(:final payment) => names.name(payment.fromMemberId),
};

/// The expense's category by name; empty for payments and expenses
/// without one.
String entryCategory(
  AppLocalizations l10n,
  Entry entry,
  List<CategoryRow> categories,
) {
  if (entry is! ExpenseEntry) return '';
  final id = entry.expense.categoryId;
  if (id == null) return '';
  final category = categories.where((c) => c.id == id).firstOrNull;
  return category == null ? '' : categoryName(l10n, category);
}

({String currency, int amount, String? rate, int baseAmount, String? note})
_figures(Entry entry) => switch (entry) {
  ExpenseEntry(:final expense) => (
    currency: expense.currency,
    amount: expense.amount,
    rate: expense.exchangeRate,
    baseAmount: expense.baseAmount,
    note: expense.note,
  ),
  PaymentEntry(:final payment) => (
    currency: payment.currency,
    amount: payment.amount,
    rate: payment.exchangeRate,
    baseAmount: payment.baseAmount,
    note: payment.note,
  ),
};

/// A cell of the CSV file: text, or a number written as it is.
sealed class _Cell {
  const _Cell(this.value);
  final String value;
}

class _Text extends _Cell {
  const _Text(super.value);
}

class _Number extends _Cell {
  const _Number(super.value);
}

/// The CSV file's text: a header, one row per entry oldest first and a
/// row with each member's total, which is their balance. German uses `;`
/// and a decimal comma, English `,` and a decimal point, so a spreadsheet
/// in that language opens it as it is. Starts with a byte order mark; rows
/// end in CRLF (RFC 4180). [l10n] and [locale] are the same language.
String toCsv(ExportSource source, AppLocalizations l10n, String locale) {
  final group = source.group;
  final separator = decimalSeparator(locale) == ',' ? ';' : ',';
  final names = MemberNames(l10n, source.members, me: group.me);
  final members = exportMembers(group, source.members);
  final baseDecimals = decimalsOf(source.minorUnits, group.baseCurrency);
  _Cell money(int minor, int decimals) =>
      _Number(amountInput(minor, decimals, locale));

  final header = <_Cell>[
    for (final text in [
      l10n.exportColumnDate,
      l10n.exportColumnType,
      l10n.exportColumnDescription,
      l10n.exportColumnCategory,
      l10n.exportColumnPaidBy,
      l10n.exportColumnAmount,
      l10n.exportColumnCurrency,
      l10n.exportColumnRate,
      l10n.exportColumnBaseAmount(group.baseCurrency),
      for (final member in members) names.name(member.id),
      l10n.exportColumnNote,
    ])
      _Text(text),
  ];

  final totals = List.filled(members.length, 0);
  final rows = [
    for (final entry in oldestFirst(source.entries))
      () {
        final figures = _figures(entry);
        final changes = [
          for (final member in members) balanceChange(entry, member.id),
        ];
        for (final (index, change) in changes.indexed) {
          totals[index] += change;
        }
        return <_Cell>[
          _Text(entry.date),
          _Text(
            entry is ExpenseEntry ? l10n.exportTypeExpense : l10n.entryPayment,
          ),
          _Text(entryDescription(l10n, entry, names)),
          _Text(entryCategory(l10n, entry, source.categories)),
          _Text(payerNames(entry, names)),
          money(
            figures.amount,
            decimalsOf(source.minorUnits, figures.currency),
          ),
          _Text(figures.currency),
          if (figures.rate case final rate?)
            _Number(rateInput(rate, locale))
          else
            const _Text(''),
          money(figures.baseAmount, baseDecimals),
          for (final change in changes) money(change, baseDecimals),
          _Text(figures.note ?? ''),
        ];
      }(),
  ];

  final footer = <_Cell>[
    _Text(l10n.exportRowBalance),
    for (var i = 0; i < 8; i++) const _Text(''),
    for (final total in totals) money(total, baseDecimals),
    const _Text(''),
  ];

  final buffer = StringBuffer('\uFEFF');
  for (final row in [header, ...rows, footer]) {
    buffer
      ..write(row.map(_csvCell).join(separator))
      ..write('\r\n');
  }
  return buffer.toString();
}

/// Characters that make a spreadsheet read a cell as a formula.
final _formulaStart = RegExp('^[=+\\-@\t\r]');

/// The cell for the file: text that a spreadsheet would run as a formula
/// gets a leading `'` (CSV injection); quoted if it holds a comma, a
/// semicolon, a quote or a line break. Number cells never hold the
/// separator: German ones use `,` between `;`, English ones `.` between `,`.
String _csvCell(_Cell cell) {
  var value = cell.value;
  if (cell is _Text && _formulaStart.hasMatch(value)) value = "'$value";
  // Both separators, so a spreadsheet set to the other one cannot split
  // the cell and start a new one with a formula.
  if (cell is _Text && RegExp('[,;"\r\n]').hasMatch(value)) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}

/// A file name from the group's name and the day, e.g.
/// "Urlaub-Rom-2026-11-21.csv": letters, marks and digits of any script
/// stay, everything else becomes a hyphen; at most 60 characters. Unlike
/// the web app, it does not compose the name to NFC first.
String exportFileName(String groupName, String day, String extension) {
  final runes = groupName
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), '-')
      .replaceFirst(RegExp('^-+'), '')
      .runes
      .take(60);
  final name = String.fromCharCodes(runes).replaceFirst(RegExp(r'-+$'), '');
  return '${name.isEmpty ? 'schplitt' : name}-$day.$extension';
}

/// First and last day with an entry; `null` without entries.
({String from, String to})? period(Iterable<Entry> entries) {
  if (entries.isEmpty) return null;
  final days = entries.map((entry) => entry.date).toList()..sort();
  return (from: days.first, to: days.last);
}

/// Sum of the expenses in the base currency; payments only move money.
int totalSpent(Iterable<Entry> entries) => entries
    .whereType<ExpenseEntry>()
    .fold(0, (sum, entry) => sum + entry.expense.baseAmount);
