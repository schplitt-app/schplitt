import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// How the server answered a pushed mutation.
sealed class PushOutcome {
  const PushOutcome();
}

/// Applied now or before; the mutation leaves the outbox.
class Applied extends PushOutcome {
  const Applied();
}

/// Refused with what the operation would answer online.
class Refused extends PushOutcome {
  const Refused({required this.status, this.code});

  final int status;
  final String? code;
}

/// The store was emptied while a sync ran, e.g. by signing out: what the
/// sync brought belongs to nobody now.
class StaleSyncException implements Exception {
  const StaleSyncException();
}

/// The offline store's side of syncing (ADR 0007): the outbox, refused
/// changes, and applying what a pull brings.
class SyncStore {
  SyncStore(this._db, [this._clock = DateTime.now]) : _generation = null;

  SyncStore._bound(this._db, this._clock, this._generation);

  final AppDatabase _db;
  final DateTime Function() _clock;

  /// The store's generation this one writes to; `null` for any.
  final int? _generation;

  /// A store for one sync: once the store is emptied, its writes throw
  /// [StaleSyncException] instead of bringing data back.
  SyncStore forSync() => SyncStore._bound(_db, _clock, _db.generation);

  Future<T> _write<T>(Future<T> Function() body) => _db.transaction(() {
    // Inside the transaction, so emptying cannot slip in between.
    if (_generation case final generation? when generation != _db.generation) {
      throw const StaleSyncException();
    }
    return body();
  });

  /// Queues [mutation] for the next push; changes to a local group stay
  /// on the device (ADR 0007).
  Future<void> enqueue(Mutation mutation) async {
    if (await isLocal(mutation.groupId)) return;
    final cleared = mutation.type == MutationType.deleteCategory
        ? await _expensesIn(mutation.groupId, mutation.entityId)
        : null;
    await _db
        .into(_db.outbox)
        .insert(
          OutboxCompanion.insert(
            mutationId: mutation.id,
            groupId: mutation.groupId,
            entityId: mutation.entityId,
            type: mutation.type.name,
            body: mutation.toJson(),
            createdAt: _clock(),
            clearedIds: Value(cleared == null ? null : jsonEncode(cleared)),
          ),
        );
  }

  /// The expenses with the category [categoryId]. A category is queued
  /// for deletion before they lose it here.
  Future<List<String>> _expensesIn(String groupId, String categoryId) =>
      (_db.select(_db.expenses)..where(
            (e) => e.groupId.equals(groupId) & e.categoryId.equals(categoryId),
          ))
          .map((e) => e.id)
          .get();

  static Set<String> _clearedBy(OutboxRow row) => switch (row.clearedIds) {
    final ids? => {...(jsonDecode(ids) as List<Object?>).cast<String>()},
    null => const {},
  };

  /// The IDs of the groups that live only on this device.
  Future<Set<String>> localGroupIds() => _db.localGroupIds();

  /// Whether [groupId] lives only on this device.
  Future<bool> isLocal(String groupId) async {
    final row = await (_db.select(
      _db.groups,
    )..where((g) => g.id.equals(groupId))).getSingleOrNull();
    return row?.local ?? false;
  }

  /// The oldest mutations not yet pushed, at most [limit]. The batch ends
  /// before a second change to the same object: that one carries the
  /// version the first makes, which [settle] fills in once the first is
  /// applied. Deleting a category changes its expenses too.
  Future<List<OutboxRow>> nextBatch(int limit) async {
    final rows =
        await (_db.select(_db.outbox)
              ..orderBy([(o) => OrderingTerm.asc(o.seq)])
              ..limit(limit))
            .get();
    // Built-in categories have the same ID in every group.
    final seen = <(String, String)>{};
    final batch = <OutboxRow>[];
    for (final row in rows) {
      if (!seen.add((row.groupId, row.entityId))) break;
      seen.addAll([for (final id in _clearedBy(row)) (row.groupId, id)]);
      batch.add(row);
    }
    return batch;
  }

