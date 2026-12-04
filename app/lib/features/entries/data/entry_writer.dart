import 'package:built_collection/built_collection.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/dates.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/entries/domain/conversion.dart';
import 'package:schplitt/features/entries/domain/rates.dart';
import 'package:schplitt/features/entries/domain/split.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// An expense as the form has it, checked and split.
@immutable
class ExpenseDraft {
  const ExpenseDraft({
    required this.title,
    required this.categoryId,
    required this.spentOn,
    required this.amount,
    required this.currency,
    required this.rate,
    required this.payers,
    required this.method,
    required this.split,
    required this.note,
  });

  final String title;
  final String? categoryId;

  /// An ISO day.
  final String spentOn;
  final int amount;
  final String currency;
  final RateReady rate;

  /// What each payer paid, in minor units of [currency]; the amounts add
  /// up to [amount] (ADR 0005).
  final Map<String, int> payers;
  final SplitKind method;
  final SplitOk split;
  final String? note;
}

/// A payment as the form has it, checked.
@immutable
class PaymentDraft {
  const PaymentDraft({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
    required this.currency,
    required this.rate,
    required this.paidOn,
    required this.note,
  });

  final String fromMemberId;
  final String toMemberId;
  final int amount;
  final String currency;
  final RateReady rate;

  /// An ISO day.
  final String paidOn;
  final String? note;
}

/// The entry a form changes or deletes is gone, deleted by a sync since
/// the form opened.
class EntryGoneException implements Exception {
  const EntryGoneException();
}

/// Records, changes and deletes expenses and payments offline (ADR 0005):
/// each change goes into the outbox and, in the same transaction, into
/// the store as the server will have it, so lists show it at once.
class EntryWriter {
  EntryWriter(this._db, this._store);

  final AppDatabase _db;
  final SyncStore _store;

  /// The amount in the base currency at [rate], or [amount] itself
  /// without one; [minorUnits] gives the decimals, as the form had them.
  int _base(
    GroupRow group,
    int amount,
    String currency,
    String? rate,
    Map<String, int> minorUnits,
  ) => rate == null
      ? amount
      : convert(
          amount,
          rate,
          decimalsOf(minorUnits, currency),
          decimalsOf(minorUnits, group.baseCurrency),
        );

  /// [id]'s row as stored now; the form's copy may be older, e.g. when a
  /// sync has applied the entry's creation meanwhile and raised its
  /// version.
  Future<T> _current<T, R extends DataClass>(
    TableInfo<Table, R> table,
    String id,
    T Function(R row) read,
  ) async {
    final column = table.columnsByName['id']! as GeneratedColumn<String>;
    final row = await (_db.select(
      table,
    )..where((_) => column.equals(id))).getSingleOrNull();
    if (row == null) throw const EntryGoneException();
    return read(row);
  }

