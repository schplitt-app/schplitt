import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/categories/domain/category_filter.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/statistics/domain/periods.dart';
import 'package:schplitt/features/statistics/domain/statistics.dart';

const alice = 'a';
const bob = 'b';
const carol = 'c';
const groceries = 'cat-groceries';
const transport = 'cat-transport';
const today = '2026-11-15';

ExpenseEntry expense(
  String id, {
  required String day,
  required String payer,
  required Map<String, int> shares,
  String? category,
  String? rateSource,
}) {
  final total = shares.values.fold(0, (sum, share) => sum + share);
  return ExpenseEntry(
    ExpenseRow(
      id: id,
      groupId: 'g',
      title: id,
      categoryId: category,
      spentOn: day,
      amount: total,
      currency: 'EUR',
      rateSource: rateSource,
      baseAmount: total,
      splitMethod: 'equal',
      version: 1,
    ),
    [
      PayerRow(
        expenseId: id,
        memberId: payer,
        amount: total,
        baseAmount: total,
      ),
    ],
    [
      for (final MapEntry(:key, :value) in shares.entries)
        ShareRow(
          expenseId: id,
          memberId: key,
          amount: value,
          baseAmount: value,
        ),
    ],
    pending: false,
  );
}

/// The server's test trip: a dinner in November without a category,
/// paid by Alice, and groceries in October paid by Bob.
final List<Entry> trip = [
  expense(
    'dinner',
    day: '2026-11-02',
    payer: alice,
    shares: {alice: 3000, bob: 3000, carol: 3000},
  ),
  expense(
    'groceries',
    day: '2026-10-20',
    payer: bob,
    category: groceries,
    shares: {bob: 4617, carol: 4617},
  ),
];

int total(StatisticsFilter filter) => Statistics.of(trip, filter).total;

MonthSum month(String month, int amount) => MonthSum(month, amount, const []);

void main() {
  group('Statistics.of', () {
    test('adds up expenses by category, month and member', () {
      final sums = Statistics.of(trip, const StatisticsFilter());

      expect(sums.total, 9000 + 9234);
      expect(sums.categories, const [
        CategorySum(groceries, 9234),
        CategorySum(null, 9000),
      ]);
      expect(sums.months, const [
        MonthSum('2026-10', 9234, [CategorySum(groceries, 9234)]),
        MonthSum('2026-11', 9000, [CategorySum(null, 9000)]),
      ]);
      expect(sums.members, const [
        MemberSum(alice, paid: 9000, share: 3000),
        MemberSum(bob, paid: 9234, share: 3000 + 4617),
        MemberSum(carol, paid: 0, share: 3000 + 4617),
      ]);
      expect(sums.estimated, isFalse);
    });

    test('filters by period, category and member', () {
      expect(
        total(const StatisticsFilter(from: '2026-11-01', to: '2026-11-30')),
        9000,
      );
      expect(total(const StatisticsFilter(to: '2026-10-20')), 9234);
      expect(total(const StatisticsFilter(from: '2026-10-21')), 9000);
      expect(
        total(const StatisticsFilter(category: OneCategory(groceries))),
        9234,
      );
      expect(total(const StatisticsFilter(category: NoCategory())), 9000);

      // Bob's shares, and what Bob paid.
      final bobs = Statistics.of(trip, const StatisticsFilter(member: bob));
      expect(bobs.total, 3000 + 4617);
      expect(bobs.members, const [MemberSum(bob, paid: 9234, share: 7617)]);
      final bobsDinner = Statistics.of(
        trip,
        const StatisticsFilter(member: bob, from: '2026-11-01'),
      );
      expect(bobsDinner.total, 3000);
      expect(bobsDinner.members.single.paid, 0);
    });

    test('orders categories alike in the whole and in every month', () {
      final sums = Statistics.of([
        expense(
          '1',
          day: '2026-11-01',
          payer: alice,
          category: groceries,
          shares: {alice: 100},
        ),
        expense(
          '2',
          day: '2026-11-02',
          payer: alice,
          category: transport,
          shares: {alice: 500},
        ),
        expense(
          '3',
          day: '2026-10-02',
          payer: alice,
          category: groceries,
          shares: {alice: 50},
        ),
        expense(
          '4',
          day: '2026-10-03',
          payer: alice,
          category: transport,
          shares: {alice: 10},
        ),
      ], const StatisticsFilter());

      expect(sums.categories.map((c) => c.categoryId), [transport, groceries]);
      for (final month in sums.months) {
        expect(month.categories.map((c) => c.categoryId), [
          transport,
          groceries,
        ]);
      }
    });

    test('equal sums go by category ID, without one last', () {
      final sums = Statistics.of([
        expense('1', day: '2026-11-01', payer: alice, shares: {alice: 100}),
        expense(
          '2',
          day: '2026-11-01',
          payer: alice,
          category: transport,
          shares: {alice: 100},
        ),
        expense(
          '3',
          day: '2026-11-01',
          payer: alice,
          category: groceries,
          shares: {alice: 100},
        ),
      ], const StatisticsFilter());

      expect(sums.categories.map((c) => c.categoryId), [
        groceries,
        transport,
        null,
      ]);
    });

    test(
      'leaves out sums of zero and payments, and says when it estimates',
      () {
        final sums = Statistics.of([
          expense('1', day: '2026-11-01', payer: alice, shares: {alice: 0}),
          expense(
            '2',
            day: '2026-10-01',
            payer: bob,
            rateSource: 'estimate',
            shares: {bob: 700},
          ),
        ], const StatisticsFilter());

        expect(sums.months.map((m) => m.month), ['2026-10']);
        expect(sums.categories, const [CategorySum(null, 700)]);
        expect(sums.members, const [MemberSum(bob, paid: 700, share: 700)]);
        expect(sums.estimated, isTrue);
      },
    );

    test('nothing counted gives empty statistics', () {
      final sums = Statistics.of(const [], const StatisticsFilter());
      expect(sums.total, 0);
      expect(sums.categories, isEmpty);
      expect(sums.months, isEmpty);
      expect(sums.members, isEmpty);
    });
  });

  group('fillMonths', () {
    test('adds the months without spending between the first and the last', () {
      final filled = fillMonths(
        [month('2026-10', 500), month('2027-01', 300)],
        const StatisticsFilter(),
        today,
      );
      expect(filled.map((m) => (m.month, m.amount)), [
        ('2026-10', 500),
        ('2026-11', 0),
        ('2026-12', 0),
        ('2027-01', 300),
      ]);
    });

    test('widens to the period, but not past the current month', () {
      final filled = fillMonths(
        [month('2026-09', 500)],
        const StatisticsFilter(from: '2026-07-14', to: '2027-03-31'),
        today,
      );
      expect(filled.map((m) => m.month), [
        '2026-07',
        '2026-08',
        '2026-09',
        '2026-10',
        '2026-11',
      ]);
    });

    test('keeps months in the future that have spending', () {
      final filled = fillMonths(
        [month('2027-02', 100)],
        const StatisticsFilter(from: '2026-12-01'),
        today,
      );
      expect(filled.map((m) => m.month), ['2026-12', '2027-01', '2027-02']);
    });

    test('widens at most a year each way, whatever year is typed', () {
      final filled = fillMonths(
        [month('2026-10', 100)],
        const StatisticsFilter(from: '1026-01-01'),
        today,
      );
      expect(filled, hasLength(maxWidenMonths + 2));
      expect(filled.first.month, '2025-10');
    });

    test('has nothing to fill without spending', () {
      expect(fillMonths(const [], const StatisticsFilter(), today), isEmpty);
    });
  });
}