  /// Takes the pushed [batch] out of the outbox as far as [outcomes]
  /// (by mutation ID) say; mutations without an outcome stay.
  ///
  /// After an applied change, later changes to the same object are based
  /// on the version it made. Refused ones become [SyncIssues], and their
  /// group gets a complete pull, because what the app shows for them is
  /// not what the server has.
  Future<void> settle(
    List<OutboxRow> batch,
    Map<String, PushOutcome> outcomes,
  ) => _write(() async {
    final now = _clock();
    for (final row in batch) {
      final outcome = outcomes[row.mutationId];
      if (outcome == null) continue;
      await (_db.delete(_db.outbox)..where((o) => o.seq.equals(row.seq))).go();
      switch (outcome) {
        case Applied():
          await _chain(row);
          await _chainCleared(row);
        // An `id_taken` creation happened before (ADR 0007).
        case Refused(code: 'id_taken'):
          await _chain(row);
        case Refused(:final status, :final code):
          await _db
              .into(_db.syncIssues)
              .insertOnConflictUpdate(
                SyncIssuesCompanion.insert(
                  mutationId: row.mutationId,
                  groupId: row.groupId,
                  entityId: row.entityId,
                  type: row.type,
                  body: row.body,
                  status: status,
                  code: Value(code),
                  occurredAt: now,
                ),
              );
          await (_db.update(_db.groups)..where((g) => g.id.equals(row.groupId)))
              .write(const GroupsCompanion(cursor: Value(null)));
      }
    }
  });

  /// Bases the outbox's later changes to [applied]'s object on the version
  /// the server gave it: 1 for something new, one more for a change.
  Future<void> _chain(OutboxRow applied) async {
    final Mutation mutation;
    try {
      mutation = Mutation.fromJson(applied.body);
    } on FormatException {
      return;
    }
    final next = mutation.type.creates ? 1 : (mutation.version ?? 0) + 1;
    final later =
        await (_db.select(_db.outbox)..where(
              (o) =>
                  o.groupId.equals(applied.groupId) &
                  o.entityId.equals(applied.entityId) &
                  o.seq.isBiggerThanValue(applied.seq),
            ))
            .get();
    for (final row in later) {
      final Mutation pending;
      try {
        pending = Mutation.fromJson(row.body);
      } on FormatException {
        continue;
      }
      if (pending.withVersion(next) case final based?) {
        await (_db.update(_db.outbox)..where((o) => o.seq.equals(row.seq)))
            .write(OutboxCompanion(body: Value(based.toJson())));
      }
    }
  }

  /// The deleted category [applied] gave each expense that lost it one
  /// more version, so the outbox's later changes to them move on by one.
  Future<void> _chainCleared(OutboxRow applied) async {
    final cleared = _clearedBy(applied);
    if (cleared.isEmpty) return;
    final later =
        await (_db.select(_db.outbox)..where(
              (o) =>
                  o.groupId.equals(applied.groupId) &
                  o.seq.isBiggerThanValue(applied.seq),
            ))
            .get();
    for (final row in later.where((row) => cleared.contains(row.entityId))) {
      final Mutation pending;
      try {
        pending = Mutation.fromJson(row.body);
      } on FormatException {
        continue;
      }
      final version = pending.version;
      if (version == null) continue;
      if (pending.withVersion(version + 1) case final based?) {
        await (_db.update(_db.outbox)..where((o) => o.seq.equals(row.seq)))
            .write(OutboxCompanion(body: Value(based.toJson())));
      }
    }
  }

  /// The cursor to pull [groupId] from; `null` for a complete pull.
  Future<String?> cursorOf(String groupId) async {
    final row = await (_db.select(
      _db.groups,
    )..where((g) => g.id.equals(groupId))).getSingleOrNull();
    return row?.cursor;
  }

  /// IDs of what the outbox still changes in [groupId]. A pull leaves
  /// them as they are here, so a change made during a sync does not flash
  /// back to the server's state.
  Future<Set<String>> _pendingIds(String groupId) async =>
      (await pendingIdsIn(_db, groupId).get()).toSet();

