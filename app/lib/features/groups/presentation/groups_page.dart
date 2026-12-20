import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/format/money.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/push/device_registration.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/core/widgets/error_view.dart';
import 'package:schplitt/features/groups/data/groups_repository.dart';
import 'package:schplitt/features/groups/presentation/create_group_form.dart';
import 'package:schplitt/features/groups/presentation/group_page.dart';
import 'package:schplitt/features/groups/presentation/local_group_upload.dart';
import 'package:schplitt/features/invites/presentation/paste_invite_dialog.dart';
import 'package:schplitt/features/notifications/presentation/google_push_dialog.dart';
import 'package:schplitt/features/sync/presentation/sync_indicator.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The user's groups, with a way to create one. On wide screens the
/// [selectedGroupId]'s page shows next to them.
class GroupsPage extends ConsumerStatefulWidget {
  const GroupsPage({this.selectedGroupId, super.key});

  /// Width of the list next to a group on wide screens.
  static const listWidth = 360.0;

  final String? selectedGroupId;

  @override
  ConsumerState<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends ConsumerState<GroupsPage> {
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // Once per sign-in, when the user first sees the app (ADR 0008); a
    // push may have built this page without a window.
    if (WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _askForPermission());
    } else {
      _lifecycle = AppLifecycleListener(onResume: _askForPermission);
    }
  }

  void _askForPermission() {
    _lifecycle?.dispose();
    _lifecycle = null;
    if (!mounted) return;
    // Notifications need an account; local groups have none.
    if (ref.read(authControllerProvider) == null) return;
    // Just signed in: the local groups may go up first (ADR 0007).
    if (ref.read(uploadOfferProvider.notifier).take()) {
      unawaited(
        offerUpload(context, ref).whenComplete(() {
          if (mounted) _askOnce();
        }),
      );
      return;
    }
    _askOnce();
  }

  void _askOnce() => unawaited(
    ref
        .read(deviceRegistrationProvider)
        .askPermissionOnce(
          askGoogle: () async => mounted && await askGooglePush(context),
        ),
  );

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedGroupId = widget.selectedGroupId;
    final l10n = AppLocalizations.of(context);
    final list = Scaffold(
      appBar: AppBar(
        // Opening a group on a wide screen stacks this page; it is still
        // the top level.
        automaticallyImplyLeading: false,
        title: Text(l10n.groupsTitle),
        actions: [
          const SyncIndicator(),
          IconButton(
            tooltip: l10n.inviteJoinWithLink,
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => showPasteInvite(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showCreateGroup(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.groupCreate),
      ),
      body: _GroupsBody(selectedGroupId: selectedGroupId),
    );
    if (!isWide(context)) return list;

    final theme = Theme.of(context);
    return Row(
      children: [
        SizedBox(width: GroupsPage.listWidth, child: list),
        const VerticalDivider(width: 1),
        Expanded(
          child: switch (selectedGroupId) {
            final id? => GroupPage(
              key: ValueKey(id),
              groupId: id,
              embedded: true,
            ),
            null => Scaffold(
              body: Center(
                child: Text(
                  l10n.groupSelect,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          },
        ),
      ],
    );
  }
}

class _GroupsBody extends ConsumerWidget {
  const _GroupsBody({required this.selectedGroupId});

  final String? selectedGroupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = ref.watch(groupsProvider).value;
    final sync = ref.watch(syncControllerProvider);
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    Future<void> syncNow() => ref.read(syncControllerProvider.notifier).sync();

    if (groups == null) {
      return const Center(child: CircularProgressIndicator());
    }
    // Guest mode (ADR 0007): only what is on this device, nothing to sync.
    if (!signedIn) {
      return Column(
        children: [
          const _SignedOutBanner(),
          Expanded(
            child: groups.isEmpty
                ? _Empty(message: l10n.groupsEmptyGuest)
                : _GroupList(groups: groups, selectedGroupId: selectedGroupId),
          ),
        ],
      );
    }
    // Nothing stored yet: the first sync decides what to show.
    if (groups.isEmpty && sync.syncedAt == null) {
      if (sync.failure case final failure? when !sync.running) {
        return ErrorView(error: failure, onRetry: syncNow);
      }
      return const Center(child: CircularProgressIndicator());
    }
    return RefreshIndicator(
      onRefresh: syncNow,
      child: groups.isEmpty
          ? _Empty(message: l10n.groupsEmpty)
          : _GroupList(groups: groups, selectedGroupId: selectedGroupId),
    );
  }
}

class _GroupList extends ConsumerWidget {
  const _GroupList({required this.groups, required this.selectedGroupId});

  final List<GroupRow> groups;
  final String? selectedGroupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final balances = ref.watch(myBalancesProvider).value;
    final minorUnits = ref.watch(minorUnitsProvider).value;
    return ReadableWidth(
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        // Room for the floating button below the last group.
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        itemCount: groups.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final group = groups[index];
          final selected = group.id == selectedGroupId;
          return Card(
            color: selected ? theme.colorScheme.secondaryContainer : null,
            child: ListTile(
              selected: selected,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 4,
              ),
              onTap: () => context.go(Routes.group(group.id)),
              leading: CircleAvatar(
                backgroundColor: theme.colorScheme.primaryContainer,
                foregroundColor: theme.colorScheme.primary,
                child: Text(group.name.characters.first.toUpperCase()),
              ),
              title: Text(group.name, style: theme.textTheme.titleMedium),
              subtitle: Text.rich(
                TextSpan(
                  children: [
                    _balance(context, group, balances?[group.id], minorUnits),
                    if (group.local)
                      TextSpan(text: ' · ${l10n.localGroupTitle}'),
                  ],
                ),
              ),
              trailing: group.myRole == MemberRole.owner.name
                  ? Chip(
                      label: Text(l10n.roleOwner),
                      visualDensity: VisualDensity.compact,
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

/// The user's own balance in [group] (tester feedback), or its base
/// currency while the balance loads. No total across groups: currencies
/// differ, and debts to different people do not cancel out.
InlineSpan _balance(
  BuildContext context,
  GroupRow group,
  MyBalance? balance,
  Map<String, int>? minorUnits,
) {
  final l10n = AppLocalizations.of(context);
  if (balance == null || minorUnits == null) {
    return TextSpan(text: l10n.groupSettlesIn(group.baseCurrency));
  }
  final colors = Theme.of(context).extension<SchplittColors>()!;
  final locale = Localizations.localeOf(context).toLanguageTag();
  var amount = formatMoney(
    balance.amount.abs(),
    group.baseCurrency,
    decimalsOf(minorUnits, group.baseCurrency),
    locale,
  );
  if (balance.estimated) amount = l10n.entryEstimated(amount);
  final (text, color) = switch (balance.amount.sign) {
    1 => (l10n.myBalanceGets(amount), colors.gets),
    -1 => (l10n.myBalanceOwes(amount), colors.owes),
    _ => (l10n.groupSettled, colors.muted),
  };
  return TextSpan(
    text: text,
    style: TextStyle(color: color),
  );
}

/// Scrollable, so pull-to-refresh works on an empty list too.
class _Empty extends StatelessWidget {
  const _Empty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Signed out: says so and leads to the sign-in, or the setup without a
/// server.
class _SignedOutBanner extends ConsumerWidget {
  const _SignedOutBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final hasServer = ref.watch(serverUrlProvider) != null;
    return ReadableWidth(
      child: Card(
        margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: ListTile(
          leading: const Icon(Icons.cloud_off_outlined),
          title: Text(l10n.guestBannerTitle),
          subtitle: Text(l10n.guestBannerHint),
          trailing: TextButton(
            onPressed: () => context.go(
              Routes.connect(
                hasServer: hasServer,
                from: GoRouter.of(context).state.uri,
              ),
            ),
            child: Text(l10n.signIn),
          ),
        ),
      ),
    );
  }
}
