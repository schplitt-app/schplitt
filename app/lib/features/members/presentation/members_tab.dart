import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/core/widgets/name_dialog.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/groups/data/local_groups.dart';
import 'package:schplitt/features/invites/data/invites_repository.dart';
import 'package:schplitt/features/invites/presentation/create_invite_form.dart';
import 'package:schplitt/features/invites/presentation/open_invites.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt/features/members/domain/access.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Runs [action], which needs the server, and tells the user if it fails.
/// Returns whether it went through.
Future<bool> runOnline(
  BuildContext context,
  Future<void> Function() action,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } on UnsentChangesException {
    messenger.showSnackBar(SnackBar(content: Text(l10n.errorUnsentChanges)));
  } on MemberHasEntriesException {
    messenger.showSnackBar(SnackBar(content: Text(l10n.memberHasEntries)));
  } on Exception catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(apiFailureMessage(l10n, error))),
    );
  }
  return false;
}

/// The group's current members, with what the user may do to each.
class MembersTab extends ConsumerWidget {
  const MembersTab({required this.data, required this.onRefresh, super.key});

  final EntryFormData data;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final group = data.group;
    final access = Access.of(group);
    final pending =
        ref.watch(pendingIdsProvider(group.id)).value ?? const <String>{};
    final members = data.current;

    return RefreshIndicator(
      onRefresh: () async {
        if (access.canInvite) ref.invalidate(openInvitesProvider(group.id));
        await onRefresh();
      },
      child: ReadableWidth(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          // Room for both buttons below the last invite.
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 160),
          children: [
            for (final member in members)
              _MemberTile(
                group: group,
                member: member,
                access: access,
                pending: pending.contains(member.id),
              ),
            if (members.any((m) => m.placeholder))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Text(
                  l10n.membersPlaceholderHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (access.canInvite)
              OpenInvites(group: group, members: data.members, access: access),
          ],
        ),
      ),
    );
  }
}

/// Opens the form for an invite link, a personal one for [placeholder];
/// the group's open invites show it once it exists.
Future<void> showCreateInvite(
  BuildContext context,
  WidgetRef ref,
  GroupRow group, {
  MemberRow? placeholder,
}) => showEntryForm(
  context,
  CreateInviteForm(
    group: group,
    placeholder: placeholder,
    onCreated: () => ref.invalidate(openInvitesProvider(group.id)),
  ),
);

enum _Action { rename, invite, makeOwner, makeMember, remove }

class _MemberTile extends ConsumerWidget {
  const _MemberTile({
    required this.group,
    required this.member,
    required this.access,
    required this.pending,
  });

  final GroupRow group;
  final MemberRow member;
  final Access access;

  /// Added here and not sent yet: the server does not know it, so it
  /// cannot be changed yet.
  final bool pending;

  List<_Action> get _actions {
    if (pending) return const [];
    final owner = member.role == MemberRole.owner.name;
    return [
      if (member.placeholder && access.canManageMembers) _Action.rename,
      // Hands the placeholder over, so it needs both rights (ADR 0004).
      if (member.placeholder && access.canManageMembers && access.canInvite)
        _Action.invite,
      if (!member.placeholder && access.isOwner && !owner) _Action.makeOwner,
      if (!member.placeholder && access.isOwner && owner) _Action.makeMember,
      if (access.canRemove(group, member)) _Action.remove,
    ];
  }

  Future<void> _run(BuildContext context, WidgetRef ref, _Action action) async {
    final l10n = AppLocalizations.of(context);
    final admin = ref.read(groupAdminProvider);
    switch (action) {
      case _Action.rename:
        final name = await showNameDialog(
          context,
          validator: (name) =>
              isValidName(name) ? null : l10n.memberNameInvalid,
          title: l10n.placeholderRenameTitle,
          submit: l10n.save,
          initial: member.displayName,
        );
        if (name == null || !context.mounted) return;
        await runOnline(
          context,
          () => admin.renamePlaceholder(group, member, name),
        );
      case _Action.invite:
        await showCreateInvite(context, ref, group, placeholder: member);
      case _Action.makeOwner:
        await runOnline(
          context,
          () => admin.setRole(group, member, MemberRole.owner),
        );
      case _Action.makeMember:
        await runOnline(
          context,
          () => admin.setRole(group, member, MemberRole.member),
        );
      case _Action.remove:
        final confirmed = await confirmDelete(
          context,
          l10n.memberRemoveQuestion(member.displayName),
          title: l10n.memberRemoveTitle(member.displayName),
          action: l10n.memberRemove,
        );
        if (!confirmed || !context.mounted) return;
        await runOnline(context, () => admin.remove(group, member));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final actions = _actions;
    final me = member.id == group.me;

    Widget chip(String label, {bool accent = false}) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: accent ? colors.accentSoft : colors.sunken,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: accent ? colors.accent : colors.muted,
          ),
        ),
      ),
    );

    return ListTile(
      minTileHeight: 64,
      leading: CircleAvatar(
        backgroundColor: member.placeholder ? colors.sunken : colors.accentSoft,
        foregroundColor: member.placeholder ? colors.muted : colors.accent,
        child: Text(
          member.displayName.characters.firstOrNull?.toUpperCase() ?? '?',
        ),
      ),
      title: Text(
        member.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.titleMedium,
      ),
      subtitle: Wrap(
        children: [
          if (me) chip(l10n.memberYou),
          if (member.role == MemberRole.owner.name)
            chip(l10n.memberOwner, accent: true),
          if (member.placeholder) chip(l10n.memberPlaceholder),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pending)
            Tooltip(
              message: l10n.entryPending,
              child: Icon(
                Icons.cloud_upload_outlined,
                size: 18,
                color: colors.muted,
                semanticLabel: l10n.entryPending,
              ),
            ),
          if (actions.isNotEmpty)
            PopupMenuButton<_Action>(
              tooltip: l10n.memberActions(member.displayName),
              onSelected: (action) => _run(context, ref, action),
              itemBuilder: (context) => [
                for (final action in actions)
                  PopupMenuItem(
                    value: action,
                    child: Text(switch (action) {
                      _Action.rename => l10n.memberRename,
                      _Action.invite => l10n.memberInvitePersonal,
                      _Action.makeOwner => l10n.memberMakeOwner,
                      _Action.makeMember =>
                        me ? l10n.memberStepDown : l10n.memberMakeMember,
                      _Action.remove => l10n.memberRemove,
                    }),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
