import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/db/app_database.dart';
import 'package:schplitt/core/sync/mutation.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Changes in [groupId] the server refused, each to apply again or to
/// discard (ADR 0007). Shows nothing while there are none.
class SyncIssuesCard extends ConsumerWidget {
  const SyncIssuesCard({required this.groupId, super.key});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final issues = ref.watch(syncIssuesProvider(groupId)).value ?? const [];
    if (issues.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                l10n.syncIssuesTitle,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onErrorContainer,
                ),
              ),
            ),
            for (final issue in issues) _IssueTile(issue: issue),
          ],
        ),
      ),
    );
  }
}

class _IssueTile extends ConsumerWidget {
  const _IssueTile({required this.issue});

  final SyncIssueRow issue;

  Future<void> _reapply(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final gone = AppLocalizations.of(context).syncIssueGone;
    final queued = await ref
        .read(syncStoreProvider)
        .reapplyIssue(issue.mutationId);
    if (!queued) {
      messenger.showSnackBar(SnackBar(content: Text(gone)));
      return;
    }
    unawaited(ref.read(syncControllerProvider.notifier).sync());
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final mutation = _readMutation(issue.body);
    final conflict = issue.code == 'version_conflict';
    final canReapply = conflict && mutation?.type.creates == false;
    final onColor = theme.colorScheme.onErrorContainer;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _subject(l10n, mutation),
            style: theme.textTheme.bodyLarge?.copyWith(color: onColor),
          ),
          Text(
            conflict
                ? l10n.syncIssueConflict
                : problemCodeText(l10n, issue.code) ??
                      apiFailureText(l10n, apiFailureOfStatus(issue.status)),
            style: theme.textTheme.bodyMedium?.copyWith(color: onColor),
          ),
          OverflowBar(
            alignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => unawaited(
                  ref.read(syncStoreProvider).dismissIssue(issue.mutationId),
                ),
                child: Text(l10n.syncIssueDismiss),
              ),
              if (canReapply)
                TextButton(
                  onPressed: () => unawaited(_reapply(context, ref)),
                  child: Text(l10n.syncIssueReapply),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

Mutation? _readMutation(String body) {
  try {
    return Mutation.fromJson(body);
  } on FormatException {
    return null;
  }
}

/// What the change was about, e.g. "Ausgabe „Pizza“".
String _subject(AppLocalizations l10n, Mutation? mutation) {
  final request = mutation?.request;
  String field(String key) => request?[key] as String? ?? '';
  return switch (mutation?.type) {
    MutationType.createExpense ||
    MutationType.updateExpense => l10n.syncIssueExpense(field('title')),
    MutationType.deleteExpense => l10n.syncIssueExpenseUnnamed,
    MutationType.createPayment ||
    MutationType.updatePayment ||
    MutationType.deletePayment => l10n.syncIssuePayment,
    MutationType.addCategory ||
    MutationType.renameCategory => l10n.syncIssueCategory(field('name')),
    MutationType.deleteCategory => l10n.syncIssueCategoryUnnamed,
    MutationType.addPlaceholder => l10n.syncIssuePlaceholder(
      field('displayName'),
    ),
    MutationType.deleteReceipt => l10n.syncIssueReceipt,
    MutationType.removeMember => l10n.syncIssueMemberRemoval,
    null => l10n.syncIssueChange,
  };
}
