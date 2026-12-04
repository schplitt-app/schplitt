import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/categories/domain/category_filter.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/domain/entry_filter.dart';
import 'package:schplitt/features/entries/domain/periods.dart';

const alice = 'a';
const bob = 'b';
const carol = 'c';
const groceries = 'cat-groceries';
const today = '2026-11-15';

ExpenseEntry expense(
  String id, {
  required String title,
  String day = '2026-11-10',
  String payer = alice,
  List<String> sharedBy = const [alice, bob],
  String? category,
  String? note,
}) => ExpenseEntry(
  ExpenseRow(
    id: id,
    groupId: 'g',
    title: title,
    note: note,
    categoryId: category,
    spentOn: day,
    amount: 1000,
    currency: 'EUR',
    baseAmount: 1000,
    splitMethod: 'equal',
    version: 1,
  ),
  [PayerRow(expenseId: id, memberId: payer, amount: 1000, baseAmount: 1000)],
  [
    for (final member in sharedBy)
      ShareRow(expenseId: id, memberId: member, amount: 0, baseAmount: 0),
  ],
  pending: false,
);

PaymentEntry payment(
  String id, {
  String day = '2026-11-12',
  String from = bob,
  String to = alice,
  String? note,
}) => PaymentEntry(
  PaymentRow(
    id: id,
    groupId: 'g',
    fromMemberId: from,
    toMemberId: to,
    amount: 500,
    currency: 'EUR',
    baseAmount: 500,
    paidOn: day,
    note: note,
    version: 1,
  ),
  pending: false,
);

final List<Entry> entries = [
  payment('rent', note: 'Miete November', day: '2026-11-14'),
  expense('pizza', title: 'Pizza', category: groceries, day: '2026-11-12'),
  expense(
    'museum',
    title: 'Museum',
    note: 'Eintritt für alle',
    payer: carol,
    sharedBy: const [carol],
    day: '2026-10-30',
  ),
];

List<String> ids(EntryFilter filter) => [
  for (final entry in filter.apply(entries)) entry.id,
];

void main() {
  test('without filters, every entry shows in its order', () {
    expect(ids(const EntryFilter()), ['rent', 'pizza', 'museum']);
    expect(const EntryFilter().narrows, isFalse);
    expect(const EntryFilter(text: '  ').narrows, isFalse);
  });

  group('search', () {
    test("finds an expense's title or note, ignoring case", () {
      expect(ids(const EntryFilter(text: 'PIZ')), ['pizza']);
      expect(ids(const EntryFilter(text: 'eintritt')), ['museum']);
    });

    test("finds a payment's note", () {
      expect(ids(const EntryFilter(text: 'miete')), ['rent']);
    });

    test('trims the text and takes % and _ as they are', () {
      expect(ids(const EntryFilter(text: '  museum ')), ['museum']);
      expect(ids(const EntryFilter(text: '%')), isEmpty);
    });

    test('ß does not match "ss", as on the server', () {
      final street = [expense('s', title: 'Straße')];
      expect(const EntryFilter(text: 'strasse').apply(street), isEmpty);
      expect(const EntryFilter(text: 'STRASSE').apply(street), isEmpty);
      expect(const EntryFilter(text: 'straß').apply(street), hasLength(1));
    });
  });

  group('category', () {
    test('one category leaves out the others and payments', () {
      expect(ids(const EntryFilter(category: OneCategory(groceries))), [
        'pizza',
      ]);
    });

    test('none leaves out categorized expenses and payments', () {
      expect(ids(const EntryFilter(category: NoCategory())), ['museum']);
    });
  });

  test('a member finds what they paid, share in, sent or received', () {
    expect(ids(const EntryFilter(member: alice)), ['rent', 'pizza']);
    expect(ids(const EntryFilter(member: bob)), ['rent', 'pizza']);
    expect(ids(const EntryFilter(member: carol)), ['museum']);
    // A share of nothing still counts, as on the server.
    expect(
      const EntryFilter(member: bob).apply([
        expense('x', title: 'x', sharedBy: const [bob]),
      ]),
      hasLength(1),
    );
  });

  test('the period includes both days and may be open', () {
    expect(ids(const EntryFilter(from: '2026-11-12')), ['rent', 'pizza']);
    expect(ids(const EntryFilter(to: '2026-11-12')), ['pizza', 'museum']);
    expect(ids(const EntryFilter(from: '2026-11-01', to: '2026-11-13')), [
      'pizza',
    ]);
  });

  test('filters combine', () {
    expect(ids(const EntryFilter(text: 'p', member: carol)), isEmpty);
    expect(ids(const EntryFilter(text: 'm', member: alice)), ['rent']);
  });

  test('counts the filters besides the search, a period once', () {
    expect(const EntryFilter(text: 'pizza').others, 0);
    expect(
      const EntryFilter(
        category: NoCategory(),
        member: bob,
        from: '2026-01-01',
        to: '2026-12-31',
      ).others,
      3,
    );
  });

  group('periods', () {
    test('give the days of each offered period', () {
      expect(periodRange(Period.all, today), (from: null, to: null));
      expect(periodRange(Period.thisMonth, today), (
        from: '2026-11-01',
        to: null,
      ));
      expect(periodRange(Period.lastMonth, today), (
        from: '2026-10-01',
        to: '2026-10-31',
      ));
      expect(periodRange(Period.thisYear, today), (
        from: '2026-01-01',
        to: null,
      ));
      expect(periodRange(Period.lastYear, today), (
        from: '2025-01-01',
        to: '2025-12-31',
      ));
      expect(periodRange(Period.last12Months, today), (
        from: '2025-12-01',
        to: null,
      ));
    });

    test('cross the turn of the year', () {
      expect(periodRange(Period.lastMonth, '2027-01-10'), (
        from: '2026-12-01',
        to: '2026-12-31',
      ));
      expect(periodRange(Period.lastMonth, '2028-03-01').to, '2028-02-29');
      expect(periodRange(Period.last12Months, '2026-12-31'), (
        from: '2026-01-01',
        to: null,
      ));
    });
  });
}
