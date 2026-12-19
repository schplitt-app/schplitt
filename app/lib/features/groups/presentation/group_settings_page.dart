import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/categories/presentation/categories_page.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/export/presentation/group_export_section.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/groups/presentation/group_general_page.dart';
import 'package:schplitt/features/groups/presentation/group_permissions_page.dart';
import 'package:schplitt/features/groups/presentation/local_group_upload.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt/features/members/domain/access.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/features/notifications/presentation/group_mute_switch.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// The group's settings as cards, each opening a page of its own, and
/// leaving or deleting the group (ADR 0004).
class GroupSettingsPage extends ConsumerStatefulWidget {
  const GroupSettingsPage({required this.group, super.key});

  /// The group as the page opened; the page follows its latest state.
  final GroupRow group;

  @override
  ConsumerState<GroupSettingsPage> createState() => _GroupSettingsPageState();
}

class _GroupSettingsPageState extends ConsumerState<GroupSettingsPage> {
  bool _busy = false;

  GroupRow get _latest =>
      ref.read(groupProvider(widget.group.id)).value ?? widget.group;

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

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDelete(
      context,
      l10n.leaveConfirmQuestion,
      title: l10n.leaveConfirmTitle(_latest.name),
      action: l10n.leaveSubmit,
    )) {
      return;
    }
    if (!mounted) return;
    await _away(() => ref.read(groupAdminProvider).leave(_latest));
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    if (!await confirmDelete(
      context,
      l10n.groupDeleteConfirmQuestion,
      title: l10n.groupDeleteConfirmTitle(_latest.name),
      action: l10n.groupDeleteSubmit,
    )) {
      return;
    }
    if (!mounted) return;
    await _away(() => ref.read(groupAdminProvider).deleteGroup(_latest));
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
    final group =
        ref.watch(groupProvider(widget.group.id)).value ?? widget.group;
    final own = ref
        .watch(categoriesProvider(group.id))
        .value
        ?.where((category) => category.key == null)
        .length;
    final access = Access.of(group);
    final knowsAi = GroupPermissionsPage.knowsAiAccess(group);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.groupSettings)),
      body: SafeArea(
        top: false,
        child: ReadableWidth(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              SettingsCard(
                icon: Icons.tune,
                title: l10n.settingsGeneral,
                summary: '${group.name} · ${group.baseCurrency}',
                onTap: () => openSettingsPage<void>(
                  context,
                  GroupGeneralPage(group: group),
                ),
              ),
              SettingsCard(
                icon: Icons.label_outline,
                title: l10n.categoriesTitle,
                summary: own == null ? null : l10n.categoriesSummary(own),
                onTap: () => openSettingsPage<void>(
                  context,
                  CategoriesPage(group: group),
                ),
              ),
              // A single switch, so it needs no page.
              if (!group.local)
                SettingsFrame(child: GroupMuteSwitch(groupId: group.id)),
              if (!group.local || knowsAi)
                SettingsCard(
                  icon: Icons.verified_user_outlined,
                  title: l10n.settingsRights,
                  summary: group.local
                      ? l10n.settingsAiAccess
                      : knowsAi
                      ? l10n.settingsRightsSummary
                      : l10n.settingsPermissions,
                  onTap: () => openSettingsPage<void>(
                    context,
                    GroupPermissionsPage(group: group),
                  ),
                ),
              SettingsCard(
                icon: Icons.file_download_outlined,
                title: l10n.exportTitle,
                summary: l10n.exportSummary,
                onTap: () => openSettingsPage<void>(
                  context,
                  SettingsTopicPage(
                    title: l10n.exportTitle,
                    hint: l10n.exportHint,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: GroupExportSection(groupId: group.id),
                      ),
                    ],
                  ),
                ),
              ),
              // Uploading, or the sign-in it needs (ADR 0007).
              if (group.local)
                LocalGroupCard(
                  group: group,
                  margin: const EdgeInsets.only(bottom: 12),
                ),
              if (!group.local || access.canChangeSettings)
                const SettingsDivider(),
              if (!group.local)
                SettingsCard(
                  icon: Icons.logout,
                  title: l10n.leaveSubmit,
                  summary: l10n.leaveHint,
                  opensPage: false,
                  danger: true,
                  onTap: _busy ? null : _leave,
                ),
              if (access.canChangeSettings)
                SettingsCard(
                  icon: Icons.delete_outline,
                  title: l10n.groupDeleteSubmit,
                  summary: l10n.groupDeleteHint,
                  opensPage: false,
                  danger: true,
                  onTap: _busy ? null : _delete,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