  /// Stores what [pull] brought for its group.
  Future<void> applyPull(PullResponse pull) => _write(() async {
    final group = pull.group;
    final pending = await _pendingIds(group.id);
    bool fresh(String id) => !pending.contains(id);
    final myRole = group.members
        .where((member) => member.id == group.me)
        .map((member) => member.role.name)
        .firstOrNull;

    // A complete pull replaces what is stored; otherwise deletions come
    // as IDs.
    final Set<String> deletedExpenses;
    final Set<String> deletedPayments;
    final Set<String> deletedReceipts;
    if (pull.complete) {
      deletedExpenses = await _idsNotIn(_db.expenses, group.id, {
        for (final e in pull.expenses) e.id,
      });
      deletedPayments = await _idsNotIn(_db.payments, group.id, {
        for (final p in pull.payments) p.id,
      });
      deletedReceipts = await _idsNotIn(_db.receipts, group.id, {
        for (final r in pull.receipts) r.id,
      });
    } else {
      deletedExpenses = pull.deletedExpenseIds.toSet();
      deletedPayments = pull.deletedPaymentIds.toSet();
      deletedReceipts = pull.deletedReceiptIds.toSet();
    }
    final goneExpenses = deletedExpenses.difference(pending);
    final expenses = pull.expenses.where((e) => fresh(e.id)).toList();
    // Categories deleted here and not sent yet: the pull still has them
    // on their expenses, which keep none, as the server will have it.
    final storedCategories =
        await (_db.selectOnly(_db.categories)
              ..addColumns([_db.categories.id])
              ..where(_db.categories.groupId.equals(group.id)))
            .map((row) => row.read(_db.categories.id)!)
            .get();
    final deletedCategories = {
      for (final category in pull.categories)
        if (!fresh(category.id) && !storedCategories.contains(category.id))
          category.id,
    };
    // Payers and shares are replaced with their expense.
    final replacedShares = {...goneExpenses, for (final e in expenses) e.id};

    await _db.batch((batch) {
      batch
        // An upsert: replacing the row would break its members' keys.
        ..insertAllOnConflictUpdate(_db.groups, [
          GroupsCompanion.insert(
            id: group.id,
            name: group.name,
            baseCurrency: group.baseCurrency,
            version: group.version,
            me: group.me,
            myRole: myRole ?? MemberRole.member.name,
            membersCanInvite: group.permissions.membersCanInvite,
            membersCanManageMembers: group.permissions.membersCanManageMembers,
            membersCanEditAllEntries:
                group.permissions.membersCanEditAllEntries,
            aiAccess: Value(group.aiAccess?.name),
            builtInCategoriesDeletable: Value(
              group.builtInCategoriesDeletable ?? false,
            ),
            cursor: Value(pull.cursor),
            pulledAt: _clock(),
          ),
        ])
        // Members and categories come complete with every pull.
        ..deleteWhere(
          _db.members,
          (m) =>
              m.groupId.equals(group.id) &
              m.id.isNotIn([for (final m in group.members) m.id]) &
              m.id.isNotIn(pending),
        )
        ..insertAllOnConflictUpdate(_db.members, [
          for (final member in group.members)
            if (fresh(member.id))
              MembersCompanion.insert(
                id: member.id,
                groupId: group.id,
                displayName: member.displayName,
                role: member.role.name,
                placeholder: member.placeholder,
                removed: member.removed,
                version: member.version,
              ),
        ])
        ..deleteWhere(
          _db.categories,
          (c) =>
              c.groupId.equals(group.id) &
              c.id.isNotIn([for (final c in pull.categories) c.id]) &
              c.id.isNotIn(pending),
        )
        ..insertAllOnConflictUpdate(_db.categories, [
          for (final category in pull.categories)
            if (fresh(category.id))
              CategoriesCompanion.insert(
                id: category.id,
                groupId: group.id,
                key: Value(category.key),
                name: Value(category.name),
                icon: Value(category.icon),
                createdBy: Value(category.createdBy),
                version: category.version,
              ),
        ])
        // Deletions stay within this group, whatever IDs the pull names.
        ..deleteWhere(
          _db.receipts,
          (r) =>
              r.groupId.equals(group.id) &
              (r.id.isIn(deletedReceipts.difference(pending)) |
                  r.expenseId.isIn(goneExpenses)),
        )
        // Receipts waiting for an expense that is gone have nowhere to go,
        // and nowhere to be shown; their files go with the next sweep.
        ..deleteWhere(
          _db.receiptUploads,
          (u) => u.groupId.equals(group.id) & u.expenseId.isIn(goneExpenses),
        )
        ..deleteWhere(
          _db.expensePayers,
          (p) =>
              p.expenseId.isIn(replacedShares) &
              p.expenseId.isInQuery(
                _db.selectOnly(_db.expenses)
                  ..addColumns([_db.expenses.id])
                  ..where(_db.expenses.groupId.equals(group.id)),
              ),
        )
        ..deleteWhere(
          _db.expenseShares,
          (s) =>
              s.expenseId.isIn(replacedShares) &
              s.expenseId.isInQuery(
                _db.selectOnly(_db.expenses)
                  ..addColumns([_db.expenses.id])
                  ..where(_db.expenses.groupId.equals(group.id)),
              ),
        )
        ..deleteWhere(
          _db.expenses,
          (e) => e.groupId.equals(group.id) & e.id.isIn(goneExpenses),
        )
        ..deleteWhere(
          _db.payments,
          (p) =>
              p.groupId.equals(group.id) &
              p.id.isIn(deletedPayments.difference(pending)),
        )
        ..insertAllOnConflictUpdate(_db.expenses, [
          for (final expense in expenses)
            ExpensesCompanion.insert(
              id: expense.id,
              groupId: group.id,
              title: expense.title,
              categoryId: Value(
                deletedCategories.contains(expense.categoryId)
                    ? null
                    : expense.categoryId,
              ),
              spentOn: expense.spentOn.toString(),
              amount: expense.amount,
              currency: expense.currency,
              exchangeRate: Value(expense.exchangeRate),
              rateSource: Value(expense.rateSource?.name),
              baseAmount: expense.baseAmount,
              splitMethod: expense.splitMethod.name,
              note: Value(expense.note),
              createdBy: Value(expense.createdBy),
              version: expense.version,
            ),
        ])
        ..insertAll(_db.expensePayers, [
          for (final expense in expenses)
            for (final payer in expense.payers)
              ExpensePayersCompanion.insert(
                expenseId: expense.id,
                memberId: payer.memberId,
                amount: payer.amount,
                baseAmount: payer.baseAmount,
              ),
        ])
        ..insertAll(_db.expenseShares, [
          for (final expense in expenses)
            for (final share in expense.shares)
              ExpenseSharesCompanion.insert(
                expenseId: expense.id,
                memberId: share.memberId,
                value: Value(share.value),
                amount: share.amount,
                baseAmount: share.baseAmount,
              ),
        ])
        ..insertAllOnConflictUpdate(_db.payments, [
          for (final payment in pull.payments)
            if (fresh(payment.id))
              PaymentsCompanion.insert(
                id: payment.id,
                groupId: group.id,
                fromMemberId: payment.fromMemberId,
                toMemberId: payment.toMemberId,
                amount: payment.amount,
                currency: payment.currency,
                exchangeRate: Value(payment.exchangeRate),
                rateSource: Value(payment.rateSource?.name),
                baseAmount: payment.baseAmount,
                paidOn: payment.paidOn.toString(),
                note: Value(payment.note),
                createdBy: Value(payment.createdBy),
                version: payment.version,
              ),
        ])
        ..insertAllOnConflictUpdate(_db.receipts, [
          for (final receipt in pull.receipts)
            if (fresh(receipt.id))
              ReceiptsCompanion.insert(
                id: receipt.id,
                groupId: group.id,
                expenseId: receipt.expenseId,
                mediaType: receipt.mediaType,
                size: receipt.size,
                sha256: receipt.sha256,
                createdBy: Value(receipt.createdBy),
                version: receipt.version,
              ),
        ]);
    });
  });

