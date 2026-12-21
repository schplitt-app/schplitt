import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/db/bundled.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Groups that live only on this device (ADR 0007): what the server does
/// for its groups, done here.
class LocalGroups {
  LocalGroups(this._db, this._store, [this._clock = DateTime.now]);

  final AppDatabase _db;
  final SyncStore _store;
  final DateTime Function() _clock;

  /// Creates a group with the user as its owner under [myName], with the
  /// default categories named in [language], and returns its ID.
  Future<String> create({
    required String name,
    required String baseCurrency,
    required String myName,
    required String language,
  }) => _db.transaction(() async {
    final id = newId();
    final me = newId();
    await _db
        .into(_db.groups)
        .insert(
          GroupsCompanion.insert(
            id: id,
            name: name,
            baseCurrency: baseCurrency,
            version: 1,
            me: me,
            myRole: MemberRole.owner.name,
            // As the server's default; members only matter once uploaded.
            membersCanInvite: true,
            membersCanManageMembers: true,
            membersCanEditAllEntries: true,
            aiAccess: Value(defaultAgentAccess.name),
            local: const Value(true),
            pulledAt: _clock(),
          ),
        );
    await _db
        .into(_db.members)
        .insert(
          MembersCompanion.insert(
            id: me,
            groupId: id,
            displayName: myName,
            role: MemberRole.owner.name,
            placeholder: false,
            removed: false,
            version: 1,
          ),
        );
    await _db.batch(
      (batch) => batch.insertAll(_db.categories, [
        for (final category in defaultCategories)
          CategoriesCompanion.insert(
            id: newId(),
            groupId: id,
            name: Value(defaultCategoryName(category, language)),
            icon: Value(category.icon),
            template: Value(category.key),
            version: 1,
          ),
      ]),
    );
    return id;
  });

  /// The local groups, by name, e.g. to offer their upload.
  Future<List<GroupRow>> all() =>
      (_db.select(_db.groups)
            ..where((g) => g.local.equals(true))
            ..orderBy([
              (g) => OrderingTerm.asc(g.name.collate(Collate.noCase)),
            ]))
          .get();

  /// The user's own member in every local group gets [name].
  Future<void> renameMe(String name) async {
    final mine = _db.selectOnly(_db.groups)
      ..addColumns([_db.groups.me])
      ..where(_db.groups.local.equals(true));
    await (_db.update(_db.members)..where((m) => m.id.isInQuery(mine))).write(
      MembersCompanion(displayName: Value(name)),
    );
  }

  /// Changes name, base currency or permissions; `null` keeps them. The
  /// settings page offers no new base currency once there are entries.
  Future<void> update(
    GroupRow group, {
    String? name,
    String? baseCurrency,
    Permissions? permissions,
    AgentAccessDto? aiAccess,
  }) => (_db.update(_db.groups)..where((g) => g.id.equals(group.id))).write(
    GroupsCompanion(
      name: Value.absentIfNull(name),
      baseCurrency: Value.absentIfNull(baseCurrency),
      membersCanInvite: Value.absentIfNull(permissions?.membersCanInvite),
      membersCanManageMembers: Value.absentIfNull(
        permissions?.membersCanManageMembers,
      ),
      membersCanEditAllEntries: Value.absentIfNull(
        permissions?.membersCanEditAllEntries,
      ),
      aiAccess: aiAccess == null ? const Value.absent() : Value(aiAccess.name),
    ),
  );

  Future<void> renamePlaceholder(MemberRow member, String name) =>
      (_db.update(_db.members)..where((m) => m.id.equals(member.id))).write(
        MembersCompanion(displayName: Value(name)),
      );

  /// Deletes [member], or, if an expense or payment names them, marks
  /// them removed: their entries and balance stay, as on the server, and
  /// the upload removes them there too (ADR 0007).
  Future<void> removePlaceholder(GroupRow group, MemberRow member) =>
      _db.transaction(() async {
        final id = member.id;
        final inGroup = _db.selectOnly(_db.expenses)
          ..addColumns([_db.expenses.id])
          ..where(_db.expenses.groupId.equals(group.id));
        final payer =
            await (_db.select(_db.expensePayers)
                  ..where(
                    (p) =>
                        p.memberId.equals(id) & p.expenseId.isInQuery(inGroup),
                  )
                  ..limit(1))
                .get();
        final share =
            await (_db.select(_db.expenseShares)
                  ..where(
                    (s) =>
                        s.memberId.equals(id) & s.expenseId.isInQuery(inGroup),
                  )
                  ..limit(1))
                .get();
        final payment =
            await (_db.select(_db.payments)
                  ..where(
                    (p) =>
                        p.groupId.equals(group.id) &
                        (p.fromMemberId.equals(id) | p.toMemberId.equals(id)),
                  )
                  ..limit(1))
                .get();
        final members = _db.members.update()..where((m) => m.id.equals(id));
        if (payer.isNotEmpty || share.isNotEmpty || payment.isNotEmpty) {
          await members.write(const MembersCompanion(removed: Value(true)));
          return;
        }
        await (_db.delete(_db.members)..where((m) => m.id.equals(id))).go();
      });

  /// Deletes the group with everything in it; its receipt files go with
  /// the next sweep.
  Future<void> delete(GroupRow group) => _store.dropGroup(group.id);
}

final localGroupsProvider = Provider<LocalGroups>(
  (ref) =>
      LocalGroups(ref.watch(databaseProvider), ref.watch(syncStoreProvider)),
);
