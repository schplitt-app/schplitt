import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;

  setUp(() {
    db = memoryDatabase();
    store = SyncStore(db, () => DateTime.utc(2026, 11, 15));
  });
  tearDown(() => db.close());

  Future<List<String>> expenseIds() async => [
    for (final row in await db.select(db.expenses).get()) row.id,
  ];

  Future<ExpenseRow> expense(String id) =>
      (db.select(db.expenses)..where((e) => e.id.equals(id))).getSingle();

  Mutation deletion(String expenseId, {int version = 1}) =>
      Mutation.deleteExpense(
        groupId: groupId,
        expenseId: expenseId,
        version: version,
      );

  group('applyPull', () {
    test('stores the group, its members and entries', () async {
      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(uuid(10))],
            payments: [paymentJson(uuid(20))],
            complete: true,
          ),
        ),
      );

      final group = await db.select(db.groups).getSingle();
      expect(group.name, 'Rom 2027');
      expect(group.myRole, 'owner');
      expect(group.cursor, '10');
      expect(await db.select(db.members).get(), hasLength(2));
      expect((await expense(uuid(10))).spentOn, '2026-11-14');
      expect(await db.select(db.expenseShares).get(), hasLength(2));
      expect(await db.select(db.payments).get(), hasLength(1));
    });

    test('applies changes and deletions incrementally', () async {
      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(uuid(10)), expenseJson(uuid(11))],
            complete: true,
          ),
        ),
      );

      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(uuid(10), title: 'Pasta', version: 2)],
            deletedExpenseIds: [uuid(11)],
            cursor: '20',
          ),
        ),
      );

      expect(await expenseIds(), [uuid(10)]);
      expect((await expense(uuid(10))).title, 'Pasta');
      expect(await db.select(db.expenseShares).get(), hasLength(2));
    });

    test('a complete pull replaces what was stored', () async {
      await store.applyPull(
        pullOf(pullJson(expenses: [expenseJson(uuid(10))], complete: true)),
      );

      await store.applyPull(
        pullOf(pullJson(expenses: [expenseJson(uuid(12))], complete: true)),
      );

      expect(await expenseIds(), [uuid(12)]);
    });

    test('members and categories that are gone are removed', () async {
      await store.applyPull(
        pullOf(
          pullJson(
            categories: [
              {'id': uuid(50), 'key': 'groceries', 'version': 1},
              {'id': uuid(51), 'name': 'Ski pass', 'version': 1},
            ],
          ),
        ),
      );

      await store.applyPull(
        pullOf(
          pullJson(
            group: groupJson(members: [memberJson(alice, 'Alice')]),
            categories: [
              {'id': uuid(50), 'key': 'groceries', 'version': 1},
            ],
          ),
        ),
      );

      expect(await db.select(db.members).get(), hasLength(1));
      expect(await db.select(db.categories).get(), hasLength(1));
    });

    test('leaves alone what the outbox still changes', () async {
      await store.applyPull(
        pullOf(pullJson(expenses: [expenseJson(uuid(10))], complete: true)),
      );
      await store.enqueue(deletion(uuid(10)));

      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(uuid(10), title: 'Pasta', version: 2)],
            cursor: '20',
          ),
        ),
      );
      await store.applyPull(pullOf(pullJson(complete: true)));

      expect((await expense(uuid(10))).title, 'Pizza');
    });
    test('every group keeps the built-in categories', () async {
      const groceries = '00000000-0000-7000-8000-000000000001';
      final builtIn = {
        'id': groceries,
        'key': 'groceries',
        'name': null,
        'createdBy': null,
        'version': 1,
      };
      final other = uuid(101);
      await store.applyPull(
        pullOf(pullJson(categories: [builtIn], complete: true)),
      );
      await store.applyPull(
        pullOf(
          pullJson(
            group: groupJson(id: other),
            categories: [builtIn],
            complete: true,
          ),
        ),
      );

      final rows = await db.select(db.categories).get();
      expect([
        for (final row in rows) (row.groupId, row.id),
      ], unorderedEquals([(groupId, groceries), (other, groceries)]));
    });
  });

  group('settle', () {
    setUp(() async {
      await store.applyPull(
        pullOf(pullJson(expenses: [expenseJson(uuid(10))], complete: true)),
      );
    });

    test('takes applied mutations out of the outbox', () async {
      final mutation = deletion(uuid(10));
      await store.enqueue(mutation);
      final batch = await store.nextBatch(100);

      await store.settle(batch, {mutation.id: const Applied()});

      expect(await store.nextBatch(100), isEmpty);
      expect(await db.select(db.syncIssues).get(), isEmpty);
    });

    test('keeps mutations the server did not answer for', () async {
      await store.enqueue(deletion(uuid(10)));
      final batch = await store.nextBatch(100);

      await store.settle(batch, {});

      expect(await store.nextBatch(100), hasLength(1));
    });

    test('drops creations that happened before (id_taken)', () async {
      final mutation = deletion(uuid(10));
      await store.enqueue(mutation);

      await store.settle(await store.nextBatch(100), {
        mutation.id: const Refused(status: 409, code: 'id_taken'),
      });

      expect(await store.nextBatch(100), isEmpty);
      expect(await db.select(db.syncIssues).get(), isEmpty);
    });

    test(
      'keeps refused mutations as issues and pulls the group anew',
      () async {
        final mutation = deletion(uuid(10));
        await store.enqueue(mutation);

        await store.settle(await store.nextBatch(100), {
          mutation.id: const Refused(status: 409, code: 'version_conflict'),
        });

        final issue = await db.select(db.syncIssues).getSingle();
        expect(issue.mutationId, mutation.id);
        expect(issue.code, 'version_conflict');
        expect(issue.entityId, uuid(10));
        expect(await store.cursorOf(groupId), isNull);
        expect(await store.nextBatch(100), isEmpty);
      },
    );
  });

  group('chaining', () {
    Mutation rename(String name, {int version = 1}) => Mutation.renameCategory(
      groupId: groupId,
      categoryId: uuid(50),
      category: RenameCategoryRequest(
        (b) => b
          ..version = version
          ..name = name,
      ),
    );

    test('a batch ends before a second change to the same object', () async {
      await store.enqueue(deletion(uuid(10)));
      await store.enqueue(rename('Ski'));
      await store.enqueue(rename('Skipass'));
      await store.enqueue(deletion(uuid(11)));

      final batch = await store.nextBatch(100);

      expect(
        [for (final row in batch) row.type],
        ['deleteExpense', 'renameCategory'],
      );
    });

    test('a later change is based on the version the first one made', () async {
      final first = rename('Ski', version: 4);
      await store.enqueue(first);
      await store.enqueue(rename('Skipass', version: 4));

      await store.settle(await store.nextBatch(100), {
        first.id: const Applied(),
      });

      final next = Mutation.fromJson((await store.nextBatch(100)).single.body);
      expect(next.request!['name'], 'Skipass');
      expect(next.version, 5);
    });

    test('changes to something new start from version 1', () async {
      final add = Mutation.addCategory(
        groupId: groupId,
        categoryId: uuid(50),
        category: AddCategoryRequest((b) => b.name = 'Ski'),
      );
      await store.enqueue(add);
      await store.enqueue(rename('Skipass', version: 0));

      await store.settle(await store.nextBatch(100), {add.id: const Applied()});

      final next = Mutation.fromJson((await store.nextBatch(100)).single.body);
      expect(next.version, 1);
    });
  });

  test('a sync cannot write once the store was emptied', () async {
    final run = store.forSync();

    await db.clear();

    await expectLater(
      run.applyPull(pullOf(pullJson(complete: true))),
      throwsA(isA<StaleSyncException>()),
    );
    expect(await db.select(db.groups).get(), isEmpty);
    // A new run writes again.
    await store.forSync().applyPull(pullOf(pullJson(complete: true)));
    expect(await db.select(db.groups).get(), hasLength(1));
  });

  group('issues', () {
    Future<Mutation> refuse(
      Mutation mutation, {
      Refused outcome = const Refused(status: 409, code: 'version_conflict'),
    }) async {
      await store.enqueue(mutation);
      await store.settle(await store.nextBatch(100), {mutation.id: outcome});
      return mutation;
    }

    test(
      'an estimate the server refuses goes again with a typed rate',
      () async {
        final refused = await refuse(
          Mutation.createPayment(
            groupId: groupId,
            paymentId: uuid(21),
            payment: CreatePaymentRequest(
              (b) => b
                ..fromMemberId = alice
                ..toMemberId = bruno
                ..amount = 1000
                ..currency = 'CHF'
                ..paidOn = Date(2026, 11, 14),
            ),
          ),
          outcome: const Refused(status: 422, code: 'exchange_rate_required'),
        );

        expect(await store.reapplyIssueWithRate(refused.id, '1.06'), isTrue);

        final queued = Mutation.fromJson(
          (await store.nextBatch(100)).single.body,
        );
        expect(queued.type, MutationType.createPayment);
        expect(queued.entityId, uuid(21));
        expect(queued.id, isNot(refused.id));
        expect(queued.request?['exchangeRate'], '1.06');
        expect(queued.request?['amount'], 1000);
        expect(await db.select(db.syncIssues).get(), isEmpty);
      },
    );

    test('a deletion takes no rate', () async {
      final refused = await refuse(deletion(uuid(10)));

      expect(await store.reapplyIssueWithRate(refused.id, '1.06'), isFalse);
      expect(await db.select(db.syncIssues).get(), hasLength(1));
    });

    test('reapplying queues the change on the current version', () async {
      final refused = await refuse(deletion(uuid(10)));
      await store.applyPull(
        pullOf(
          pullJson(
            expenses: [expenseJson(uuid(10), version: 3)],
            complete: true,
          ),
        ),
      );

      expect(await store.reapplyIssue(refused.id), isTrue);

      final queued = Mutation.fromJson(
        (await store.nextBatch(100)).single.body,
      );
      expect(queued.type, MutationType.deleteExpense);
      expect(queued.body['version'], 3);
      expect(queued.id, isNot(refused.id));
      expect(await db.select(db.syncIssues).get(), isEmpty);
    });

    test('what is gone cannot be reapplied', () async {
      final refused = await refuse(deletion(uuid(10)));
      await store.applyPull(pullOf(pullJson(complete: true)));

      expect(await store.reapplyIssue(refused.id), isFalse);
      expect(await db.select(db.syncIssues).get(), hasLength(1));
    });

    test('dismissing forgets the issue', () async {
      final refused = await refuse(deletion(uuid(10)));

      await store.dismissIssue(refused.id);

      expect(await db.select(db.syncIssues).get(), isEmpty);
    });
  });

  test('dropping a group forgets everything in it', () async {
    await store.applyPull(
      pullOf(
        pullJson(
          expenses: [expenseJson(uuid(10))],
          payments: [paymentJson(uuid(20))],
          complete: true,
        ),
      ),
    );
    await store.enqueue(deletion(uuid(10)));

    await store.keepOnly({});

    expect(await db.select(db.groups).get(), isEmpty);
    expect(await db.select(db.members).get(), isEmpty);
    expect(await db.select(db.expenses).get(), isEmpty);
    expect(await db.select(db.expenseShares).get(), isEmpty);
    expect(await db.select(db.payments).get(), isEmpty);
    expect(await store.nextBatch(100), isEmpty);
  });

  group('owner', () {
    test('another user empties the store', () async {
      await db.claimFor('alice');
      await store.applyPull(pullOf(pullJson(complete: true)));
      await store.enqueue(deletion(uuid(10)));

      await db.claimFor('bruno');

      expect(await db.select(db.groups).get(), isEmpty);
      expect(await store.nextBatch(100), isEmpty);
      expect(await db.owner(), 'bruno');
    });

    test('the same user keeps unpushed changes', () async {
      await db.claimFor('alice');
      await store.enqueue(deletion(uuid(10)));

      await db.claimFor('alice');

      expect(await store.nextBatch(100), hasLength(1));
    });
  });
}