  Future<Set<String>> _idsNotIn(
    TableInfo<Table, Object?> table,
    String groupId,
    Set<String> keep,
  ) async {
    final id = table.columnsByName['id']! as GeneratedColumn<String>;
    final group = table.columnsByName['group_id']! as GeneratedColumn<String>;
    final query = _db.selectOnly(table)
      ..addColumns([id])
      ..where(group.equals(groupId) & id.isNotIn(keep));
    return {for (final row in await query.get()) row.read(id)!};
  }

  /// Receipts to upload now, oldest first: not refused, and their expense
  /// is stored here and has no change waiting, so the server knows it.
  Future<List<ReceiptUploadRow>> uploadsToSend() {
    final waitingEntities = _db.selectOnly(_db.outbox)
      ..addColumns([_db.outbox.entityId]);
    final storedExpenses = _db.selectOnly(_db.expenses)
      ..addColumns([_db.expenses.id]);
    final localGroups = _db.selectOnly(_db.groups)
      ..addColumns([_db.groups.id])
      ..where(_db.groups.local.equals(true));
    return (_db.select(_db.receiptUploads)
          ..where(
            (u) =>
                u.refusedStatus.isNull() &
                u.groupId.isNotInQuery(localGroups) &
                u.expenseId.isInQuery(storedExpenses) &
                u.expenseId.isNotInQuery(waitingEntities),
          )
          ..orderBy([(u) => OrderingTerm.asc(u.createdAt)]))
        .get();
  }

