import 'package:built_collection/built_collection.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/db/bundled.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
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
      final categories = await _create(group);
      await _queue(group, categories);
    });
    try {
      await _sync.syncAll();
    } on Exception {
      // The outbox keeps the rest for the next sync.
    }
  }

  /// Creates the group on the server, with its categories where it takes
  /// them, and says how they get there.
  Future<_CategoriesBy> _create(GroupRow group) async {
    final categories = await (_db.select(
      _db.categories,
    )..where((c) => c.groupId.equals(group.id) & c.key.isNull())).get();
    CreateGroupRequest request(List<CategoryRow>? categories) =>
        CreateGroupRequest(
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
                : AgentAccessDto.valueOf(group.aiAccess!)
            ..categories = categories == null
                ? null
                : ListBuilder([
                    for (final category in categories)
                      NewCategoryRequest(
                        (c) => c
                          ..id = category.id
                          ..name = category.name
                          ..icon = category.icon
                          ..template = category.template,
                      ),
                  ]),
        );
    final groups = _api.getGroupsApi();
    try {
      try {
        await groups.createGroup(createGroupRequest: request(categories));
        return _CategoriesBy.group;
      } on DioException catch (error) {
        final status = error.response?.statusCode;
        if (status != 409 && status != 422) rethrow;
        final code = problemCodeOf(error);
        if (code == 'id_taken') rethrow;
        // Servers before 0.1.0-rc.15 refuse `categories` as unknown,
        // without a code; they have built-in categories instead.
        if (code == null) {
          await groups.createGroup(createGroupRequest: request(null));
          return _CategoriesBy.builtInCategories;
        }
        // A category the server refuses keeps the others from coming
        // with the group; one by one, only it fails.
        await groups.createGroup(createGroupRequest: request(const []));
        return _CategoriesBy.mutations;
      }
    } on DioException catch (error) {
      if (problemCodeOf(error) != 'id_taken') rethrow;
      // An earlier upload made it and its answer got lost, if the user is
      // in it; otherwise the ID belongs to someone else's group.
      try {
        final made = await _api.getGroupsApi().getGroup(groupId: group.id);
        // Newer servers took the categories with the group.
        return made.requireData.categoryIcons ?? false
            ? _CategoriesBy.group
            : _CategoriesBy.builtInCategories;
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
  /// The categories come as [by] says.
  Future<void> _queue(
    GroupRow group,
    _CategoriesBy by,
  ) => _db.transaction(() async {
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
    final categories = by == _CategoriesBy.group
        ? const <CategoryRow>[]
        : await (_db.select(
            _db.categories,
          )..where((c) => c.groupId.equals(id) & c.key.isNull())).get();
    // Older servers have the default categories built in.
    final builtIn = {
      if (by == _CategoriesBy.builtInCategories)
        for (final category in categories)
          category.id: ?legacyCategoryIds[category.template],
    };
    for (final category in categories.where(
      (c) => !builtIn.containsKey(c.id),
    )) {
      await _store.enqueue(
        Mutation.addCategory(
          groupId: id,
          categoryId: category.id,
          category: AddCategoryRequest((b) => b..name = category.name),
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
              ..categoryId = builtIn[expense.categoryId] ?? expense.categoryId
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

/// How the categories of an uploaded group reach the server.
enum _CategoriesBy {
  /// With the group itself.
  group,

  /// One mutation each.
  mutations,

  /// The server has the default ones built in; the others come one by
  /// one.
  builtInCategories,
}
