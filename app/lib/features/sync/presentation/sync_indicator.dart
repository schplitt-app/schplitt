import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/core/sync/sync_store.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Shows in the app bar whether syncing runs, failed, or has changes
/// waiting; tapping it syncs. Signed out, in guest mode (ADR 0007),
/// there is nothing to sync and it is hidden.
class SyncIndicator extends ConsumerWidget {
  const SyncIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    if (!signedIn) return const SizedBox.shrink();
    final sync = ref.watch(syncControllerProvider);
    final pending = ref.watch(pendingCountProvider).value ?? 0;

    final (Widget icon, String tooltip) = switch (sync) {
      SyncState(running: true) => (
        const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        l10n.syncRunning,
      ),
      SyncState(offline: true) => (
        const Icon(Icons.cloud_off_outlined),
        l10n.syncOffline,
      ),
      SyncState(failure: final failure?)
          when apiFailureOf(failure) != ApiFailure.signedOut =>
        (const Icon(Icons.sync_problem_outlined), l10n.syncFailed),
      _ when pending > 0 => (
        Badge.count(
          count: pending,
          child: const Icon(Icons.cloud_upload_outlined),
        ),
        l10n.syncPending(pending),
      ),
      _ => (const Icon(Icons.sync), l10n.syncNow),
    };

    return IconButton(
      tooltip: tooltip,
      onPressed: sync.running
          ? null
          : () => unawaited(ref.read(syncControllerProvider.notifier).sync()),
      icon: icon,
    );
  }
}