  /// The IDs of all receipts waiting here, refused ones included; their
  /// files must stay.
  Future<Set<String>> waitingUploadIds() async =>
      (await _db.select(_db.receiptUploads).map((u) => u.id).get()).toSet();

  /// The server stored the upload [receipt] of [groupId]: it becomes a
  /// receipt like those pulls bring.
  Future<void> uploaded(String groupId, ReceiptResponse receipt) =>
      _write(() async {
        await (_db.delete(
          _db.receiptUploads,
        )..where((u) => u.id.equals(receipt.id))).go();
        await _db
            .into(_db.receipts)
            .insertOnConflictUpdate(
              ReceiptsCompanion.insert(
                id: receipt.id,
                groupId: groupId,
                expenseId: receipt.expenseId,
                mediaType: receipt.mediaType,
                size: receipt.size,
                sha256: receipt.sha256,
                createdBy: Value(receipt.createdBy),
                version: receipt.version,
              ),
            );
      });

  /// The server will never take the upload [receiptId]; it waits for the
  /// user to discard it.
  Future<void> refuseUpload(
    String receiptId, {
    required int status,
    String? code,
  }) => _write(
    () => (_db.update(_db.receiptUploads)..where((u) => u.id.equals(receiptId)))
        .write(
          ReceiptUploadsCompanion(
            refusedStatus: Value(status),
            refusedCode: Value(code),
          ),
        ),
  );

  /// Forgets [groupId] with everything in it, its outbox included: the
  /// user is no longer a member, or it was deleted.
  Future<void> dropGroup(String groupId) => _write(() => _dropGroup(groupId));

  Future<void> _dropGroup(String groupId) async {
    final expenseIds = _db.selectOnly(_db.expenses)
      ..addColumns([_db.expenses.id])
      ..where(_db.expenses.groupId.equals(groupId));
    await (_db.delete(
      _db.expensePayers,
    )..where((p) => p.expenseId.isInQuery(expenseIds))).go();
    await (_db.delete(
      _db.expenseShares,
    )..where((s) => s.expenseId.isInQuery(expenseIds))).go();
    for (final table in <TableInfo<Table, Object?>>[
      _db.receipts,
      // Their files go with the next sweep (ReceiptUploader).
      _db.receiptUploads,
      _db.expenses,
      _db.payments,
      _db.categories,
      _db.members,
      _db.outbox,
      _db.syncIssues,
    ]) {
      final column =
          table.columnsByName['group_id']! as GeneratedColumn<String>;
      await (_db.delete(table)..where((_) => column.equals(groupId))).go();
    }
    await (_db.delete(_db.groups)..where((g) => g.id.equals(groupId))).go();
  }

