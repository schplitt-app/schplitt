import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/format/names.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/widgets/name_dialog.dart';
import 'package:schplitt/core/widgets/settings_cards.dart';
import 'package:schplitt/features/activity/presentation/activity_page.dart';
import 'package:schplitt/features/balances/data/balances_provider.dart';
import 'package:schplitt/features/balances/presentation/balances_tab.dart';
import 'package:schplitt/features/entries/data/entries_repository.dart';
import 'package:schplitt/features/entries/presentation/entries_tab.dart';
import 'package:schplitt/features/entries/presentation/entry_list.dart';
import 'package:schplitt/features/entries/presentation/expense_form.dart';
import 'package:schplitt/features/entries/presentation/form_parts.dart';
import 'package:schplitt/features/entries/presentation/labels.dart';
import 'package:schplitt/features/entries/presentation/new_entry_form.dart';
import 'package:schplitt/features/entries/presentation/payment_form.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/groups/presentation/group_settings_page.dart';
import 'package:schplitt/features/groups/presentation/local_group_upload.dart';
import 'package:schplitt/features/members/data/group_admin.dart';
import 'package:schplitt/features/members/domain/access.dart';
import 'package:schplitt/features/members/presentation/members_tab.dart';
import 'package:schplitt/features/statistics/presentation/statistics_tab.dart';
import 'package:schplitt/features/sync/presentation/sync_indicator.dart';
import 'package:schplitt/features/sync/presentation/sync_issues_card.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// A group with four fixed tabs for its entries, balances, statistics and
/// members, from the offline store; the activity (from the server) and
/// the settings open from the app bar.
class GroupPage extends ConsumerStatefulWidget {
  const GroupPage({required this.groupId, this.embedded = false, super.key});

  final String groupId;

  /// Shown next to the group list on wide screens, without a way back.
  final bool embedded;

  @override
  ConsumerState<GroupPage> createState() => _GroupPageState();
}

class _GroupPageState extends ConsumerState<GroupPage>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 4, vsync: this);

  String get groupId => widget.groupId;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _addPlaceholder(EntryFormData data) async {
    final l10n = AppLocalizations.of(context);
    final name = await showNameDialog(
      context,
      validator: (name) => isValidName(name) ? null : l10n.memberNameInvalid,
      title: l10n.placeholderAddTitle,
      submit: l10n.placeholderAddSubmit,
      description: l10n.placeholderAddDescription,
    );
    if (name == null || !mounted) return;
    try {
      await ref.read(groupAdminProvider).addPlaceholder(data.group, name);
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.entrySaveFailed)));
      return;
    }
    unawaited(_sync());
  }

  /// A page of its own with a way back on phones, a dialog next to the
  /// group list on wide screens.
  Future<void> _openActivity(BuildContext context) {
    final page = ActivityPage(groupId: groupId);
    if (isWide(context)) return showEntryForm(context, page);
    return Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _sync() => ref.read(syncControllerProvider.notifier).sync();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final group = ref.watch(groupProvider(groupId));
    final members = ref.watch(membersProvider(groupId)).value;
    final categories = ref.watch(categoriesProvider(groupId)).value;
    final minorUnits = ref.watch(minorUnitsProvider).value;
    final entries = ref.watch(entriesProvider(groupId)).value;
    final balances = ref.watch(balancesProvider(groupId)).value;
    final groupRow = group.value;

    final Widget body;
    EntryFormData? formData;
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    if (group.hasValue && groupRow == null) {
      // Gone with a sync: deleted, or the user left.
      body = _Message(l10n.errorNotFound);
    } else if (!signedIn && groupRow != null && !groupRow.local) {
      // The session ended, e.g. in guest mode (ADR 0007): changes would
      // wait unseen until the user signs in again.
      body = _Message(l10n.groupSignedOut);
    } else if (groupRow == null ||
        members == null ||
        categories == null ||
        minorUnits == null ||
        entries == null ||
        balances == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final form = formData = EntryFormData(
        group: groupRow,
        members: members,
        categories: categories,
        minorUnits: minorUnits,
      );
      void open(Entry entry) => showEntryForm(context, switch (entry) {
        ExpenseEntry() => ExpenseForm(data: form, entry: entry),
        PaymentEntry(:final payment) => PaymentForm(
          data: form,
          payment: payment,
        ),
      });
      final locale = Localizations.localeOf(context).toLanguageTag();
      final data = EntryContext(
        group: groupRow,
        names: MemberNames(l10n, members, me: groupRow.me),
        categories: {for (final c in categories) c.id: c},
        minorUnits: minorUnits,
        locale: locale,
      );
      final mine = balances.of(groupRow.me);
      body = TabBarView(
        controller: _tabs,
        children: [
          EntriesTab(
            form: form,
            data: data,
            entries: entries,
            header: [
              if (groupRow.local) LocalGroupCard(group: groupRow),
              SyncIssuesCard(groupId: groupId),
              if (entries.isNotEmpty)
                MyBalanceCard(
                  amount: mine,
                  text: data.base(mine.abs()),
                  onSettle: () => _tabs.animateTo(1),
                ),
            ],
            onOpen: open,
            onRefresh: _sync,
          ),
          BalancesTab(data: form, balances: balances, onRefresh: _sync),
          StatisticsTab(data: form, entries: entries, onRefresh: _sync),
          MembersTab(data: form, onRefresh: _sync),
        ],
      );
    }

    final access = groupRow == null ? null : Access.of(groupRow);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Text(groupRow?.name ?? ''),
        actions: [
          const SyncIndicator(),
          if (groupRow != null && (signedIn || groupRow.local)) ...[
            IconButton(
              tooltip: l10n.tabActivity,
              icon: const Icon(Icons.history),
              onPressed: () => _openActivity(context),
            ),
            IconButton(
              tooltip: l10n.groupSettings,
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => openSettingsPage<void>(
                context,
                GroupSettingsPage(group: groupRow),
              ),
            ),
          ],
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabs,
          // Four fixed tabs, each with an icon, so all fit on narrow
          // phones; the activity and the settings are in the app bar.
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: [
            Tab(
              icon: const Icon(Icons.receipt_long_outlined),
              text: l10n.tabEntries,
            ),
            Tab(
              icon: const Icon(Icons.account_balance_wallet_outlined),
              text: l10n.tabBalances,
            ),
            Tab(icon: const Icon(Icons.bar_chart), text: l10n.tabStatistics),
            Tab(icon: const Icon(Icons.group_outlined), text: l10n.tabMembers),
          ],
        ),
      ),
      // The buttons follow the swipe between tabs themselves.
      floatingActionButtonAnimator: FloatingActionButtonAnimator.noAnimation,
      floatingActionButton: switch (formData) {
        final form? => _TabButtons(
          tabs: _tabs,
          buttons: {
            0: _AddButton(data: form),
            if (access != null && (access.canInvite || access.canManageMembers))
              3: _MemberButtons(
                access: access,
                onInvite: () => showCreateInvite(context, ref, form.group),
                onAddPlaceholder: () => _addPlaceholder(form),
              ),
          },
        ),
        null => null,
      },
      body: body,
    );
  }
}

