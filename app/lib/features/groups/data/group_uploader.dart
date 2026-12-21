import 'package:built_collection/built_collection.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
import 'package:schplitt/features/categories/domain/categories.dart';
import 'package:schplitt/features/entries/data/entry_writer.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The group's ID is taken on the server by a group the user is not in,
/// e.g. uploaded before with another account.
class GroupIdTakenException implements Exception {
  const GroupIdTakenException();
}

/// Uploads local groups to the server under their own IDs (ADR 0007).
class GroupUploader {
  GroupUploader(this._db, this._store, this._api, this._sync);

  final AppDatabase _db;
  final SyncStore _store;
  final SchplittApi _api;
  final SyncService _sync;

  /// Creates [groupId] on the server, queues everything in it, and syncs.
  /// Once the group is the server's, a failed sync only delays the rest,
  /// as for any change made offline. Throws [GroupIdTakenException], or
  /// what the server or the connection failed with before that.
  Future<void> upload(String groupId) async {
    final group = await (_db.select(
      _db.groups,
    )..where((g) => g.id.equals(groupId))).getSingleOrNull();
    if (group == null || !group.local) return;
    // Not while a sync runs: it may have listed the user's groups before
    // the server had this one, and would drop it once it is the server's.
    await _sync.exclusive(() async {
      final created = await _create(group);
      await _queue(
        group,
        deletesBuiltIns: created.builtInCategoriesDeletable ?? false,
      );
    });
    try {
      await _sync.syncAll();
    } on Exception {
      // The outbox keeps the rest for the next sync.
    }
  }

  /// The group as the server has it.
  Future<GroupResponse> _create(GroupRow group) async {
    try {
      final created = await _api.getGroupsApi().createGroup(
        createGroupRequest: CreateGroupRequest(
          (b) => b
            ..id = group.id
            ..memberId = group.me
            ..name = group.name
            ..baseCurrency = group.baseCurrency
            ..permissions.replace(
              Permissions(
                (p) => p
                  ..membersCanInvite = group.membersCanInvite
                  ..membersCanManageMembers = group.membersCanManageMembers
                  ..membersCanEditAllEntries = group.membersCanEditAllEntries,
              ),
            )
            // Only if the user changed it: older servers refuse it.
            ..aiAccess =
                group.aiAccess == null ||
                    group.aiAccess == defaultAgentAccess.name
                ? null
                : AgentAccessDto.valueOf(group.aiAccess!),
        ),
      );
      return created.requireData;
    } on DioException catch (error) {
      if (problemCodeOf(error) != 'id_taken') rethrow;
      // An earlier upload made it and its answer got lost, if the user is
      // in it; otherwise the ID belongs to someone else's group.
      try {
        final made = await _api.getGroupsApi().getGroup(groupId: group.id);
        return made.requireData;
      } on DioException catch (error) {
        if (error.response?.statusCode == 404) {
          throw const GroupIdTakenException();
        }
        rethrow;
      }
    }
  }

  /// Turns the group into the server's and queues a creation for each
  /// placeholder, own category, expense and payment, in that order, so
  /// each finds what it names, and last the removal of placeholders
  /// removed here, who stay in their entries. Rates go along as stored,
  /// so the group keeps the amounts the device showed: the server may
  /// have no ECB rate for an old day, and refusing an entry would delete
  /// it here with the next pull. Receipts follow through their queue.
  /// Built-in categories deleted here are deleted there too; without
  /// [deletesBuiltIns] the server cannot, and the next pull brings them
  /// back.
  Future<void> _queue(
    GroupRow group, {
    required bool deletesBuiltIns,
  }) => _db.transaction(() async {
    final id = group.id;
    await (_db.update(_db.groups)..where((g) => g.id.equals(id))).write(
      const GroupsCompanion(local: Value(false), cursor: Value(null)),
    );
    final members = await (_db.select(
      _db.members,
    )..where((m) => m.groupId.equals(id) & m.id.equals(group.me).not())).get();
    for (final member in members) {
      await _store.enqueue(
        Mutation.addPlaceholder(
          groupId: id,
          memberId: member.id,
          member: AddPlaceholderRequest(
            (b) => b..displayName = member.displayName,
          ),
        ),
      );
    }
    final categories = await (_db.select(
      _db.categories,
    )..where((c) => c.groupId.equals(id))).get();
    if (deletesBuiltIns) {
      for (final category in deletedBuiltInCategoryIds(categories)) {
        await _store.enqueue(
          // Built-in categories always have version 1.
          Mutation.deleteCategory(
            groupId: id,
            categoryId: category,
            version: 1,
          ),
        );
      }
    }
    for (final category in categories.where((c) => c.key == null)) {
      await _store.enqueue(
        Mutation.addCategory(
          groupId: id,
          categoryId: category.id,
          category: AddCategoryRequest(
            (b) => b
              ..name = category.name
              // Servers that take deletions take icons too.
              ..icon = deletesBuiltIns ? category.icon : null,
          ),
        ),
      );
    }
    final expenses =
        await (_db.select(_db.expenses)
              ..where((e) => e.groupId.equals(id))
              ..orderBy([(e) => OrderingTerm.asc(e.id)]))
            .get();
    for (final expense in expenses) {
      final payers = await (_db.select(
        _db.expensePayers,
      )..where((p) => p.expenseId.equals(expense.id))).get();
      final shares = await (_db.select(
        _db.expenseShares,
      )..where((s) => s.expenseId.equals(expense.id))).get();
      await _store.enqueue(
        Mutation.createExpense(
          groupId: id,
          expenseId: expense.id,
          expense: CreateExpenseRequest(
            (b) => b
              ..title = expense.title
              ..categoryId = expense.categoryId
              ..spentOn = apiDate(expense.spentOn)
              ..amount = expense.amount
              ..currency = expense.currency
              ..exchangeRate = expense.exchangeRate
              ..payers.replace(
                BuiltList<PayerRequest>([
                  for (final payer in payers)
                    PayerRequest(
                      (p) => p
                        ..memberId = payer.memberId
                        ..amount = payer.amount,
                    ),
                ]),
              )
              ..splitMethod = SplitMethod.valueOf(expense.splitMethod)
              ..shares.replace(
                BuiltList<ShareRequest>([
                  for (final share in shares)
                    ShareRequest(
                      (s) => s
                        ..memberId = share.memberId
                        ..value = share.value,
                    ),
                ]),
              )
              ..note = expense.note,
          ),
        ),
      );
    }
    final payments =
        await (_db.select(_db.payments)
              ..where((p) => p.groupId.equals(id))
              ..orderBy([(p) => OrderingTerm.asc(p.id)]))
            .get();
    for (final payment in payments) {
      await _store.enqueue(
        Mutation.createPayment(
          groupId: id,
          paymentId: payment.id,
          payment: CreatePaymentRequest(
            (b) => b
              ..fromMemberId = payment.fromMemberId
              ..toMemberId = payment.toMemberId
              ..amount = payment.amount
              ..currency = payment.currency
              ..exchangeRate = payment.exchangeRate
              ..paidOn = apiDate(payment.paidOn)
              ..note = payment.note,
          ),
        ),
      );
    }
    for (final member in members.where((m) => m.removed)) {
      await _store.enqueue(
        // A new placeholder has version 1 on the server.
        Mutation.removeMember(groupId: id, memberId: member.id, version: 1),
      );
    }
  });
}

final groupUploaderProvider = Provider<GroupUploader>(
  (ref) => GroupUploader(
    ref.watch(databaseProvider),
    ref.watch(syncStoreProvider),
    ref.watch(apiProvider),
    ref.watch(syncServiceProvider),
  ),
);