  /// Drops the server's groups stored here that are not in [groupIds],
  /// the user's groups on the server; local groups stay.
  Future<void> keepOnly(Set<String> groupIds) => _write(() async {
    final stale =
        await (_db.select(_db.groups)
              ..where((g) => g.id.isNotIn(groupIds) & g.local.equals(false)))
            .map((g) => g.id)
            .get();
    for (final id in stale) {
      await _dropGroup(id);
    }
  });

  Future<void> replaceCurrencies(Iterable<CurrencyResponse> currencies) =>
      _write(() async {
        await _db.delete(_db.currencies).go();
        await _db.batch((batch) {
          batch.insertAll(_db.currencies, [
            for (final currency in currencies)
              CurrenciesCompanion.insert(
                code: currency.code,
                minorUnits: currency.minorUnits,
              ),
          ]);
        });
      });

  /// Key of the user's own level for AI agents in `meta` (ADR 0012).
  static const agentAccessKey = 'agent_access';

  /// Keeps the user's own level for AI agents, so app actions honour it
  /// offline too.
  Future<void> replaceAgentAccess(AgentAccessDto access) => _write(
    () => _db
        .into(_db.meta)
        .insertOnConflictUpdate(
          MetaCompanion.insert(key: agentAccessKey, value: access.name),
        ),
  );

  /// The user's own level as the last sync or app action stored it.
  Future<String?> agentAccess() async => (await (_db.select(
    _db.meta,
  )..where((m) => m.key.equals(agentAccessKey))).getSingleOrNull())?.value;

  /// Keys of the server's receipt limits in `meta`.
  static const receiptMaxBytesKey = 'receipt_max_bytes';
  static const receiptsPerExpenseKey = 'receipts_per_expense';

  /// Keeps the server's receipt limits for offline use.
  Future<void> replaceReceiptLimits(ReceiptLimitsResponse limits) =>
      _write(() async {
        await _db.batch((batch) {
          batch.insertAllOnConflictUpdate(_db.meta, [
            MetaCompanion.insert(
              key: receiptMaxBytesKey,
              value: '${limits.maxBytes}',
            ),
            MetaCompanion.insert(
              key: receiptsPerExpenseKey,
              value: '${limits.maxPerExpense}',
            ),
          ]);
        });
      });

  /// How many changes wait to be pushed.
  Stream<int> watchPendingCount() {
    final count = _db.outbox.seq.count();
    return (_db.selectOnly(
      _db.outbox,
    )..addColumns([count])).map((row) => row.read(count)!).watchSingle();
  }

  /// IDs of what the outbox still changes in [groupId].
  Stream<Set<String>> watchPendingIds(String groupId) =>
      pendingIdsIn(_db, groupId).watch().map((ids) => ids.toSet());

  /// Changes the server refused in [groupId], oldest first.
  Stream<List<SyncIssueRow>> watchIssues(String groupId) =>
      (_db.select(_db.syncIssues)
            ..where((i) => i.groupId.equals(groupId))
            ..orderBy([(i) => OrderingTerm.asc(i.occurredAt)]))
          .watch();

  Future<void> dismissIssue(String mutationId) => (_db.delete(
    _db.syncIssues,
  )..where((i) => i.mutationId.equals(mutationId))).go();

