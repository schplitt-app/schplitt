import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/invites/data/invites_repository.dart';
import 'package:schplitt/features/members/domain/access.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The group's invites that still work, from the server; members revoke
/// their own, owners all of them (ADR 0004).
class OpenInvites extends ConsumerWidget {
  const OpenInvites({
    required this.group,
    required this.members,
    required this.access,
    super.key,
  });

  final GroupRow group;

  /// All members the store knows, removed ones included.
  final List<MemberRow> members;
  final Access access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final invites = ref.watch(openInvitesProvider(group.id));
    final names = MemberNames(l10n, members, me: group.me);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.MMMd(locale).add_jm();

    Widget note(String text, {Color? color}) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Text(text, style: muted?.copyWith(color: color)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 4),
          child: Text(l10n.invitesTitle, style: theme.textTheme.titleMedium),
        ),
        switch (invites) {
          AsyncData(value: final list) when list.isEmpty => note(
            l10n.invitesNone,
          ),
          AsyncData(value: final list) => Column(
            children: [
              for (final invite in list)
                _InviteTile(
                  group: group,
                  invite: invite,
                  title: switch (invite.placeholderId) {
                    final id? => l10n.invitePersonalFor(names.name(id)),
                    null => l10n.inviteGeneral,
                  },
                  subtitle: [
                    l10n.inviteCreatedBy(names.name(invite.createdBy)),
                    l10n.inviteUntil(
                      dateFormat.format(invite.expiresAt.toLocal()),
                    ),
                    switch (invite.maxUses) {
                      final max? => l10n.inviteUsesOf(invite.uses, max),
                      null => l10n.inviteUses(invite.uses),
                    },
                  ].join(' · '),
                  canRevoke: access.isOwner || invite.createdBy == group.me,
                ),
            ],
          ),
          AsyncError(:final error) => note(
            apiFailureMessage(l10n, error),
            color: theme.colorScheme.error,
          ),
          _ => const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
      ],
    );
  }
}

class _InviteTile extends ConsumerWidget {
  const _InviteTile({
    required this.group,
    required this.invite,
    required this.title,
    required this.subtitle,
    required this.canRevoke,
  });

  final GroupRow group;
  final InviteResponse invite;
  final String title;
  final String subtitle;
  final bool canRevoke;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(Icons.link),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: canRevoke
          ? TextButton(
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final revoked = await runOnline(
                  context,
                  () => ref
                      .read(invitesRepositoryProvider)
                      .revoke(group.id, invite.id),
                );
                if (!context.mounted) return;
                ref.invalidate(openInvitesProvider(group.id));
                if (revoked) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.inviteRevoked)),
                  );
                }
              },
              child: Text(l10n.inviteRevoke),
            )
          : null,
    );
  }
}