  /// Records a new expense, or changes [existing], and returns its ID.
  /// Throws [EntryGoneException] if [existing] is gone.
  Future<String> saveExpense(
    GroupRow group,
    ExpenseDraft draft, {
    required Map<String, int> minorUnits,
    ExpenseRow? existing,
  }) => _db.transaction(() async {
    final id = existing?.id ?? newId();
    final current = existing == null
        ? null
        : await _current(
            _db.expenses,
            id,
            (row) => (version: row.version, createdBy: row.createdBy),
          );
    final shares = BuiltList<ShareRequest>([
      for (final MapEntry(key: member, :value) in draft.split.values.entries)
        ShareRequest(
          (b) => b
            ..memberId = member
            ..value = value,
        ),
    ]);
    final payers = BuiltList<PayerRequest>([
      for (final MapEntry(key: member, value: amount) in draft.payers.entries)
        PayerRequest(
          (b) => b
            ..memberId = member
            ..amount = amount,
        ),
    ]);
    final spentOn = apiDate(draft.spentOn);
    await _store.enqueue(
      existing == null
          ? Mutation.createExpense(
              groupId: group.id,
              expenseId: id,
              expense: CreateExpenseRequest(
                (b) => b
                  ..title = draft.title
                  ..categoryId = draft.categoryId
                  ..spentOn = spentOn
                  ..amount = draft.amount
                  ..currency = draft.currency
                  ..exchangeRate = draft.rate.send
                  ..payers.replace(payers)
                  ..splitMethod = draft.method.api
                  ..shares.replace(shares)
                  ..note = draft.note,
              ),
            )
          : Mutation.updateExpense(
              groupId: group.id,
              expenseId: id,
              expense: UpdateExpenseRequest(
                (b) => b
                  // The version the change is based on; the outbox moves
                  // it on as earlier changes are applied (ADR 0007).
                  ..version = current!.version
                  ..title = draft.title
                  ..categoryId = draft.categoryId
                  ..spentOn = spentOn
                  ..amount = draft.amount
                  ..currency = draft.currency
                  ..exchangeRate = draft.rate.send
                  ..payers.replace(payers)
                  ..splitMethod = draft.method.api
                  ..shares.replace(shares)
                  ..note = draft.note,
              ),
            ),
    );

    final base = _base(
      group,
      draft.amount,
      draft.currency,
      draft.rate.rate,
      minorUnits,
    );
    final basePayers = draft.rate.rate == null
        ? draft.payers
        : convertShares(draft.payers, base);
    final baseShares = draft.rate.rate == null
        ? draft.split.shares
        : convertShares(draft.split.shares, base);
    await _db
        .into(_db.expenses)
        .insertOnConflictUpdate(
          ExpensesCompanion.insert(
            id: id,
            groupId: group.id,
            title: draft.title,
            categoryId: Value(draft.categoryId),
            spentOn: draft.spentOn,
            amount: draft.amount,
            currency: draft.currency,
            exchangeRate: Value(draft.rate.rate),
            rateSource: Value(draft.rate.origin?.name),
            baseAmount: base,
            splitMethod: draft.method.name,
            note: Value(draft.note),
            createdBy: Value(current == null ? group.me : current.createdBy),
            // Something new has no version yet; the server gives it 1.
            version: current?.version ?? 0,
          ),
        );
    await (_db.delete(
      _db.expensePayers,
    )..where((p) => p.expenseId.equals(id))).go();
    await (_db.delete(
      _db.expenseShares,
    )..where((s) => s.expenseId.equals(id))).go();
    await _db.batch((batch) {
      batch
        ..insertAll(_db.expensePayers, [
          for (final MapEntry(key: member, value: amount)
              in draft.payers.entries)
            ExpensePayersCompanion.insert(
              expenseId: id,
              memberId: member,
              amount: amount,
              baseAmount: basePayers[member]!,
            ),
        ])
        ..insertAll(_db.expenseShares, [
          for (final MapEntry(key: member, value: amount)
              in draft.split.shares.entries)
            ExpenseSharesCompanion.insert(
              expenseId: id,
              memberId: member,
              value: Value(draft.split.values[member]),
              amount: amount,
              baseAmount: baseShares[member]!,
            ),
        ]);
    });
    return id;
  });

  /// Throws [EntryGoneException] if [expense] is gone already.
  Future<void> deleteExpense(GroupRow group, ExpenseRow expense) =>
      _db.transaction(() async {
        await _store.enqueue(
          Mutation.deleteExpense(
            groupId: group.id,
            expenseId: expense.id,
            version: await _current(
              _db.expenses,
              expense.id,
              (row) => row.version,
            ),
          ),
        );
        await (_db.delete(
          _db.receipts,
        )..where((r) => r.expenseId.equals(expense.id))).go();
        // Their files go with the next sweep (ReceiptUploader).
        await (_db.delete(
          _db.receiptUploads,
        )..where((r) => r.expenseId.equals(expense.id))).go();
        await (_db.delete(
          _db.expensePayers,
        )..where((p) => p.expenseId.equals(expense.id))).go();
        await (_db.delete(
          _db.expenseShares,
        )..where((s) => s.expenseId.equals(expense.id))).go();
        await (_db.delete(
          _db.expenses,
        )..where((e) => e.id.equals(expense.id))).go();
      });

  /// Records a new payment, or changes [existing], and returns its ID.
  /// Throws [EntryGoneException] if [existing] is gone.
  Future<String> savePayment(
    GroupRow group,
    PaymentDraft draft, {
    required Map<String, int> minorUnits,
    PaymentRow? existing,
  }) => _db.transaction(() async {
    final id = existing?.id ?? newId();
    final current = existing == null
        ? null
        : await _current(
            _db.payments,
            id,
            (row) => (version: row.version, createdBy: row.createdBy),
          );
    final paidOn = apiDate(draft.paidOn);
    await _store.enqueue(
      existing == null
          ? Mutation.createPayment(
              groupId: group.id,
              paymentId: id,
              payment: CreatePaymentRequest(
                (b) => b
                  ..fromMemberId = draft.fromMemberId
                  ..toMemberId = draft.toMemberId
                  ..amount = draft.amount
                  ..currency = draft.currency
                  ..exchangeRate = draft.rate.send
                  ..paidOn = paidOn
                  ..note = draft.note,
              ),
            )
          : Mutation.updatePayment(
              groupId: group.id,
              paymentId: id,
              payment: UpdatePaymentRequest(
                (b) => b
                  ..version = current!.version
                  ..fromMemberId = draft.fromMemberId
                  ..toMemberId = draft.toMemberId
                  ..amount = draft.amount
                  ..currency = draft.currency
                  ..exchangeRate = draft.rate.send
                  ..paidOn = paidOn
                  ..note = draft.note,
              ),
            ),
    );
    await _db
        .into(_db.payments)
        .insertOnConflictUpdate(
          PaymentsCompanion.insert(
            id: id,
            groupId: group.id,
            fromMemberId: draft.fromMemberId,
            toMemberId: draft.toMemberId,
            amount: draft.amount,
            currency: draft.currency,
            exchangeRate: Value(draft.rate.rate),
            rateSource: Value(draft.rate.origin?.name),
            baseAmount: _base(
              group,
              draft.amount,
              draft.currency,
              draft.rate.rate,
              minorUnits,
            ),
            paidOn: draft.paidOn,
            note: Value(draft.note),
            createdBy: Value(current == null ? group.me : current.createdBy),
            version: current?.version ?? 0,
          ),
        );
    return id;
  });

