import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:schplitt/core/api/api_client.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_service.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Changes to a group and its members. Only adding a placeholder works
/// offline (ADR 0007); the rest asks the server at once and then pulls
/// the group, so the store shows the server's answer (ADR 0005). Local
/// groups change on the device only (ADR 0007).
class GroupAdmin {
  GroupAdmin(this._db, this._store, this._api, this._sync, this._local);

  final AppDatabase _db;
  final SyncStore _store;
  final SchplittApi _api;
  final SyncService _sync;
  final LocalGroups _local;

  /// Adds a placeholder offline: queued, and shown at once.
  Future<String> addPlaceholder(GroupRow group, String name) =>
      _db.transaction(() async {
        final id = newId();
        await _store.enqueue(
          Mutation.addPlaceholder(
            groupId: group.id,
            memberId: id,
            member: AddPlaceholderRequest((b) => b..displayName = name),
          ),
        );
        await _db
            .into(_db.members)
            .insert(
              MembersCompanion.insert(
                id: id,
                groupId: group.id,
                displayName: name,
                role: MemberRole.member.name,
                placeholder: true,
                removed: false,
                version: 0,
              ),
            );
        return id;
      });

  Future<void> renamePlaceholder(
    GroupRow group,
    MemberRow member,
    String name,
  ) => group.local
      ? _local.renamePlaceholder(member, name)
      : _updateMember(group, member, (b) => b..displayName = name);

  Future<void> setRole(GroupRow group, MemberRow member, MemberRole role) =>
      _updateMember(group, member, (b) => b..role = role);

  Future<void> _updateMember(
    GroupRow group,
    MemberRow member,
    void Function(UpdateMemberRequestBuilder) change,
  ) async {
    await _api.getMembersApi().updateMember(
      groupId: group.id,
      memberId: member.id,
      updateMemberRequest: UpdateMemberRequest(
        (b) => change(b..version = member.version),
      ),
    );
    await _refresh(group.id);
  }

  /// Removes someone else; their entries and balance stay.
  Future<void> remove(GroupRow group, MemberRow member) async {
    if (group.local) {
      await _local.removePlaceholder(group, member);
      return;
    }
    await _api.getMembersApi().removeMember(
      groupId: group.id,
      memberId: member.id,
      version: member.version,
    );
    await _refresh(group.id);
  }

  /// Leaves the group. Changes not sent yet go out first, since leaving
  /// drops the group from the device with its outbox.
  Future<void> leave(GroupRow group) async {
    await _sendPending(group.id);
    final me = await (_db.select(
      _db.members,
    )..where((m) => m.id.equals(group.me))).getSingle();
    await _api.getMembersApi().removeMember(
      groupId: group.id,
      memberId: me.id,
      version: me.version,
    );
    await _store.dropGroup(group.id);
  }

  /// Changes name, base currency or permissions; `null` keeps them.
  Future<void> updateGroup(
    GroupRow group, {
    String? name,
    String? baseCurrency,
    Permissions? permissions,
    AgentAccessDto? aiAccess,
  }) async {
    if (group.local) {
      await _local.update(
        group,
        name: name,
        baseCurrency: baseCurrency,
        permissions: permissions,
        aiAccess: aiAccess,
      );
      return;
    }
    await _api.getGroupsApi().updateGroup(
      groupId: group.id,
      updateGroupRequest: UpdateGroupRequest(
        (b) => b
          ..version = group.version
          ..name = name
          ..baseCurrency = baseCurrency
          ..permissions = permissions?.toBuilder()
          ..aiAccess = aiAccess,
      ),
    );
    await _refresh(group.id);
  }

  /// Deletes the group for everyone, owners only.
  Future<void> deleteGroup(GroupRow group) async {
    if (group.local) {
      await _local.delete(group);
      return;
    }
    await _api.getGroupsApi().deleteGroup(
      groupId: group.id,
      version: group.version,
    );
    await _store.dropGroup(group.id);
  }

  /// Pushes the outbox; throws [UnsentChangesException] if changes of
  /// [groupId] are still waiting afterwards, e.g. offline, or the server
  /// refused some that the user has neither applied again nor discarded.
  Future<void> _sendPending(String groupId) async {
    await _sync.push();
    final waiting = await (_db.select(
      _db.outbox,
    )..where((o) => o.groupId.equals(groupId))).get();
    final refused = await (_db.select(
      _db.syncIssues,
    )..where((i) => i.groupId.equals(groupId))).get();
    if (waiting.isNotEmpty || refused.isNotEmpty) {
      throw const UnsentChangesException();
    }
  }

  /// The server has the change; if the pull after it fails, the next sync
  /// brings it.
  Future<void> _refresh(String groupId) async {
    try {
      await _sync.pullGroup(groupId);
    } on Exception {
      return;
    }
  }
}

/// Changes of the group wait in the outbox, or were refused and wait for
/// the user; leaving would lose them.
class UnsentChangesException implements Exception {
  const UnsentChangesException();
}

final groupAdminProvider = Provider<GroupAdmin>(
  (ref) => GroupAdmin(
    ref.watch(databaseProvider),
    ref.watch(syncStoreProvider),
    ref.watch(apiProvider),
    ref.watch(syncServiceProvider),
    ref.watch(localGroupsProvider),
  ),
);
