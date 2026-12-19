import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_label.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_slider.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt/features/members/domain/access.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// What the page shows of a group.
typedef _Rights = ({
  bool invite,
  bool manageMembers,
  bool editAll,
  AgentAccessDto ai,
});

/// What members and AI apps may do in the group (ADR 0004, 0012). Each
/// change by an owner applies at once; others just see the values.
class GroupPermissionsPage extends ConsumerStatefulWidget {
  const GroupPermissionsPage({required this.group, super.key});

  /// The group as the page opened; the page follows its latest state.
  final GroupRow group;

  /// Servers before 0.1.0-rc.11 neither know nor take the AI setting.
  static bool knowsAiAccess(GroupRow group) =>
      group.local || group.aiAccess != null;

  @override
  ConsumerState<GroupPermissionsPage> createState() =>
      _GroupPermissionsPageState();
}

class _GroupPermissionsPageState extends ConsumerState<GroupPermissionsPage> {
  /// The rights while a change is on its way, and after that until the
  /// store has it; [_base] is the version it was made on.
  _Rights? _pending;
  int _base = 0;
  bool _busy = false;

  /// The level while the user drags the slider.
  AgentAccessDto? _dragging;

  static _Rights _of(GroupRow group) => (
    invite: group.membersCanInvite,
    manageMembers: group.membersCanManageMembers,
    editAll: group.membersCanEditAllEntries,
    ai: agentAccessNamed(group.aiAccess, defaultAgentAccess),
  );

  Future<void> _change(GroupRow group, _Rights next) async {
    final now = _of(group);
    final permissions =
        (next.invite, next.manageMembers, next.editAll) !=
        (now.invite, now.manageMembers, now.editAll);
    setState(() {
      _pending = next;
      _base = group.version;
      _busy = true;
    });
    final saved = await runOnline(
      context,
      () => ref
          .read(groupAdminProvider)
          .updateGroup(
            group,
            permissions: permissions
                ? Permissions(
                    (b) => b
                      ..membersCanInvite = next.invite
                      ..membersCanManageMembers = next.manageMembers
                      ..membersCanEditAllEntries = next.editAll,
                  )
                : null,
            aiAccess: next.ai != now.ai ? next.ai : null,
          ),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      // Refused: back to what the group has. Local groups have no version
      // to wait for.
      if (!saved || group.local) _pending = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final provider = groupProvider(widget.group.id);
    ref.listen(provider, (_, next) {
      final version = next.value?.version;
      if (_pending != null && version != null && version > _base) {
        setState(() => _pending = null);
      }
    });
    final group = ref.watch(provider).value ?? widget.group;
    final rights = _pending ?? _of(group);
    final editable = Access.of(group).canChangeSettings;
    final switches = [
      (
        l10n.permissionInvite,
        l10n.permissionInviteHint,
        rights.invite,
        (bool on) => (
          invite: on,
          manageMembers: rights.manageMembers,
          editAll: rights.editAll,
          ai: rights.ai,
        ),
      ),
      (
        l10n.permissionManageMembers,
        l10n.permissionManageMembersHint,
        rights.manageMembers,
        (bool on) => (
          invite: rights.invite,
          manageMembers: on,
          editAll: rights.editAll,
          ai: rights.ai,
        ),
      ),
      (
        l10n.permissionEditAll,
        l10n.permissionEditAllHint,
        rights.editAll,
        (bool on) => (
          invite: rights.invite,
          manageMembers: rights.manageMembers,
          editAll: on,
          ai: rights.ai,
        ),
      ),
    ];

    return SettingsTopicPage(
      title: l10n.settingsRights,
      hint: !editable
          ? null
          : group.local
          ? l10n.settingsAtOnce
          : '${l10n.settingsAtOnce} ${l10n.settingsOnline}',
      children: [
        if (!editable)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: FormNote(l10n.settingsReadOnly),
          ),
        // Permissions only matter with other accounts in the group; a
        // local group keeps the defaults until uploaded.
        if (!group.local) ...[
          ListTile(
            title: Text(
              l10n.settingsPermissions,
              style: theme.textTheme.titleMedium,
            ),
            subtitle: Text(l10n.settingsPermissionsHint),
          ),
          for (final (label, hint, value, changed) in switches)
            if (editable)
              SwitchListTile(
                title: Text(label),
                subtitle: Text(hint),
                value: value,
                onChanged: _busy ? null : (on) => _change(group, changed(on)),
              )
            else
              ListTile(
                title: Text(label),
                subtitle: Text(
                  value ? l10n.permissionAllowed : l10n.permissionNotAllowed,
                ),
              ),
          const SizedBox(height: 16),
        ],
        if (GroupPermissionsPage.knowsAiAccess(group))
          if (editable)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: AgentAccessSlider(
                title: l10n.settingsAiAccess,
                hint: l10n.settingsAiAccessHint,
                value: _dragging ?? rights.ai,
                onChanged: _busy
                    ? null
                    : (level) => setState(() => _dragging = level),
                onChangeEnd: (level) {
                  setState(() => _dragging = null);
                  if (level == rights.ai) return;
                  final next = (
                    invite: rights.invite,
                    manageMembers: rights.manageMembers,
                    editAll: rights.editAll,
                    ai: level,
                  );
                  unawaited(_change(group, next));
                },
              ),
            )
          else
            ListTile(
              title: Text(l10n.settingsAiAccess),
              subtitle: Text(agentAccessLabel(l10n, rights.ai)),
            ),
      ],
    );
  }
}
