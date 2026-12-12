import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/widgets/currency_menu.dart';
import 'package:schplitt/features/ai_apps/domain/agent_access.dart';
import 'package:schplitt/features/ai_apps/presentation/agent_access_label.dart';
import 'package:schplitt/features/categories/presentation/categories_page.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/export/presentation/group_export_section.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/groups/presentation/local_group_upload.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt/features/members/domain/access.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/features/notifications/presentation/group_mute_switch.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// Name, base currency and permissions of a group, which owners change,
/// and leaving or deleting it (ADR 0004). Needs the server.
class GroupSettingsPage extends ConsumerStatefulWidget {
  const GroupSettingsPage({required this.group, super.key});

  /// The group as the page opened.
  final GroupRow group;

  @override
  ConsumerState<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends ConsumerState<GroupSettingsPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.group.name);
  late String _currency = widget.group.baseCurrency;
  late bool _invite = widget.group.membersCanInvite;
  late bool _manageMembers = widget.group.membersCanManageMembers;
  late bool _editAll = widget.group.membersCanEditAllEntries;
  late AgentAccessDto _aiAccess = _groupAiAccess(widget.group);
  bool _busy = false;

  /// The group the fields started from; changes are based on its
  /// version, so a change someone made meanwhile is not overwritten but
  /// answered with a conflict.
  late GroupRow _group = widget.group;

  bool get _dirty =>
      _name.text.trim() != _group.name ||
      _currency != _group.baseCurrency ||
      _permissionsChanged ||
      _aiAccessChanged;

  /// Servers before 0.1.0-rc.11 neither know nor take the setting.
  bool get _aiAccessKnown => _group.local || _group.aiAccess != null;

  bool get _aiAccessChanged => _aiAccess != _groupAiAccess(_group);

  static AgentAccessDto _groupAiAccess(GroupRow group) =>
      agentAccessNamed(group.aiAccess, AgentAccessDto.editAll);

  /// A sync brought a newer state: show it, unless the user is changing
  /// the settings too.
  void _follow(GroupRow? latest) {
    if (latest == null) return;
    // Uploaded meanwhile (ADR 0007): changes go to the server from now on.
    if (latest.local != _group.local) {
      setState(() => _group = _group.copyWith(local: latest.local));
    }
    if (latest.version <= _group.version) return;
    if (_busy || _dirty) return;
    setState(() {
      _group = latest;
      _name.text = latest.name;
      _currency = latest.baseCurrency;
      _invite = latest.membersCanInvite;
      _manageMembers = latest.membersCanManageMembers;
      _editAll = latest.membersCanEditAllEntries;
      _aiAccess = _groupAiAccess(latest);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _permissionsChanged =>
      _invite != _group.membersCanInvite ||
      _manageMembers != _group.membersCanManageMembers ||
      _editAll != _group.membersCanEditAllEntries;

  /// Runs [action] with the page locked; it stays locked only if the
  /// action went through and the page is closing.
  Future<void> _busyWhile(Future<bool> Function() action) async {
    setState(() => _busy = true);
    var done = false;
    try {
      done = await action();
    } finally {
      if (mounted && !done) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final name = _name.text.trim();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await _busyWhile(() async {
      final saved = await runOnline(
        context,
        () => ref
            .read(groupAdminProvider)
            .updateGroup(
              _group,
              name: name != _group.name ? name : null,
              baseCurrency: _currency != _group.baseCurrency ? _currency : null,
              permissions: _permissionsChanged
                  ? Permissions(
                      (b) => b
                        ..membersCanInvite = _invite
                        ..membersCanManageMembers = _manageMembers
                        ..membersCanEditAllEntries = _editAll,
                    )
                  : null,
              aiAccess: _aiAccessChanged ? _aiAccess : null,
            ),
      );
      if (saved) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.settingsSaved)));
        navigator.pop();
      }
      return saved;
    });
  }

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDelete(
      context,
      l10n.leaveConfirmQuestion,
      title: l10n.leaveConfirmTitle(_group.name),
      action: l10n.leaveSubmit,
    )) {
      return;
    }
    if (!mounted) return;
    await _away(() => ref.read(groupAdminProvider).leave(_group));
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDelete(
      context,
      l10n.groupDeleteConfirmQuestion,
      title: l10n.groupDeleteConfirmTitle(_group.name),
      action: l10n.groupDeleteSubmit,
    )) {
      return;
    }
    if (!mounted) return;
    await _away(() => ref.read(groupAdminProvider).deleteGroup(_group));
  }

  /// Leaves or deletes the group, then shows the list of groups.
  Future<void> _away(Future<void> Function() action) async {
    final router = GoRouter.of(context);
    final navigator = Navigator.of(context);
    await _busyWhile(() async {
      final done = await runOnline(context, action);
      if (done) {
        navigator.pop();
        router.go(Routes.groups);
      }
      return done;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    ref.listen(groupProvider(_group.id), (_, next) => _follow(next.value));
    // Rights follow the latest state, e.g. after losing the owner role.
    final access = Access.of(
      ref.watch(groupProvider(_group.id)).value ?? _group,
    );
    final editable = access.canChangeSettings && !_busy;
    final codes = [...?ref.watch(minorUnitsProvider).value?.keys]..sort();
    // The server refuses a new base currency once there are entries.
    final hasEntries =
        ref.watch(entriesProvider(_group.id)).value?.isNotEmpty ?? true;

    Widget section(String title, String hint, Widget action) => Padding(
      padding: const EdgeInsets.only(top: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(hint, style: muted),
          const SizedBox(height: 12),
          action,
        ],
      ),
    );
    final danger = OutlinedButton.styleFrom(
      foregroundColor: theme.colorScheme.error,
    );

    return Scaffold(
      appBar: AppBar(
        leading: const CloseButton(),
        title: Text(l10n.groupSettings),
        actions: [
          if (access.canChangeSettings)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: FilledButton(
                onPressed: editable ? _save : null,
                child: Text(l10n.save),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ReadableWidth(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                if (!access.canChangeSettings) ...[
                  FormNote(l10n.settingsReadOnly),
                  const SizedBox(height: 16),
                ],
                if (!_group.local) ...[
                  Text(l10n.settingsOnline, style: muted),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _name,
                  enabled: editable,
                  maxLength: nameMax,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: l10n.groupName),
                  validator: (value) =>
                      isValidName(value ?? '') ? null : l10n.groupNameInvalid,
                ),
                const SizedBox(height: 12),
                CurrencyMenu(
                  currency: _currency,
                  codes: codes,
                  enabled: editable && !hasEntries,
                  label: l10n.groupBaseCurrency,
                  helperText: l10n.settingsCurrencyHint,
                  onSelected: (code) => setState(() => _currency = code),
                ),
                // Permissions only matter with other accounts in the
                // group; a local group keeps the defaults until uploaded.
                if (!_group.local) ...[
                  const SizedBox(height: 24),
                  Text(
                    l10n.settingsPermissions,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(l10n.settingsPermissionsHint, style: muted),
                  for (final (label, hint, value, set) in [
                    (
                      l10n.permissionInvite,
                      l10n.permissionInviteHint,
                      _invite,
                      (bool on) => _invite = on,
                    ),
                    (
                      l10n.permissionManageMembers,
                      l10n.permissionManageMembersHint,
                      _manageMembers,
                      (bool on) => _manageMembers = on,
                    ),
                    (
                      l10n.permissionEditAll,
                      l10n.permissionEditAllHint,
                      _editAll,
                      (bool on) => _editAll = on,
                    ),
                  ])
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(label),
                      subtitle: Text(hint),
                      value: value,
                      onChanged: editable
                          ? (on) => setState(() => set(on))
                          : null,
                    ),
                ],
                if (_aiAccessKnown) ...[
                  const SizedBox(height: 24),
                  DropdownButtonFormField<AgentAccessDto>(
                    // A sync may bring another level; show it.
                    key: ValueKey(_aiAccess),
                    isExpanded: true,
                    initialValue: _aiAccess,
                    decoration: InputDecoration(
                      labelText: l10n.settingsAiAccess,
                      helperText: l10n.settingsAiAccessHint,
                      helperMaxLines: 6,
                    ),
                    onChanged: editable
                        ? (level) {
                            if (level != null) {
                              setState(() => _aiAccess = level);
                            }
                          }
                        : null,
                    items: [
                      for (final level in agentLevels)
                        DropdownMenuItem(
                          value: level,
                          child: Text(agentAccessLabel(l10n, level)),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                // Categories work offline, unlike the rest of the page.
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.label_outline),
                  title: Text(l10n.categoriesTitle),
                  subtitle: Text(l10n.categoriesTileHint),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CategoriesPage(group: _group),
                    ),
                  ),
                ),
                // The export works offline too.
                section(
                  l10n.exportTitle,
                  l10n.exportHint,
                  GroupExportSection(groupId: _group.id),
                ),
                if (_group.local)
                  // Uploading, or the sign-in it needs (ADR 0007).
                  Padding(
                    padding: const EdgeInsets.only(top: 24),
                    child: LocalGroupCard(
                      group: _group,
                      margin: EdgeInsets.zero,
                    ),
                  )
                else ...[
                  const SizedBox(height: 24),
                  Text(
                    l10n.notificationsTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  GroupMuteSwitch(groupId: _group.id),
                  section(
                    l10n.leaveTitle,
                    l10n.leaveHint,
                    OutlinedButton.icon(
                      style: danger,
                      onPressed: _busy ? null : _leave,
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.leaveSubmit),
                    ),
                  ),
                ],
                if (access.canChangeSettings)
                  section(
                    l10n.groupDeleteTitle,
                    l10n.groupDeleteHint,
                    OutlinedButton.icon(
                      style: danger,
                      onPressed: _busy ? null : _delete,
                      icon: const Icon(Icons.delete_outline),
                      label: Text(l10n.groupDeleteSubmit),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
