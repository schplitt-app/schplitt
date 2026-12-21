import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/db/bundled.dart';

void main() {
  late File file;

  setUp(() {
    final directory = Directory.systemTemp.createTempSync('schplitt-db');
    addTearDown(() => directory.deleteSync(recursive: true));
    file = File('${directory.path}/store.sqlite');
  });

  /// Makes the current store look like version 6: not known whether the
  /// server lets groups delete built-in categories.
  Future<void> asVersion6(AppDatabase db) async {
    await db.customStatement('ALTER TABLE "groups" DROP COLUMN category_icons');
    await db.customStatement('ALTER TABLE outbox DROP COLUMN cleared_ids');
    await db.customStatement('ALTER TABLE categories DROP COLUMN icon');
    await db.customStatement('ALTER TABLE categories DROP COLUMN template');
    await db.customStatement('PRAGMA user_version = 6');
  }

  /// Makes the current store look like version 5: no AI setting.
  Future<void> asVersion5(AppDatabase db) async {
    await asVersion6(db);
    await db.customStatement('ALTER TABLE "groups" DROP COLUMN ai_access');
    await db.customStatement('PRAGMA user_version = 5');
  }

  /// Makes the current store look like version 4: no local groups.
  Future<void> asVersion4(AppDatabase db) async {
    await asVersion5(db);
    await db.customStatement('ALTER TABLE "groups" DROP COLUMN local');
    await db.customStatement('PRAGMA user_version = 4');
  }

  /// Makes the current store look like version 2: one payer per expense,
  /// in `expenses.payer_id`.
  Future<void> asVersion2(AppDatabase db) async {
    await asVersion4(db);
    await db.customStatement('DROP TABLE expense_payers');
    await db.customStatement(
      "ALTER TABLE expenses ADD COLUMN payer_id TEXT NOT NULL DEFAULT ''",
    );
    await db.customStatement('PRAGMA user_version = 2');
  }

  Future<int> versionOf(AppDatabase db) async {
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    return version.data.values.single as int;
  }

  test('a store of version 1 gets the receipt upload queue', () async {
    final old = AppDatabase(NativeDatabase(file));
    await asVersion2(old);
    await old.customStatement('DROP TABLE receipt_uploads');
    await old.customStatement('PRAGMA user_version = 1');
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await upgraded.select(upgraded.receiptUploads).get(), isEmpty);
    expect(await versionOf(upgraded), AppDatabase.latestVersion);
  });

  test('a store of version 2 keeps each payer with the whole amount, also '
      'in changes not pushed yet', () async {
    final old = AppDatabase(NativeDatabase(file));
    await asVersion2(old);
    await old.customStatement(
      'INSERT INTO groups (id, name, base_currency, version, me, my_role, '
      'members_can_invite, members_can_manage_members, '
      'members_can_edit_all_entries, pulled_at) '
      "VALUES ('g', 'Rom', 'EUR', 1, 'a', 'owner', 1, 1, 1, 0)",
    );
    await old.customStatement(
      'INSERT INTO expenses (id, group_id, title, spent_on, amount, currency, '
      'exchange_rate, rate_source, base_amount, payer_id, split_method, '
      "version) VALUES ('e', 'g', 'Pizza', '2026-11-14', 10000, 'CHF', "
      "'1.0712', 'ecb', 10712, 'b', 'equal', 1)",
    );
    final created = {
      'type': 'createExpense',
      'id': 'm1',
      'groupId': 'g',
      'expenseId': 'e',
      'expense': {
        'title': 'Pizza',
        'amount': 4000,
        'payerId': 'b',
        'splitMethod': 'equal',
      },
    };
    final deleted = {
      'type': 'deletePayment',
      'id': 'm2',
      'groupId': 'g',
      'paymentId': 'p',
      'version': 1,
    };
    for (final (seq, body) in [(1, created), (2, deleted)]) {
      await old.customStatement(
        'INSERT INTO outbox (seq, mutation_id, group_id, entity_id, type, '
        "body, created_at) VALUES (?, ?, 'g', 'e', ?, ?, 0)",
        [seq, body['id'], body['type'], jsonEncode(body)],
      );
    }
    await old.customStatement(
      'INSERT INTO sync_issues (mutation_id, group_id, entity_id, type, '
      "body, status, occurred_at) VALUES ('m3', 'g', 'e', 'updateExpense', "
      '?, 409, 0)',
      [
        jsonEncode({
          'type': 'updateExpense',
          'id': 'm3',
          'expense': {'amount': 2500, 'payerId': 'a'},
        }),
      ],
    );
    // A body that is no mutation stays as it is.
    await old.customStatement(
      'INSERT INTO sync_issues (mutation_id, group_id, entity_id, type, '
      "body, status, occurred_at) VALUES ('m4', 'g', 'e', 'createExpense', "
      "'kaputt', 422, 0)",
    );
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await versionOf(upgraded), AppDatabase.latestVersion);
    final [payer] = await upgraded.select(upgraded.expensePayers).get();
    expect(
      (payer.expenseId, payer.memberId, payer.amount, payer.baseAmount),
      ('e', 'b', 10000, 10712),
    );
    final expense = await upgraded.select(upgraded.expenses).getSingle();
    expect(expense.baseAmount, 10712);

    final outbox = [
      for (final row in await upgraded.select(upgraded.outbox).get())
        jsonDecode(row.body),
    ];
    expect(outbox, [
      {
        ...created,
        'expense': {
          'title': 'Pizza',
          'amount': 4000,
          'splitMethod': 'equal',
          'payers': [
            {'memberId': 'b', 'amount': 4000},
          ],
        },
      },
      deleted,
    ]);
    final [issue, broken] = await (upgraded.select(
      upgraded.syncIssues,
    )..orderBy([(i) => OrderingTerm.asc(i.mutationId)])).get();
    expect(broken.body, 'kaputt');
    expect((jsonDecode(issue.body) as Map)['expense'], {
      'amount': 2500,
      'payers': [
        {'memberId': 'a', 'amount': 2500},
      ],
    });
  });

  test('a store of version 3 keeps its categories, now per group', () async {
    final old = AppDatabase(NativeDatabase(file));
    await asVersion4(old);
    await old.customStatement(
      'INSERT INTO groups (id, name, base_currency, version, me, my_role, '
      'members_can_invite, members_can_manage_members, '
      'members_can_edit_all_entries, pulled_at) '
      "VALUES ('g', 'Rom', 'EUR', 1, 'a', 'owner', 1, 1, 1, 0), "
      "('h', 'Oslo', 'NOK', 1, 'a', 'owner', 1, 1, 1, 0)",
    );
    // As version 3 had it: one row per ID.
    await old.customStatement('DROP TABLE categories');
    await old.customStatement(
      'CREATE TABLE categories (id TEXT NOT NULL PRIMARY KEY, '
      'group_id TEXT NOT NULL REFERENCES "groups" (id), key TEXT, name TEXT, '
      'created_by TEXT, version INTEGER NOT NULL)',
    );
    await old.customStatement(
      "INSERT INTO categories (id, group_id, key, version) VALUES ('c', 'g', "
      "'groceries', 1)",
    );
    await old.customStatement('PRAGMA user_version = 3');
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await versionOf(upgraded), AppDatabase.latestVersion);
    await upgraded
        .into(upgraded.categories)
        .insert(
          CategoriesCompanion.insert(
            id: 'c',
            groupId: 'h',
            key: const Value('groceries'),
            version: 1,
          ),
        );
    final rows = await upgraded.select(upgraded.categories).get();
    expect([
      for (final row in rows) (row.groupId, row.id),
    ], unorderedEquals([('g', 'c'), ('h', 'c')]));
  });

  test('a store of version 5 learns the AI level from the next pull', () async {
    final old = AppDatabase(NativeDatabase(file));
    await asVersion5(old);
    await old.customStatement(
      'INSERT INTO groups (id, name, base_currency, version, me, my_role, '
      'members_can_invite, members_can_manage_members, '
      'members_can_edit_all_entries, pulled_at) '
      "VALUES ('g', 'Rom', 'EUR', 1, 'a', 'owner', 1, 1, 1, 0)",
    );
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await versionOf(upgraded), AppDatabase.latestVersion);
    final group = await upgraded.select(upgraded.groups).getSingle();
    expect(group.aiAccess, isNull);
  });

  test('a store of version 4 gets local groups and the bundled '
      'currencies', () async {
    final old = AppDatabase(NativeDatabase(file));
    await asVersion4(old);
    await old.customStatement(
      'INSERT INTO groups (id, name, base_currency, version, me, my_role, '
      'members_can_invite, members_can_manage_members, '
      'members_can_edit_all_entries, pulled_at) '
      "VALUES ('g', 'Rom', 'EUR', 1, 'a', 'owner', 1, 1, 1, 0)",
    );
    await old.customStatement('DELETE FROM currencies');
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    expect(await versionOf(upgraded), AppDatabase.latestVersion);
    final group = await upgraded.select(upgraded.groups).getSingle();
    expect(group.local, isFalse);
    final currencies = await upgraded.select(upgraded.currencies).get();
    expect(currencies, hasLength(bundledCurrencies.length));
  });

  test('a store of version 6 turns the built-in categories of groups on '
      'the device into their own, and pulls the others whole', () async {
    final old = AppDatabase(NativeDatabase(file));
    await asVersion6(old);
    for (final (id, local) in [('l', 1), ('s', 0)]) {
      await old.customStatement(
        'INSERT INTO groups (id, name, base_currency, version, me, my_role, '
        'members_can_invite, members_can_manage_members, '
        'members_can_edit_all_entries, local, cursor, pulled_at) '
        "VALUES ('$id', 'Rom', 'EUR', 1, 'a', 'owner', 1, 1, 1, $local, "
        "'9', 0)",
      );
    }
    for (final (group, id, key, name) in [
      ('l', 'b1', 'groceries', null),
      ('l', 'b8', 'rent', null),
      ('l', 'own', null, 'miete'),
      ('s', 'b1', 'groceries', null),
    ]) {
      await old.customStatement(
        'INSERT INTO categories (id, group_id, key, name, version) '
        'VALUES (?, ?, ?, ?, 1)',
        [id, group, key, name],
      );
    }
    for (final (id, category) in [('e1', 'b1'), ('e2', 'b8')]) {
      await old.customStatement(
        'INSERT INTO expenses (id, group_id, title, category_id, spent_on, '
        'amount, currency, base_amount, split_method, version) '
        "VALUES (?, 'l', 'Pizza', ?, '2026-11-14', 100, 'EUR', 100, "
        "'equal', 1)",
        [id, category],
      );
    }
    await old.close();

    final upgraded = AppDatabase(NativeDatabase(file), language: () => 'de');
    addTearDown(upgraded.close);
    expect(await versionOf(upgraded), AppDatabase.latestVersion);
    final local = await (upgraded.select(
      upgraded.categories,
    )..where((c) => c.groupId.equals('l'))).get();
    expect(local.every((c) => c.key == null), isTrue);
    final names = {for (final c in local) c.name: c};
    expect(names.keys, unorderedEquals(['Lebensmittel', 'miete']));
    expect(names['Lebensmittel']!.icon, 'basket');
    expect(names['Lebensmittel']!.template, 'groceries');
    // The own "miete" takes the copy's place.
    expect(names['miete']!.template, 'rent');
    final expenses = {
      for (final e in await upgraded.select(upgraded.expenses).get())
        e.id: e.categoryId,
    };
    // The rent goes to the group's own category of that name.
    expect(expenses, {'e1': names['Lebensmittel']!.id, 'e2': 'own'});
    final groups = {
      for (final g in await upgraded.select(upgraded.groups).get())
        g.id: g.cursor,
    };
    expect(groups, {'l': '9', 's': null});
    expect(
      (await upgraded.select(upgraded.groups).get()).first.categoryIcons,
      isFalse,
    );
  });
}
