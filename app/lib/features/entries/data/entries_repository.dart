import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/db/app_database.dart';

/// An expense or a payment, as the group's list shows it.
@immutable
sealed class Entry {
  const Entry({required this.pending});

  String get id;

  /// The ISO day it was spent or paid.
  String get date;

  /// Whether a change to it waits in the outbox.
  final bool pending;
}

class ExpenseEntry extends Entry {
  const ExpenseEntry(
    this.expense,
    this.payers,
    this.shares, {
    required super.pending,
  });

  final ExpenseRow expense;

  /// Who paid how much, ordered by member (ADR 0005).
  final List<PayerRow> payers;
  final List<ShareRow> shares;

  @override
  String get id => expense.id;

  @override
  String get date => expense.spentOn;

  /// Whether [memberId] paid for it, alone or with others.
  bool paidBy(String memberId) =>
      payers.any((payer) => payer.memberId == memberId);

  /// What [memberId] paid in the base currency; 0 if they did not pay.
  int basePaidBy(String memberId) =>
      payers
          .where((payer) => payer.memberId == memberId)
          .map((payer) => payer.baseAmount)
          .firstOrNull ??
      0;

  /// [memberId]'s share in the base currency; 0 if they do not share.
  int baseShareOf(String memberId) =>
      shares
          .where((share) => share.memberId == memberId)
          .map((share) => share.baseAmount)
          .firstOrNull ??
      0;
}

class PaymentEntry extends Entry {
  const PaymentEntry(this.payment, {required super.pending});

  final PaymentRow payment;

  @override
  String get id => payment.id;

  @override
  String get date => payment.paidOn;
}

/// A group's expenses and payments from the offline store.
class EntriesRepository {
  const EntriesRepository(this._db);

  final AppDatabase _db;

  /// Newest day first; within a day, the latest recorded first (IDs are
  /// UUIDv7, which sort by time).
  Stream<List<Entry>> watch(String groupId) => _db
      // Emits now and after every write to these tables, with no gap in
      // between in which a write could go unnoticed; the group's revision
      // (`AppDatabase`) tells whether the write was to this group.
      .customSelect(
        'SELECT COALESCE((SELECT revision FROM temp.group_revisions '
        'WHERE group_id = ?), 0) AS revision',
        variables: [Variable(groupId)],
        readsFrom: {
          _db.expenses,
          _db.expensePayers,
          _db.expenseShares,
          _db.payments,
          _db.outbox,
        },
      )
      .watch()
      .map((rows) => rows.single.read<int>('revision'))
      .distinct()
      .asyncMap((_) => load(groupId));

  /// The group's entries now, in the order of [watch].
  Future<List<Entry>> load(String groupId) => _db.transaction(() async {
    final expenses = await (_db.select(
      _db.expenses,
    )..where((e) => e.groupId.equals(groupId))).get();
    final ofGroup = _db.selectOnly(_db.expenses)
      ..addColumns([_db.expenses.id])
      ..where(_db.expenses.groupId.equals(groupId));
    final payers =
        await (_db.select(_db.expensePayers)
              ..where((p) => p.expenseId.isInQuery(ofGroup))
              ..orderBy([(p) => OrderingTerm.asc(p.memberId)]))
            .get();
    final shares =
        await (_db.select(_db.expenseShares)..where(
              (s) => s.expenseId.isInQuery(
                _db.selectOnly(_db.expenses)
                  ..addColumns([_db.expenses.id])
                  ..where(_db.expenses.groupId.equals(groupId)),
              ),
            ))
            .get();
    final payments = await (_db.select(
      _db.payments,
    )..where((p) => p.groupId.equals(groupId))).get();
    final pending = {
      for (final row in await (_db.select(
        _db.outbox,
      )..where((o) => o.groupId.equals(groupId))).get())
        row.entityId,
    };

    final payersOf = <String, List<PayerRow>>{};
    for (final payer in payers) {
      (payersOf[payer.expenseId] ??= []).add(payer);
    }
    final sharesOf = <String, List<ShareRow>>{};
    for (final share in shares) {
      (sharesOf[share.expenseId] ??= []).add(share);
    }
    final entries = <Entry>[
      for (final expense in expenses)
        ExpenseEntry(
          expense,
          payersOf[expense.id] ?? const [],
          sharesOf[expense.id] ?? const [],
          pending: pending.contains(expense.id),
        ),
      for (final payment in payments)
        PaymentEntry(payment, pending: pending.contains(payment.id)),
    ];
    return entries..sort((a, b) {
      final byDate = b.date.compareTo(a.date);
      return byDate != 0 ? byDate : b.id.compareTo(a.id);
    });
  });
}

final entriesRepositoryProvider = Provider<EntriesRepository>(
  (ref) => EntriesRepository(ref.watch(databaseProvider)),
);

final StreamProviderFamily<List<Entry>, String> entriesProvider =
    StreamProvider.family(
      (ref, groupId) => ref.watch(entriesRepositoryProvider).watch(groupId),
    );
