import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/brand/schplitt_mark.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/sync/sync_controller.dart';
import 'package:schplitt/features/account/data/account_repository.dart';
import 'package:schplitt/features/legal/presentation/legal_links_view.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Shows [child], unless the signed-in user's account waits for an
/// admin's approval (ADR 0004): then only that, since the server refuses
/// everything else meanwhile. Offline, or without an account, the app
/// stays as it is.
class AccountApprovalGate extends ConsumerWidget {
  const AccountApprovalGate({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(
      authControllerProvider.select((session) => session != null),
    );
    if (!signedIn) return child;
    final waiting = ref.watch(
      meProvider.select((me) => me.value?.approved == false),
    );
    return waiting ? const AccountPendingPage() : child;
  }
}

/// Says that the account waits for approval, with ways to check again
/// and to sign out.
class AccountPendingPage extends ConsumerStatefulWidget {
  const AccountPendingPage({super.key});

  @override
  ConsumerState<AccountPendingPage> createState() => _AccountPendingPageState();
}

class _AccountPendingPageState extends ConsumerState<AccountPendingPage> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      ref.invalidate(meProvider);
      final me = await ref.read(meProvider.future);
      // What failed while waiting comes now.
      if (me.approved) {
        unawaited(ref.read(syncControllerProvider.notifier).sync());
      }
    } on Exception {
      // Offline: the page stays; trying again is up to the user.
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 48),
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SchplittMark(size: 48),
                ),
                const SizedBox(height: 24),
                Text(
                  l10n.accountPendingTitle,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.accountPendingText,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: _busy ? null : _check,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.accountPendingCheck),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _busy ? null : _signOut,
                  child: Text(l10n.signOut),
                ),
                const SizedBox(height: 24),
                const LegalLinksRow(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
