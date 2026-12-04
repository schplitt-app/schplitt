import 'package:flutter/foundation.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// What the user may do in a group, as the server's `GroupAccess` decides
/// it (ADR 0004). The server checks again; this only hides actions it
/// would refuse.
@immutable
class Access {
  factory Access.of(GroupRow group) {
    final isOwner = group.myRole == MemberRole.owner.name;
    return Access._(
      isOwner: isOwner,
      canManageMembers: isOwner || group.membersCanManageMembers,
      // Invites need the server (ADR 0007).
      canInvite: !group.local && (isOwner || group.membersCanInvite),
    );
  }

  const Access._({
    required this.isOwner,
    required this.canManageMembers,
    required this.canInvite,
  });

  final bool isOwner;

  /// Add, rename and remove placeholders, and remove members who are not
  /// owners.
  final bool canManageMembers;

  /// Create invite links.
  final bool canInvite;

  /// Rename the group, change its currency or permissions, delete it, and
  /// change roles.
  bool get canChangeSettings => isOwner;

  /// Removing someone else; leaving is always allowed.
  bool canRemove(GroupRow group, MemberRow target) {
    if (target.id == group.me || target.removed) return false;
    return target.role == MemberRole.owner.name ? isOwner : canManageMembers;
  }
}
