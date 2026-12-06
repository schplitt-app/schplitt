import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/balances/domain/balances.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';

// The server's settlement tests (domain/settlement/tests.rs), so both
// suggest the same transfers.
void main() {
  String m(int n) => '0190a000-0000-7000-8000-${'$n'.padLeft(12, '0')}';

  ExpenseEntry expense(
    int payer,
    Map<int, int> shares, {
    String? source,
    Map<int, int>? paid,
  }) => ExpenseEntry(
    ExpenseRow(
      id: 'e${shares.hashCode}',
      groupId: 'g',
      title: 'x',
      spentOn: '2026-11-16',
      amount: 0,
      currency: 'EUR',
      rateSource: source,
      baseAmount: shares.values.fold(0, (a, b) => a + b),
      splitMethod: 'equal',
      version: 1,
    ),
    [
      for (final MapEntry(:key, :value)
          in (paid ?? {payer: shares.values.fold(0, (a, b) => a + b)}).entries)
        PayerRow(
          expenseId: 'e',
          memberId: m(key),
          amount: value,
          baseAmount: value,
        ),
    ],
    [
      for (final MapEntry(:key, :value) in shares.entries)
        ShareRow(
          expenseId: 'e',
          memberId: m(key),
          amount: value,
          baseAmount: value,
        ),
    ],
    pending: false,
  );

  PaymentEntry payment(int from, int to, int amount) => PaymentEntry(
    PaymentRow(
      id: 'p$from$to',
      groupId: 'g',
      fromMemberId: m(from),
      toMemberId: m(to),
      amount: amount,
      currency: 'EUR',
      baseAmount: amount,
      paidOn: '2026-11-16',
      version: 1,
    ),
    pending: false,
  );

  test('an expense credits the payer and debits the participants', () {
    final balances = Balances.of([
      expense(1, {1: 3000, 2: 3000, 3: 3000}),
    ]);
    expect(balances.of(m(1)), 6000);
    expect(balances.of(m(2)), -3000);
    expect(balances.of(m(3)), -3000);
    expect(balances.of(m(4)), 0);
    expect(balances.net, hasLength(3));
    expect(balances.estimated, isFalse);
  });

  test('an expense credits every payer with what they paid', () {
    final balances = Balances.of([
      expense(1, {1: 3000, 2: 3000, 3: 3000}, paid: {1: 6000, 2: 3000}),
    ]);
    expect(balances.of(m(1)), 3000);
    expect(balances.of(m(2)), 0);
    expect(balances.of(m(3)), -3000);
    expect(balances.net, hasLength(2));
  });

  test('settles with transfers to the creditor', () {
    final balances = Balances.of([
      expense(1, {1: 3000, 2: 3000, 3: 3000}),
    ]);
    expect(balances.transfers(), [
      Transfer(from: m(2), to: m(1), amount: 3000),
      Transfer(from: m(3), to: m(1), amount: 3000),
    ]);
  });

  test('payments reduce the debt', () {
    final balances = Balances.of([
      expense(1, {1: 3000, 2: 3000, 3: 3000}),
      payment(2, 1, 3000),
    ]);
    expect(balances.of(m(2)), 0);
    expect(balances.of(m(1)), 3000);
    expect(balances.transfers(), hasLength(1));
  });

  test('breaks ties by member ID', () {
    final balances = Balances.of([payment(1, 3, 100), payment(2, 4, 100)]);
    final [first, ...] = balances.transfers();
    expect(first, Transfer(from: m(3), to: m(1), amount: 100));
  });

  test('prefers creditors the debtor knows', () {
    // 1 to 4 had dinner paid by 1; 5 to 7 and 2, 3 had lunch paid by 5 and
    // 6. 4 pays 1, whom they know, not 5, who is owed more.
    final balances = Balances.of([
      expense(1, {1: 1000, 2: 1000, 3: 1000, 4: 1000}),
      expense(
        5,
        {5: 2000, 6: 2000, 7: 2000, 2: 2000, 3: 2000},
        paid: {5: 8000, 6: 2000},
      ),
    ]);
    final transfers = balances.transfers();
    expect(transfers.where((t) => t.from == m(4)), [
      Transfer(from: m(4), to: m(1), amount: 1000),
    ]);
    for (final transfer in transfers) {
      expect(balances.knows(transfer.from, transfer.to), isTrue);
    }
  });

  test('pays a stranger when nobody known is owed', () {
    final balances = Balances.of([payment(2, 1, 500), payment(3, 2, 500)]);
    expect(balances.transfers(), [Transfer(from: m(1), to: m(3), amount: 500)]);
  });

  test('settles uneven balances in at most n - 1 transfers', () {
    final balances = Balances.of([
      expense(1, {1: 1000, 2: 2500, 3: 500, 4: 4000}),
      expense(2, {1: 700, 2: 700, 3: 700}),
    ]);
    final transfers = balances.transfers();
    expect(transfers.length, lessThan(balances.net.length));
    final after = Map.of(balances.net);
    for (final t in transfers) {
      after[t.from] = after[t.from]! + t.amount;
      after[t.to] = after[t.to]! - t.amount;
    }
    expect(after.values, everyElement(0));
  });

  test('says when estimates count in', () {
    expect(
      Balances.of([
        expense(1, {1: 100, 2: 100}, source: 'estimate'),
      ]).estimated,
      isTrue,
    );
  });

  test('rows list current members, then removed ones with a balance', () {
    final balances = Balances.of([
      expense(1, {1: 1000, 2: 2000}),
      payment(4, 3, 500),
    ]);
    expect(balanceRows(balances, [m(1), m(2), m(5)], [m(3), m(4), m(6)]), [
      (m(1), 2000),
      (m(4), 500),
      (m(5), 0),
      (m(3), -500),
      (m(2), -2000),
    ]);
  });

  test('transfers the user takes part in come first', () {
    final transfers = [
      Transfer(from: m(2), to: m(3), amount: 1),
      Transfer(from: m(2), to: m(1), amount: 2),
      Transfer(from: m(4), to: m(3), amount: 3),
      Transfer(from: m(1), to: m(3), amount: 4),
    ];
    expect(sortTransfers(transfers, m(1)).map((t) => t.amount), [2, 4, 1, 3]);
  });
}
