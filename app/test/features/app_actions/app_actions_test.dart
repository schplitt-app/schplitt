import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/app_actions/data/app_actions.dart';
import 'package:schplitt/features/app_actions/data/app_actions_channel.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt_api/schplitt_api.dart';

import '../../helpers/sync_fixtures.dart';

void main() {
  late AppDatabase db;
  late SyncStore store;
  late AppActions actions;
  var syncs = 0;
  var userAccess = AgentAccessDto.editOwn;

  setUp(() async {
    syncs = 0;
    userAccess = AgentAccessDto.editOwn;
    db = memoryDatabase();
    store = SyncStore(db, () => DateTime.utc(2026, 12, 12));
    await store.replaceCurrencies([
      for (final (code, units) in [('EUR', 2), ('JPY', 0)])
        CurrencyResponse(
          (b) => b
            ..code = code
            ..minorUnits = units,
        ),
    ]);
    // Rom: Alice paid 40 € that she and Bruno share, so she gets 20 €.
    await store.applyPull(
      pullOf(pullJson(expenses: [expenseJson(uuid(10))], complete: true)),
    );
    actions = AppActions(
      db,
      GroupsRepository(db),
      EntryWriter(db, store),
      sync: () => syncs++,
      signedIn: () => true,
      userAccess: () async => userAccess,
      clock: () => DateTime(2026, 12, 12, 18),
    );
  });
  tearDown(() => db.close());

  Future<void> addGroup(String id, String name) => store.applyPull(
    pullOf(
      pullJson(
        group: groupJson(id: id, name: name),
        complete: true,
      ),
    ),
  );

  test('lists the groups with the own balance as a decimal string', () async {
    expect(await actions.listGroups(), [
      {
        'id': groupId,
        'name': 'Rom 2027',
        'currency': 'EUR',
        'balance': '20.00',
      },
    ]);
  });

  test('records an expense the user paid, split among everyone', () async {
    final added = await actions.addExpense(title: ' Pizza ', amount: '42.50');
    expect(added, {
      'id': isA<String>(),
      'group': 'Rom 2027',
      'title': 'Pizza',
      'amount': '42.50',
      'currency': 'EUR',
      'sharedBy': 2,
    });
    expect(syncs, 1);
    final expense = await (db.select(
      db.expenses,
    )..where((e) => e.id.equals(added['id']! as String))).getSingle();
    expect((expense.amount, expense.spentOn), (4250, '2026-12-12'));
    final outbox = await db.select(db.outbox).get();
    final body = jsonDecode(outbox.single.body) as Map<String, Object?>;
    expect(body['type'], 'createExpense');
    // 20 € before, plus half of 42.50 € that Bruno owes now.
    expect((await actions.getBalance())['balance'], '41.25');
  });

  test('finds groups by name, ignoring case and taking parts', () async {
    await addGroup(uuid(200), 'Wohnung');
    expect((await actions.getBalance(group: 'wohnung'))['name'], 'Wohnung');
    expect((await actions.getBalance(group: 'rom'))['name'], 'Rom 2027');
    await expectLater(
      actions.getBalance(),
      throwsA(
        isA<AppActionException>()
            .having((e) => e.code, 'code', 'ambiguous')
            .having((e) => e.message, 'message', contains('Rom 2027, Wohnung')),
      ),
    );
    await expectLater(
      actions.getBalance(group: 'Paris'),
      throwsA(
        isA<AppActionException>().having((e) => e.code, 'code', 'not_found'),
      ),
    );
  });

  test("keeps to the user's own level for AI agents", () async {
    userAccess = AgentAccessDto.read;
    expect((await actions.getBalance())['name'], 'Rom 2027');
    await expectLater(
      actions.addExpense(title: 'Pizza', amount: '10'),
      throwsA(
        isA<AppActionException>().having((e) => e.code, 'code', 'not_allowed'),
      ),
    );
    userAccess = AgentAccessDto.none;
    expect(await actions.listGroups(), isEmpty);
  });

  test("keeps to the group's level for AI agents", () async {
    await store.applyPull(
      pullOf(
        pullJson(
          group: {
            ...groupJson(id: uuid(400), name: 'Wohnung'),
            'aiAccess': 'read',
          },
          complete: true,
        ),
      ),
    );
    expect((await actions.getBalance(group: 'Wohnung'))['name'], 'Wohnung');
    await expectLater(
      actions.addExpense(title: 'Pizza', amount: '10', group: 'Wohnung'),
      throwsA(
        isA<AppActionException>().having((e) => e.code, 'code', 'not_allowed'),
      ),
    );
  });

  test('leaves out groups closed to AI agents', () async {
    await store.applyPull(
      pullOf(
        pullJson(
          group: {
            ...groupJson(id: uuid(300), name: 'Familie'),
            'aiAccess': 'none',
          },
          complete: true,
        ),
      ),
    );
    final closed = await (db.select(
      db.groups,
    )..where((g) => g.id.equals(uuid(300)))).getSingle();
    expect(closed.aiAccess, 'none');
    expect(
      [for (final group in await actions.listGroups()) group['name']],
      ['Rom 2027'],
    );
    await expectLater(
      actions.addExpense(title: 'Pizza', amount: '10', group: 'Familie'),
      throwsA(
        isA<AppActionException>().having((e) => e.code, 'code', 'not_found'),
      ),
    );
    // The only group the assistant may see needs no name.
    expect((await actions.getBalance())['name'], 'Rom 2027');
  });

  test('refuses what needs the app', () async {
    for (final (amount, currency) in [
      ('0', null),
      ('-5', null),
      ('12.345', null),
      ('zwölf', null),
      ('12', 'CHF'),
    ]) {
      await expectLater(
        actions.addExpense(title: 'Pizza', amount: amount, currency: currency),
        throwsA(
          isA<AppActionException>().having(
            (e) => e.code,
            'code',
            'invalid_argument',
          ),
        ),
        reason: '$amount $currency',
      );
    }
    await expectLater(
      actions.addExpense(title: '  ', amount: '12'),
      throwsA(isA<AppActionException>()),
    );
    expect(await db.select(db.outbox).get(), isEmpty);
  });

  test('answers the platform and reports errors with their code', () async {
    final channel = AppActionsChannel(actions);
    expect(await channel.handle(const MethodCall('listGroups')), hasLength(1));
    await expectLater(
      channel.handle(const MethodCall('getBalance', {'group': 'Paris'})),
      throwsA(
        isA<PlatformException>().having((e) => e.code, 'code', 'not_found'),
      ),
    );
    final added = await channel.handle(
      const MethodCall('addExpense', {'title': 'Eis', 'amount': '6'}),
    );
    expect((added! as Map)['amount'], '6.00');
  });
}
