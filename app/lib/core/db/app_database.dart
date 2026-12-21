import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:schplitt/core/db/bundled.dart';
import 'package:schplitt/core/db/tables.dart';
import 'package:uuid/uuid.dart';

export 'package:schplitt/core/db/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Groups,
    Members,
    Categories,
    Expenses,
    ExpensePayers,
    ExpenseShares,
    Payments,
    Receipts,
    ReceiptUploads,
    Currencies,
    Outbox,
    SyncIssues,
    Meta,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// [language] names the categories of groups on this device when the
  /// store moves to version 7; by default the device's.
  AppDatabase(super.e, {String Function()? language})
    : _language =
          language ?? (() => PlatformDispatcher.instance.locale.languageCode);

  /// The store in the app's private files, which no backup copies
  /// (ADR 0002).
  factory AppDatabase.open() => AppDatabase(
    driftDatabase(
      name: 'schplitt',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    ),
  );

  final String Function() _language;

  static const _uuid = Uuid();

  static const _ownerKey = 'owner';

  /// Counts how often the store was emptied while the app runs, so a
  /// sync that started before can tell (`SyncStore.forSync`).
  int get generation => _generation;
  int _generation = 0;

  /// The schema this version of the app writes.
  static const latestVersion = 7;

  @override
  int get schemaVersion => latestVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await _addBundledCurrencies();
    },
    onUpgrade: (migrator, from, to) async {
      // 7, but first: step 3 reads the outbox with all its columns.
      if (from < 7) await migrator.addColumn(outbox, outbox.clearedIds);
      // 2: receipts waiting to be uploaded.
      if (from < 2) await migrator.createTable(receiptUploads);
      // 3: several payers per expense (ADR 0005).
      if (from < 3) await _movePayers(migrator);
      // 4: built-in categories in every group, not just the last pulled.
      // Each group's next pull brings back those it lost.
      if (from < 4) {
        await migrator.alterTable(
          TableMigration(
            categories,
            newColumns: [categories.icon, categories.template],
          ),
        );
      }
      // 5: groups only on this device (ADR 0007).
      if (from < 5) {
        await migrator.addColumn(groups, groups.local);
        await _addBundledCurrencies();
      }
      // The next pull fills it in where the server knows it.
      if (from < 6) await migrator.addColumn(groups, groups.aiAccess);
      // 7: categories belong to their group (ADR 0005); the next pull
      // brings the server's.
      if (from < 7) {
        await migrator.addColumn(groups, groups.categoryIcons);
        // Step 4 rebuilt the table with it already.
        if (from >= 4) {
          await migrator.addColumn(categories, categories.icon);
          await migrator.addColumn(categories, categories.template);
        }
        await _ownCategories();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await _countGroupRevisions();
    },
  );

  static String _triggerName(String table, String event) =>
      '${table}_${event.toLowerCase()}_revision';

  /// Counts changes to each group's entries in `temp.group_revisions`,
  /// so a group's list reloads only when its own entries change, not with
  /// every write to any group. Temporary, made anew with each connection:
  /// no schema version, and no table rebuilt by a migration loses them.
  Future<void> _countGroupRevisions() async {
    await customStatement(
      'CREATE TEMP TABLE IF NOT EXISTS group_revisions '
      '(group_id TEXT PRIMARY KEY, revision INTEGER NOT NULL)',
    );
    const bump = 'ON CONFLICT (group_id) DO UPDATE SET revision = revision + 1';
    for (final table in ['expenses', 'payments', 'outbox']) {
      for (final (event, row) in [
        ('INSERT', 'NEW'),
        ('UPDATE', 'NEW'),
        ('DELETE', 'OLD'),
      ]) {
        await customStatement(
          'CREATE TEMP TRIGGER IF NOT EXISTS ${_triggerName(table, event)} '
          'AFTER $event ON main.$table BEGIN '
          'INSERT INTO group_revisions VALUES ($row.group_id, 1) $bump; END',
        );
      }
    }
    for (final table in ['expense_payers', 'expense_shares']) {
      for (final (event, row) in [
        ('INSERT', 'NEW'),
        ('UPDATE', 'NEW'),
        ('DELETE', 'OLD'),
      ]) {
        await customStatement(
          'CREATE TEMP TRIGGER IF NOT EXISTS ${_triggerName(table, event)} '
          'AFTER $event ON main.$table BEGIN '
          'INSERT INTO group_revisions SELECT group_id, 1 FROM main.expenses '
          'WHERE id = $row.expense_id $bump; END',
        );
      }
    }
  }

  /// Whose data the store holds: server, issuer and subject.
  Future<String?> owner() async {
    final row = await (select(
      meta,
    )..where((m) => m.key.equals(_ownerKey))).getSingleOrNull();
    return row?.value;
  }

  /// Makes the store [owner]'s, emptying it first if it held someone
  /// else's data, and says whether it did. Unpushed changes of the same
  /// user survive a new sign-in.
  Future<bool> claimFor(String owner) async {
    if (await this.owner() == owner) return false;
    await clear();
    await into(meta).insert(MetaRow(key: _ownerKey, value: owner));
    return true;
  }

  /// Version 7: groups on this device get their built-in categories as
  /// their own, named in the device's language, and their expenses move
  /// to them; a category of the same name the group has already takes
  /// them instead. Groups from a server pull everything again, their
  /// categories included.
  Future<void> _ownCategories() async {
    final language = _language();
    final localIds = await localGroupIds();
    final builtIn = await (select(
      categories,
    )..where((c) => c.key.isNotNull() & c.groupId.isIn(localIds))).get();
    for (final old in builtIn) {
      final template = defaultCategories
          .where((category) => category.key == old.key)
          .firstOrNull;
      final name = template == null
          ? old.key!
          : defaultCategoryName(template, language);
      final same =
          await (select(categories)..where(
                (c) =>
                    c.groupId.equals(old.groupId) &
                    c.key.isNull() &
                    c.name.lower().equals(name.toLowerCase()),
              ))
              .getSingleOrNull();
      final id = same?.id ?? _uuid.v7();
      if (same == null) {
        await into(categories).insert(
          CategoriesCompanion.insert(
            id: id,
            groupId: old.groupId,
            name: Value(name),
            icon: Value(template?.icon),
            template: Value(old.key),
            version: 1,
          ),
        );
      } else if (same.template == null) {
        // It takes the copy's place.
        await (update(categories)..where(
              (c) => c.groupId.equals(old.groupId) & c.id.equals(same.id),
            ))
            .write(CategoriesCompanion(template: Value(old.key)));
      }
      await (update(expenses)..where(
            (e) => e.groupId.equals(old.groupId) & e.categoryId.equals(old.id),
          ))
          .write(ExpensesCompanion(categoryId: Value(id)));
      await (delete(categories)
            ..where((c) => c.groupId.equals(old.groupId) & c.id.equals(old.id)))
          .go();
    }
    await (update(groups)..where((g) => g.local.equals(false))).write(
      const GroupsCompanion(cursor: Value(null)),
    );
  }

  /// Version 3 keeps who paid in [expensePayers] (ADR 0005): each stored
  /// expense's one payer paid all of it. Changes waiting in the outbox, and
  /// refused ones the user may reapply, name their payer the new way, so
  /// the server still takes them.
  Future<void> _movePayers(Migrator migrator) async {
    await migrator.createTable(expensePayers);
    await customStatement(
      'INSERT INTO expense_payers (expense_id, member_id, amount, base_amount) '
      'SELECT id, payer_id, amount, base_amount FROM expenses',
    );
    // Rebuilds the table without payer_id.
    await migrator.alterTable(TableMigration(expenses));
    for (final row in await select(outbox).get()) {
      final body = _withPayers(row.body);
      if (body != null) {
        await (update(outbox)..where((o) => o.seq.equals(row.seq))).write(
          OutboxCompanion(body: Value(body)),
        );
      }
    }
    for (final row in await select(syncIssues).get()) {
      final body = _withPayers(row.body);
      if (body != null) {
        await (update(syncIssues)
              ..where((i) => i.mutationId.equals(row.mutationId)))
            .write(SyncIssuesCompanion(body: Value(body)));
      }
    }
  }

  /// [body] of an expense mutation with `payerId` turned into `payers`;
  /// `null` for other mutations, and for a body that is no mutation at
  /// all, which syncing reports as before instead of the upgrade failing.
  static String? _withPayers(String body) {
    final Object? mutation;
    try {
      mutation = jsonDecode(body);
    } on FormatException {
      return null;
    }
    if (mutation is! Map<String, Object?>) return null;
    final expense = mutation['expense'];
    if (expense is! Map<String, Object?> || !expense.containsKey('payerId')) {
      return null;
    }
    expense['payers'] = [
      {'memberId': expense.remove('payerId'), 'amount': expense['amount']},
    ];
    return jsonEncode(mutation);
  }

  /// The currencies the app ships, for local groups before any sync;
  /// a sync replaces them with the server's.
  Future<void> _addBundledCurrencies() => batch(
    (batch) => batch.insertAllOnConflictUpdate(currencies, [
      for (final MapEntry(key: code, value: decimals)
          in bundledCurrencies.entries)
        CurrenciesCompanion.insert(code: code, minorUnits: decimals),
    ]),
  );

  /// The IDs of the groups that live only on this device.
  Future<Set<String>> localGroupIds() async {
    final query = selectOnly(groups)
      ..addColumns([groups.id])
      ..where(groups.local.equals(true));
    return {for (final row in await query.get()) row.read(groups.id)!};
  }

  /// The receipts waiting in local groups, whose files must stay.
  Future<Set<String>> localUploadIds() async {
    final local = selectOnly(groups)
      ..addColumns([groups.id])
      ..where(groups.local.equals(true));
    final query = selectOnly(receiptUploads)
      ..addColumns([receiptUploads.id])
      ..where(receiptUploads.groupId.isInQuery(local));
    return {for (final row in await query.get()) row.read(receiptUploads.id)!};
  }

  /// Forgets everything that came from or goes to a server, the outbox
  /// included. Local groups stay: they belong to the device, not to an
  /// account (ADR 0007).
  Future<void> clear() async {
    await transaction(() async {
      _generation++;
      final serverGroups = selectOnly(groups)
        ..addColumns([groups.id])
        ..where(groups.local.equals(false));
      final serverExpenses = selectOnly(expenses)
        ..addColumns([expenses.id])
        ..where(expenses.groupId.isInQuery(serverGroups));
      await (delete(
        expensePayers,
      )..where((p) => p.expenseId.isInQuery(serverExpenses))).go();
      await (delete(
        expenseShares,
      )..where((s) => s.expenseId.isInQuery(serverExpenses))).go();
      // Children before their parents, for the foreign keys.
      for (final table in <TableInfo<Table, Object?>>[
        expenses,
        payments,
        receipts,
        receiptUploads,
        categories,
        members,
      ]) {
        final group =
            table.columnsByName['group_id']! as GeneratedColumn<String>;
        await (delete(table)..where((_) => group.isInQuery(serverGroups))).go();
      }
      await (delete(groups)..where((g) => g.local.equals(false))).go();
      for (final table in <TableInfo<Table, Object?>>[
        outbox,
        syncIssues,
        meta,
      ]) {
        await delete(table).go();
      }
    });
    // Deleted rows otherwise linger in free pages of the file.
    await customStatement('VACUUM');
  }
}

/// The open store; `main` opens it, tests use one in memory.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('opened in main'),
);