  /// Queues the refused change again, based on the version stored now.
  /// Returns `false`, and keeps the issue, if that is impossible: the
  /// change created something, or what it changed is gone.
  Future<bool> reapplyIssue(String mutationId) => _db.transaction(() async {
    final issue = await (_db.select(
      _db.syncIssues,
    )..where((i) => i.mutationId.equals(mutationId))).getSingleOrNull();
    if (issue == null) return false;
    final mutation = Mutation.fromJson(issue.body);
    final version = await _versionOf(mutation);
    final again = version == null ? null : mutation.rebasedOnto(version);
    if (again == null) return false;
    await enqueue(again);
    await dismissIssue(mutationId);
    return true;
  });

  /// Queues the refused expense or payment again with [rate], which the
  /// user typed because the server has no ECB rate for its day; a change
  /// is based on the version stored now. Returns `false`, and keeps the
  /// issue, if that is impossible.
  Future<bool> reapplyIssueWithRate(String mutationId, String rate) =>
      _db.transaction(() async {
        final issue = await (_db.select(
          _db.syncIssues,
        )..where((i) => i.mutationId.equals(mutationId))).getSingleOrNull();
        if (issue == null) return false;
        var mutation = Mutation.fromJson(issue.body);
        if (!mutation.type.creates) {
          final version = await _versionOf(mutation);
          final based = version == null ? null : mutation.withVersion(version);
          if (based == null) return false;
          mutation = based;
        }
        final again = mutation.withRate(rate);
        if (again == null) return false;
        await enqueue(again);
        await dismissIssue(mutationId);
        return true;
      });

  Future<int?> _versionOf(Mutation mutation) {
    final Mutation(:type, :groupId, entityId: id) = mutation;
    Future<int?> versionIn<T extends Table, R>(
      TableInfo<T, R> table,
      int Function(R row) version,
    ) async {
      final column = table.columnsByName['id']! as GeneratedColumn<String>;
      final group = table.columnsByName['group_id']! as GeneratedColumn<String>;
      final row =
          await (_db.select(table)
                ..where((_) => column.equals(id) & group.equals(groupId)))
              .getSingleOrNull();
      return row == null ? null : version(row);
    }

    return switch (type) {
      MutationType.updateExpense || MutationType.deleteExpense => versionIn(
        _db.expenses,
        (row) => row.version,
      ),
      MutationType.updatePayment || MutationType.deletePayment => versionIn(
        _db.payments,
        (row) => row.version,
      ),
      MutationType.renameCategory || MutationType.deleteCategory => versionIn(
        _db.categories,
        (row) => row.version,
      ),
      MutationType.deleteReceipt => versionIn(
        _db.receipts,
        (row) => row.version,
      ),
      MutationType.removeMember => versionIn(_db.members, (row) => row.version),
      MutationType.createExpense ||
      MutationType.createPayment ||
      MutationType.addCategory ||
      MutationType.restoreCategory ||
      MutationType.addPlaceholder => Future.value(),
    };
  }
}

/// What counts as pending, in one place: the IDs of what changes not
/// sent yet create, change or delete in [groupId], as the entry list, the
/// members and the categories mark them and a pull keeps them.
Selectable<String> pendingIdsIn(AppDatabase db, String groupId) {
  final query = db.selectOnly(db.outbox, distinct: true)
    ..addColumns([db.outbox.entityId])
    ..where(db.outbox.groupId.equals(groupId));
  return query.map((row) => row.read(db.outbox.entityId)!);
}

final syncStoreProvider = Provider<SyncStore>(
  (ref) => SyncStore(ref.watch(databaseProvider)),
);

/// How many changes wait to be pushed.
final pendingCountProvider = StreamProvider<int>(
  (ref) => ref.watch(syncStoreProvider).watchPendingCount(),
);

/// IDs of what changes not sent yet touch in a group.
final StreamProviderFamily<Set<String>, String> pendingIdsProvider =
    StreamProvider.family(
      (ref, groupId) => ref.watch(syncStoreProvider).watchPendingIds(groupId),
    );

/// Changes the server refused in a group.
final StreamProviderFamily<List<SyncIssueRow>, String> syncIssuesProvider =
    StreamProvider.family(
      (ref, groupId) => ref.watch(syncStoreProvider).watchIssues(groupId),
    );
