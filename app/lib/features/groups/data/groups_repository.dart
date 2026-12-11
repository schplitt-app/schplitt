import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The user's groups as the offline store has them (ADR 0007).
class GroupsRepository {
  const GroupsRepository(this._db);

  final AppDatabase _db;

  /// By name; [onlyLocal] leaves out the server's groups, e.g. while
  /// signed out (ADR 0007).
  Stream<List<GroupRow>> watchAll({bool onlyLocal = false}) {
    final query = _db.select(_db.groups)
      ..orderBy([(g) => OrderingTerm.asc(g.name.collate(Collate.noCase))]);
    if (onlyLocal) query.where((g) => g.local.equals(true));
    return query.watch();
  }

  /// The group, or `null` once it is gone.
  Stream<GroupRow?> watch(String id) => (_db.select(
    _db.groups,
  )..where((g) => g.id.equals(id))).watchSingleOrNull();

  /// Members by name.
  Stream<List<MemberRow>> watchMembers(String groupId) =>
      (_db.select(_db.members)
            ..where((m) => m.groupId.equals(groupId))
            ..orderBy([
              (m) => OrderingTerm.asc(m.displayName.collate(Collate.noCase)),
            ]))
          .watch();

  Stream<List<CategoryRow>> watchCategories(String groupId) => (_db.select(
    _db.categories,
  )..where((c) => c.groupId.equals(groupId))).watch();

  /// The user's own balance in each group, in minor units of its base
  /// currency (positive: they get money), worked out in the store as
  /// `Balances.of` does, without loading the entries.
  Stream<Map<String, MyBalance>> watchMyBalances() => _db
      .customSelect(
        '''
SELECT g.id AS id,
  COALESCE((SELECT SUM(p.base_amount) FROM expense_payers p
    JOIN expenses e ON e.id = p.expense_id
    WHERE e.group_id = g.id AND p.member_id = g.me), 0)
  - COALESCE((SELECT SUM(s.base_amount) FROM expense_shares s
    JOIN expenses e ON e.id = s.expense_id
    WHERE e.group_id = g.id AND s.member_id = g.me), 0)
  + COALESCE((SELECT SUM(base_amount) FROM payments
    WHERE group_id = g.id AND from_member_id = g.me), 0)
  - COALESCE((SELECT SUM(base_amount) FROM payments
    WHERE group_id = g.id AND to_member_id = g.me), 0) AS balance,
  EXISTS (SELECT 1 FROM expenses WHERE group_id = g.id
      AND rate_source = 'estimate')
    OR EXISTS (SELECT 1 FROM payments WHERE group_id = g.id
      AND rate_source = 'estimate') AS estimated
FROM "groups" g''',
        readsFrom: {
          _db.groups,
          _db.expenses,
          _db.expensePayers,
          _db.expenseShares,
          _db.payments,
        },
      )
      .watch()
      .map(
        (rows) => {
          for (final row in rows)
            row.read<String>('id'): MyBalance(
              row.read<int>('balance'),
              estimated: row.read<bool>('estimated'),
            ),
        },
      );

  /// Decimals per currency code.
  Stream<Map<String, int>> watchMinorUnits() => _db
      .select(_db.currencies)
      .watch()
      .map((rows) => {for (final row in rows) row.code: row.minorUnits});
}

/// The user's own balance in a group ([GroupsRepository.watchMyBalances]).
@immutable
class MyBalance {
  const MyBalance(this.amount, {required this.estimated});

  /// Minor units of the base currency: positive gets money, negative owes.
  final int amount;

  /// Whether amounts estimated offline count in (ADR 0005).
  final bool estimated;

  @override
  bool operator ==(Object other) =>
      other is MyBalance &&
      other.amount == amount &&
      other.estimated == estimated;

  @override
  int get hashCode => Object.hash(amount, estimated);
}

final groupsRepositoryProvider = Provider<GroupsRepository>(
  (ref) => GroupsRepository(ref.watch(databaseProvider)),
);

/// The user's groups, by name; signed out only the local ones.
final groupsProvider = StreamProvider<List<GroupRow>>((ref) {
  final signedIn = ref.watch(
    authControllerProvider.select((session) => session != null),
  );
  return ref.watch(groupsRepositoryProvider).watchAll(onlyLocal: !signedIn);
});

final StreamProviderFamily<GroupRow?, String> groupProvider =
    StreamProvider.family(
      (ref, id) => ref.watch(groupsRepositoryProvider).watch(id),
    );

final StreamProviderFamily<List<MemberRow>, String> membersProvider =
    StreamProvider.family(
      (ref, groupId) =>
          ref.watch(groupsRepositoryProvider).watchMembers(groupId),
    );

final StreamProviderFamily<List<CategoryRow>, String> categoriesProvider =
    StreamProvider.family(
      (ref, groupId) =>
          ref.watch(groupsRepositoryProvider).watchCategories(groupId),
    );

final minorUnitsProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(groupsRepositoryProvider).watchMinorUnits(),
);

/// Creates groups, which works only online.
class GroupCreator {
  const GroupCreator(this._api, this._sync);

  final SchplittApi _api;
  final SyncService _sync;

  /// Creates a group the user owns and returns its ID, with whether it is
  /// stored here yet. Once the server has made it, it counts as created:
  /// if the pull after fails, the next sync brings it.
  Future<({String id, bool stored})> create({
    required String name,
    required String baseCurrency,
  }) async {
    final response = await _api.getGroupsApi().createGroup(
      createGroupRequest: CreateGroupRequest(
        (b) => b
          ..name = name
          ..baseCurrency = baseCurrency,
      ),
    );
    final id = response.requireData.id;
    try {
      await _sync.pullGroup(id);
    } on Exception {
      return (id: id, stored: false);
    }
    return (id: id, stored: true);
  }
}

final groupCreatorProvider = Provider<GroupCreator>(
  (ref) => GroupCreator(ref.watch(apiProvider), ref.watch(syncServiceProvider)),
);

/// The user's own balance per group ID.
final myBalancesProvider = StreamProvider<Map<String, MyBalance>>(
  (ref) => ref.watch(groupsRepositoryProvider).watchMyBalances(),
);
