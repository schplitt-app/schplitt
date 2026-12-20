import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/layout/up_page.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/theme/app_theme.dart';
import 'package:schplitt/core/theme/schplitt_colors.dart';
import 'package:schplitt/core/widgets/error_view.dart';
import 'package:schplitt/features/auth/presentation/sign_in_page.dart';
import 'package:schplitt/features/invites/data/invites_repository.dart';
import 'package:schplitt/features/invites/data/opened_invite.dart';
import 'package:schplitt/features/invites/domain/invite_link.dart';
import 'package:schplitt/l10n/app_localizations.dart';
import 'package:schplitt_api/schplitt_api.dart';

/// The invite the user opened (ADR 0004): what it leads to, and the way
/// in from where the app stands. An invite of another server than the
/// app's can switch servers while signed out; signed in, the user has to
/// sign out first (ADR 0002).
class InvitePage extends ConsumerStatefulWidget {
  const InvitePage({super.key, this.up = Routes.groups});

  /// Where back leads; see [UpPage.up].
  final String? up;

  @override
  ConsumerState<InvitePage> createState() => _InvitePageState();
}

/// Why the invite cannot be accepted, as the server said when joining.
enum _Refusal { invalid, alreadyMember }

class _InvitePageState extends ConsumerState<InvitePage> {
  bool _busy = false;
  String? _error;
  _Refusal? _refusal;

  void _leave() {
    ref.read(openedInviteProvider.notifier).close();
    context.go(Routes.groups);
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await action();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  /// Whether another invite came in while a request for [link] ran.
  bool _replaced(InviteLink link) =>
      ref.read(openedInviteProvider)?.link != link;

  /// Chooses the invite's server, which already answered the preview, and
  /// signs in there. If that fails or the user cancels, the app keeps its
  /// previous server.
  Future<String?> _connect(InviteLink link) async {
    final l10n = AppLocalizations.of(context);
    final servers = ref.read(serverUrlProvider.notifier);
    final previous = ref.read(serverUrlProvider);
    await servers.set(link.server);
    final error = mounted ? await signIn(ref, l10n) : null;
    if (ref.read(authControllerProvider) == null) await servers.set(previous);
    return error;
  }

  Future<String?> _join(InviteLink link) async {
    final l10n = AppLocalizations.of(context);
    final JoinedGroup joined;
    try {
      joined = await ref.read(invitesRepositoryProvider).accept(link.token);
    } on Exception catch (error) {
      if (!mounted || _replaced(link)) return null;
      switch (problemCodeOf(error)) {
        case 'invalid_invite':
          setState(() => _refusal = _Refusal.invalid);
          return null;
        case 'already_member':
          setState(() => _refusal = _Refusal.alreadyMember);
          return null;
      }
      return apiFailureMessage(l10n, error);
    }
    if (!mounted || _replaced(link)) return null;
    ref.read(openedInviteProvider.notifier).close();
    if (joined.fetched) {
      context.go(Routes.group(joined.groupId));
    } else {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.inviteJoinedLater)));
      context.go(Routes.groups);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Another link opened while this page shows: start over with it.
    ref.listen(openedInviteProvider, (previous, next) {
      if (next != null && next != previous) {
        setState(() {
          _busy = false;
          _error = null;
          _refusal = null;
        });
      }
    });
    final link = ref.watch(openedInviteProvider)?.link;
    final server = ref.watch(serverUrlProvider);
    final signedIn = ref.watch(authControllerProvider) != null;

    final Widget body;
    if (link == null) {
      body = _Problem(
        title: l10n.inviteInvalidTitle,
        text: l10n.inviteMissing,
        onDone: _leave,
      );
    } else if (_refusal case final refusal?) {
      body = _Problem(
        title: refusal == _Refusal.invalid
            ? l10n.inviteInvalidTitle
            : l10n.inviteRefusedTitle,
        text: refusal == _Refusal.invalid
            ? l10n.inviteInvalid
            : l10n.inviteAlreadyMember,
        onDone: _leave,
      );
    } else if (signedIn && server != link.server) {
      // Nothing to do here but sign out, so the other server is not even
      // asked for a preview.
      body = _Problem(
        title: l10n.inviteOtherServerTitle,
        text: [
          l10n.inviteServer(link.server.authority),
          if (server != null) l10n.inviteConnectedTo(server.authority),
          l10n.inviteSignOutFirst(link.server.authority),
        ].join(' '),
        onDone: _leave,
      );
    } else {
      body = switch (ref.watch(invitePreviewProvider(link))) {
        AsyncData(:final value) => _Preview(
          preview: value,
          action: _action(link, server: server, signedIn: signedIn),
          error: _error,
        ),
        AsyncError(:final error)
            when problemCodeOf(error) == 'invalid_invite' =>
          _Problem(
            title: l10n.inviteInvalidTitle,
            text: l10n.inviteInvalid,
            onDone: _leave,
          ),
        AsyncError(:final error) => ErrorView(
          error: error,
          onRetry: () => ref.invalidate(invitePreviewProvider(link)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      };
    }

    return UpPage(
      up: widget.up,
      busy: _busy,
      onUp: ref.read(openedInviteProvider.notifier).close,
      title: Text(l10n.invitePageTitle),
      body: SafeArea(top: false, child: body),
    );
  }

  /// The way in from where the app stands; signed in, the app is
  /// connected to the invite's server.
  Widget _action(
    InviteLink link, {
    required Uri? server,
    required bool signedIn,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sameServer = server == link.server;
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget button(String label, Future<String?> Function() onPressed) =>
        FilledButton(
          onPressed: _busy ? null : () => _run(onPressed),
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(label),
        );

    if (sameServer && signedIn) {
      return button(l10n.inviteJoin, () => _join(link));
    }
    if (sameServer) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.inviteSignInHint, style: muted),
          const SizedBox(height: 16),
          button(l10n.inviteSignIn, () => signIn(ref, l10n)),
        ],
      );
    }
    // Signed out, the server may change (ADR 0002).
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          [
            l10n.inviteServer(link.server.authority),
            if (server != null) l10n.inviteConnectedTo(server.authority),
          ].join(' '),
          style: muted,
        ),
        const SizedBox(height: 8),
        Text(l10n.inviteSignInHint, style: muted),
        const SizedBox(height: 16),
        button(l10n.inviteConnect(link.server.authority), () => _connect(link)),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.preview,
    required this.action,
    required this.error,
  });

  final InvitePreviewResponse preview;
  final Widget action;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<SchplittColors>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final expires = DateFormat.yMMMd(locale)
        .add_jm()
        .format(preview.expiresAt.toLocal());
    final muted = theme.textTheme.bodyLarge?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ReadableWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.inviteFrom(preview.invitedBy), style: muted),
            const SizedBox(height: 8),
            Text(
              preview.groupName,
              style: weighted(theme.textTheme.displaySmall!, FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(
              '${l10n.inviteMemberCount(preview.memberCount)} · '
              '${l10n.inviteValidUntil(expires)}',
              style: muted,
            ),
            if (preview.placeholderName case final name?) ...[
              const SizedBox(height: 24),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.sunken,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(l10n.inviteAsPlaceholder(name)),
                ),
              ),
            ],
            const SizedBox(height: 32),
            action,
            if (error case final error?) ...[
              const SizedBox(height: 16),
              Text(error, style: TextStyle(color: theme.colorScheme.error)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({
    required this.title,
    required this.text,
    required this.onDone,
  });

  final String title;
  final String text;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ReadableWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(
              text,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton(
                onPressed: onDone,
                child: Text(l10n.inviteToGroups),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