  /// Throws [EntryGoneException] if [payment] is gone already.
  Future<void> deletePayment(GroupRow group, PaymentRow payment) =>
      _db.transaction(() async {
        await _store.enqueue(
          Mutation.deletePayment(
            groupId: group.id,
            paymentId: payment.id,
            version: await _current(
              _db.payments,
              payment.id,
              (row) => row.version,
            ),
          ),
        );
        await (_db.delete(
          _db.payments,
        )..where((p) => p.id.equals(payment.id))).go();
      });

  /// The latest ECB rate of [from] in [to] among the stored entries of
  /// all groups, by the entry's day: an estimate for offline (ADR 0005).
  /// An ECB rate also shows that the server has rates for [from].
  Future<RateEstimate?> estimate(String from, String to) async {
    final ecb = RateOrigin.ecb.name;
    final inBase = _db.selectOnly(_db.groups)
      ..addColumns([_db.groups.id])
      ..where(_db.groups.baseCurrency.equals(to));
    final expense =
        await (_db.select(_db.expenses)
              ..where(
                (e) =>
                    e.currency.equals(from) &
                    e.rateSource.equals(ecb) &
                    e.exchangeRate.isNotNull() &
                    e.groupId.isInQuery(inBase),
              )
              ..orderBy([
                (e) => OrderingTerm.desc(e.spentOn),
                (e) => OrderingTerm.desc(e.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    final payment =
        await (_db.select(_db.payments)
              ..where(
                (p) =>
                    p.currency.equals(from) &
                    p.rateSource.equals(ecb) &
                    p.exchangeRate.isNotNull() &
                    p.groupId.isInQuery(inBase),
              )
              ..orderBy([
                (p) => OrderingTerm.desc(p.paidOn),
                (p) => OrderingTerm.desc(p.id),
              ])
              ..limit(1))
            .getSingleOrNull();
    final candidates = <RateEstimate>[
      if (expense case ExpenseRow(:final exchangeRate?, :final spentOn))
        (rate: exchangeRate, date: spentOn),
      if (payment case PaymentRow(:final exchangeRate?, :final paidOn))
        (rate: exchangeRate, date: paidOn),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return candidates.firstOrNull;
  }
}

/// [iso], a day such as "2026-11-15", as the API takes it.
Date apiDate(String iso) {
  final day = parseDay(iso);
  return Date(day.year, day.month, day.day);
}

final entryWriterProvider = Provider<EntryWriter>(
  (ref) =>
      EntryWriter(ref.watch(databaseProvider), ref.watch(syncStoreProvider)),
);

/// Asks the server for ECB rates (ADR 0003).
class EcbRates {
  const EcbRates(this._api);

  final SchplittApi _api;

  /// The ECB rate of [from] in [to] on the ISO day [date].
  Future<EcbLookup> lookup(String from, String to, String date) async {
    try {
      final response = await _api.getExchangeRatesApi().getExchangeRate(
        from: from,
        to: to,
        date: apiDate(date),
      );
      final rate = response.requireData;
      return EcbFound(
        rate: rate.rate,
        publishedOn: rate.publishedOn.toString(),
      );
    } on DioException catch (error) {
      return error.response?.statusCode == 404
          ? const EcbNone()
          : const EcbFailed();
    } on Object {
      // Also a body that is no rate: a typed rate is the way out.
      return const EcbFailed();
    }
  }
}

final ecbRatesProvider = Provider<EcbRates>(
  (ref) => EcbRates(ref.watch(apiProvider)),
);