/// Invites people (large) and adds a placeholder, small next to the
/// invite button, as far as the user may.
class _MemberButtons extends StatelessWidget {
  const _MemberButtons({
    required this.access,
    required this.onInvite,
    required this.onAddPlaceholder,
  });

  final Access access;
  final VoidCallback onInvite;
  final VoidCallback onAddPlaceholder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = access.canInvite;
    final placeholder = small
        ? FloatingActionButton.small(
            heroTag: 'add-placeholder',
            tooltip: l10n.placeholderAdd,
            backgroundColor: theme.colorScheme.surfaceContainerHigh,
            foregroundColor: theme.colorScheme.onSurface,
            onPressed: onAddPlaceholder,
            child: const Icon(Icons.person_add_alt),
          )
        : FloatingActionButton.extended(
            heroTag: 'add-placeholder',
            onPressed: onAddPlaceholder,
            icon: const Icon(Icons.person_add_alt),
            label: Text(l10n.placeholderAdd),
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (access.canManageMembers) placeholder,
        if (access.canManageMembers && access.canInvite)
          const SizedBox(height: 12),
        if (access.canInvite)
          FloatingActionButton.extended(
            heroTag: 'invite',
            onPressed: onInvite,
            icon: const Icon(Icons.link),
            label: Text(l10n.inviteCreate),
          ),
      ],
    );
  }
}

/// Opens a new expense, with a switch to a payment (tester feedback).
class _AddButton extends StatelessWidget {
  const _AddButton({required this.data});

  final EntryFormData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FloatingActionButton.extended(
      heroTag: 'add-entry',
      tooltip: l10n.entryAddLabel,
      onPressed: () => showEntryForm(context, NewEntryForm(data: data)),
      icon: const Icon(Icons.add),
      label: Text(l10n.entryAdd),
    );
  }
}

/// The buttons of the tab the user is on, which come and go with the
/// swipe: a tab's buttons are fully there only on it and gone a third of
/// the way to the next (tester feedback).
class _TabButtons extends StatelessWidget {
  const _TabButtons({required this.tabs, required this.buttons});

  final TabController tabs;

  /// The buttons by tab index.
  final Map<int, Widget> buttons;

  /// How far, in tabs, the buttons fade out.
  static const double _fade = 1 / 3;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: tabs.animation!,
    builder: (context, _) {
      final position = tabs.animation!.value;
      final index = position.round();
      final buttons = this.buttons[index];
      final shown = (1 - (position - index).abs() / _fade).clamp(0.0, 1.0);
      if (buttons == null || shown == 0) return const SizedBox.shrink();
      return IgnorePointer(
        ignoring: shown < 1,
        child: Opacity(
          opacity: shown,
          child: Transform.scale(
            scale: 0.8 + 0.2 * shown,
            alignment: Alignment.bottomRight,
            child: buttons,
          ),
        ),
      );
    },
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
