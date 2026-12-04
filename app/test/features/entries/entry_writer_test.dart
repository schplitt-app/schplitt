import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/domain/split.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/sync_fixtures.dart';

const units = {'EUR': 2, 'CHF': 2, 'JPY': 0};

void main() {
  late AppDatabase db;
  late SyncStore store;
  late EntryWriter writer;
  late GroupRow rom;

  setUp(() async {
    db = memoryDatabase();
    store = SyncStore(db, () => DateTime.utc(2026, 11, 15));
    writer = EntryWriter(db, store);
    await store.replaceCurrencies([
      for (final (code, units) in [('EUR', 2), ('CHF', 2), ('JPY', 0)])
        CurrencyResponse(
          (b) => b
            ..code = code
            ..minorUnits = units,
        ),
    ]);
    await store.applyPull(
      pullOf(pullJson(expenses: [expenseJson(uuid(10))], complete: true)),
    );
    rom = await db.select(db.groups).getSingle();
  });
  tearDown(() => db.close());

  Future<List<Map<String, Object?>>> outbox() async => [
    for (final row in await db.select(db.outbox).get())
      jsonDecode(row.body) as Map<String, Object?>,
  ];

  Future<ExpenseRow> expense(String id) =>
      (db.select(db.expenses)..where((e) => e.id.equals(id))).getSingle();

  Future<Map<String, (int, int)>> payers(String id) async => {
    for (final payer in await (db.select(
      db.expensePayers,
    )..where((p) => p.expenseId.equals(id))).get())
      payer.memberId: (payer.amount, payer.baseAmount),
  };

  Future<Map<String, (int, int)>> shares(String id) async => {
    for (final share in await (db.select(
      db.expenseShares,
    )..where((s) => s.expenseId.equals(id))).get())
      share.memberId: (share.amount, share.baseAmount),
  };

  ExpenseDraft draft({
    String title = 'Museum',
    int amount = 3001,
    String currency = 'EUR',
    RateReady rate = const RateReady(),
    SplitKind method = SplitKind.equal,
    SplitOk? split,
    Map<String, int>? paid,
  }) => ExpenseDraft(
    title: title,
    categoryId: null,
    spentOn: '2026-11-15',
    amount: amount,
    currency: currency,
    rate: rate,
    payers: paid ?? {bruno: amount},
    method: method,
    split:
        split ??
        previewSplit(
          method,
          amount,
          [(member: alice, value: ''), (member: bruno, value: '')],
          2,
          'de',
        ) as SplitOk,
    note: 'Eintritt',
  );

  group('saveExpense', () {
    test('queues the creation and shows the expense at once', () async {
      final id = await writer.saveExpense(rom, minorUnits: units, draft());

      final [mutation] = await outbox();
      expect(mutation['type'], 'createExpense');
      expect(mutation['expenseId'], id);
      // Fields left out count as null on the server (`serde(default)`).
      expect(mutation['expense'], {
        'title': 'Museum',
        'spentOn': '2026-11-15',
        'amount': 3001,
        'currency': 'EUR',
        'payers': [
          {'memberId': bruno, 'amount': 3001},
        ],
        'splitMethod': 'equal',
        'shares': [
          {'memberId': alice},
          {'memberId': bruno},
        ],
        'note': 'Eintritt',
      });

      final row = await expense(id);
      expect(row.baseAmount, 3001);
      expect(row.createdBy, alice);
      expect(row.version, 0);
      // The leftover cent goes to the lower ID, as on the server.
      expect(await payers(id), {bruno: (3001, 3001)});
      expect(await shares(id), {alice: (1501, 1501), bruno: (1500, 1500)});
    });

    test('converts with the rate it will be stored with', () async {
      final id = await writer.saveExpense(
        rom,
        minorUnits: units,
        draft(
          amount: 10000,
          currency: 'CHF',
          rate: const RateReady(rate: '1.0712', origin: RateOrigin.estimate),
          paid: {alice: 6000, bruno: 4000},
        ),
      );

      final [mutation] = await outbox();
      // The server sets the day's ECB rate itself.
      expect((mutation['expense']! as Map)['exchangeRate'], isNull);
      final row = await expense(id);
      expect(row.baseAmount, 10712);
      expect(row.exchangeRate, '1.0712');
      expect(row.rateSource, 'estimate');
      // Payers convert like shares: 6427.2 and 4284.8.
      expect(await payers(id), {alice: (6000, 6427), bruno: (4000, 4285)});
      expect(await shares(id), {alice: (5000, 5356), bruno: (5000, 5356)});
    });

    test('bases a change on the stored version, which pulls leave alone '
        'until it is sent', () async {
      final stored = await expense(uuid(10));
      await writer.saveExpense(
        rom,
        minorUnits: units,
        draft(),
        existing: stored,
      );
      await writer.saveExpense(
        rom,
        minorUnits: units,
        draft(title: 'Museum und Café'),
        existing: await expense(uuid(10)),
      );

      final versions = [
        for (final m in await outbox())
          ((m['expense']! as Map)['version'], (m['expense']! as Map)['title']),
      ];
      expect(versions, [(1, 'Museum'), (1, 'Museum und Café')]);

      // A pull of the old state does not undo the change shown.
      await store.applyPull(
        pullOf(pullJson(expenses: [expenseJson(uuid(10))])),
      );
      expect((await expense(uuid(10))).title, 'Museum und Café');

      // Once the first is applied, the second follows its version.
      final batch = await store.nextBatch(100);
      await store.settle(batch, {batch.single.mutationId: const Applied()});
      final [next] = await outbox();
      expect((next['expense']! as Map)['version'], 2);
    });

    test('sends the values of weighted splits', () async {
      final split = previewSplit(
        SplitKind.shares,
        900,
        [(member: alice, value: '2'), (member: bruno, value: '1')],
        0,
        'de',
      ) as SplitOk;
      final id = await writer.saveExpense(
        rom,
        minorUnits: units,
        draft(
          amount: 900,
          currency: 'JPY',
          method: SplitKind.shares,
          split: split,
          rate: const RateReady(
            send: '0.0061',
            rate: '0.0061',
            origin: RateOrigin.manual,
          ),
        ),
      );

      final [mutation] = await outbox();
      final request = mutation['expense']! as Map;
      expect(request['exchangeRate'], '0.0061');
      expect(request['shares'], [
        {'memberId': alice, 'value': 2},
        {'memberId': bruno, 'value': 1},
      ]);
      // 900 JPY at 0.0061 is 5.49 EUR, split 2 : 1.
      expect((await expense(id)).baseAmount, 549);
      expect(await shares(id), {alice: (600, 366), bruno: (300, 183)});
    });
  });

  test('bases a change on the version stored when it is saved', () async {
    final id = await writer.saveExpense(rom, draft(), minorUnits: units);
    // The form opened before the creation went out.
    final opened = await expense(id);
    final batch = await store.nextBatch(100);
    await store.settle(batch, {batch.single.mutationId: const Applied()});
    await store.applyPull(
      pullOf(pullJson(expenses: [expenseJson(uuid(10)), expenseJson(id)])),
    );

    await writer.saveExpense(
      rom,
      draft(title: 'Museum und Café'),
      minorUnits: units,
      existing: opened,
    );
    final [mutation] = await outbox();
    expect((mutation['expense']! as Map)['version'], 1);
  });

  test('refuses to bring back what a sync deleted meanwhile', () async {
    final opened = await expense(uuid(10));
    await store.applyPull(pullOf(pullJson(deletedExpenseIds: [uuid(10)])));

    await expectLater(
      writer.saveExpense(rom, draft(), minorUnits: units, existing: opened),
      throwsA(isA<EntryGoneException>()),
    );
    await expectLater(
      writer.deleteExpense(rom, opened),
      throwsA(isA<EntryGoneException>()),
    );
    expect(await outbox(), isEmpty);
    expect(await db.select(db.expenses).get(), isEmpty);
  });

  test('deleteExpense queues the deletion and hides the expense', () async {
    await writer.deleteExpense(rom, await expense(uuid(10)));

    final [mutation] = await outbox();
    expect(mutation['type'], 'deleteExpense');
    expect(mutation['version'], 1);
    expect(await db.select(db.expenses).get(), isEmpty);
    expect(await db.select(db.expenseShares).get(), isEmpty);
  });

  group('payments', () {
    test('are recorded and deleted like expenses', () async {
      final id = await writer.savePayment(
        rom,
        minorUnits: units,
        PaymentDraft(
          fromMemberId: bruno,
          toMemberId: alice,
          amount: 2000,
          currency: 'CHF',
          rate: const RateReady(
            send: '1.1',
            rate: '1.1',
            origin: RateOrigin.manual,
          ),
          paidOn: '2026-11-16',
          note: null,
        ),
      );
      final row = await (db.select(
        db.payments,
      )..where((p) => p.id.equals(id))).getSingle();
      expect(row.baseAmount, 2200);
      expect(row.version, 0);

      await writer.deletePayment(rom, row);
      final mutations = await outbox();
      expect(
        [for (final m in mutations) m['type']],
        ['createPayment', 'deletePayment'],
      );
      expect(mutations.first['payment'], {
        'fromMemberId': bruno,
        'toMemberId': alice,
        'amount': 2000,
        'currency': 'CHF',
        'exchangeRate': '1.1',
        'paidOn': '2026-11-16',
      });
      expect(await db.select(db.payments).get(), isEmpty);
    });
  });

  group('estimate', () {
    Map<String, Object?> ecbExpense(String id, String day, String rate) => {
      ...expenseJson(id, spentOn: day, currency: 'CHF', amount: 1000),
      'exchangeRate': rate,
      'rateSource': 'ecb',
    };

    test('takes the latest ECB rate stored for the currency', () async {
      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [
              ecbExpense(uuid(11), '2026-11-02', '1.06'),
              ecbExpense(uuid(12), '2026-11-09', '1.07'),
              // Typed rates say nothing about the ECB.
              expenseJson(uuid(13), spentOn: '2026-11-12', currency: 'CHF'),
            ],
          ),
        ),
      );

      expect(await writer.estimate('CHF', 'EUR'), (
        rate: '1.07',
        date: '2026-11-09',
      ));
      expect(await writer.estimate('CHF', 'USD'), isNull);
      expect(await writer.estimate('JPY', 'EUR'), isNull);
    });
  });
}
