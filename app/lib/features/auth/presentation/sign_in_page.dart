import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:schplitt/core/api/api_failure.dart';
import 'package:schplitt/core/auth/auth_config_client.dart';
import 'package:schplitt/core/auth/auth_controller.dart';
import 'package:schplitt/core/auth/authenticator.dart';
import 'package:schplitt/core/auth/token_audience.dart';
import 'package:schplitt/core/brand/schplitt_mark.dart';
import 'package:schplitt/core/layout/adaptive_shell.dart';
import 'package:schplitt/core/layout/up_page.dart';
import 'package:schplitt/core/router.dart';
import 'package:schplitt/core/settings/server_url.dart';
import 'package:schplitt/core/theme/app_theme.dart';
import 'package:schplitt/features/auth/presentation/guest_mode.dart';
import 'package:schplitt/features/groups/presentation/local_group_upload.dart';
import 'package:schplitt/features/legal/presentation/legal_links_view.dart';
import 'package:schplitt/l10n/app_localizations.dart';

/// Signs in at the identity provider the chosen server names, in the
/// system browser. Returns what went wrong for the user, or `null` if the
/// user is signed in or cancelled.
Future<String?> signIn(WidgetRef ref, AppLocalizations l10n) async {
  try {
    await ref.read(authControllerProvider.notifier).signIn();
    ref.read(uploadOfferProvider.notifier).signedIn();
    return null;
  } on SignInCancelledException {
    return null;
  } on SignInFailedException catch (exception) {
    return exception.unavailable ? l10n.signInUnavailable : l10n.signInFailed;
  } on ForeignSignInException {
    return l10n.signInForeign;
  } on NotSchplittServerException {
    return l10n.serverNotSchplitt;
  } on Exception catch (exception) {
    return apiFailureMessage(l10n, exception);
  }
}

/// Signs in at the identity provider the server names, in the system
/// browser.
class SignInPage extends ConsumerStatefulWidget {
  const SignInPage({super.key, this.up, this.signedUp = false});

  /// Where back leads; see [UpPage.up].
  final String? up;

  /// The user just signed up in the browser: say so and sign in at once.
  final bool signedUp;

  @override
  ConsumerState<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends ConsumerState<SignInPage> {
  String? _error;
  bool _busy = false;

  /// The link after signing up came while a sign-in was still open, the
  /// one the user signed up from; it ends when the app comes back.
  bool _signInAgain = false;

  @override
  void initState() {
    super.initState();
    if (widget.signedUp) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_signIn());
      });
    }
  }

  @override
  void didUpdateWidget(SignInPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.signedUp || oldWidget.signedUp) return;
    if (_busy) {
      _signInAgain = true;
    } else {
      unawaited(_signIn());
    }
  }

  Future<void> _signIn() async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    // On success the router moves on to the groups.
    final error = await signIn(ref, l10n);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    // Only if that one was cancelled, not if it signed in after all.
    final again = _signInAgain && error == null;
    _signInAgain = false;
    if (again && ref.read(authControllerProvider) == null) await _signIn();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final server = ref.watch(serverUrlProvider);
    return UpPage(
      up: widget.up,
      busy: _busy,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ReadableWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The bar with the arrow takes this room.
                if (widget.up == null) const SizedBox(height: 48),
                Row(
                  children: [
                    const SchplittMark(size: 48),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        l10n.appName,
                        style: weighted(
                          theme.textTheme.displaySmall!,
                          FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.signedUp ? l10n.signInSignedUp : l10n.signInIntro,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: _busy ? null : _signIn,
                  child: _busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.signIn),
                ),
                if (_error case final error?) ...[
                  const SizedBox(height: 16),
                  Text(error, style: TextStyle(color: theme.colorScheme.error)),
                ],
                const SizedBox(height: 32),
                if (server != null)
                  Text(
                    l10n.signInServer(server.host),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => context.go(
                          Routes.changeServer(GoRouter.of(context).state.uri),
                        ),
                  child: Text(l10n.serverChange),
                ),
                UseWithoutAccountButton(enabled: !_busy),
                if (server != null) ...[
                  const SizedBox(height: 24),
                  const LegalLinksRow(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
